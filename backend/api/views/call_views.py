"""
Views for video/audio call management and WebRTC TURN credentials.
"""
import logging
from django.db.models import Q
from django.utils import timezone
from rest_framework import generics, permissions, status
from rest_framework.decorators import api_view, permission_classes
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.request import Request
from rest_framework.views import APIView

from ..models import Call
from ..serializers import CallSerializer, CallAcceptSerializer
from ..utils.turn_credentials import get_turn_configuration

logger = logging.getLogger(__name__)

# Constants for call billing (matching expected structure)
CALL_RATE_PER_MINUTE = 5
MIN_CALL_BALANCE = 100


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def get_turn_credentials_view(request: Request) -> Response:
    """
    Get TURN server credentials for WebRTC.
    Returns ICE servers configuration with STUN and TURN servers.
    Uses Redis caching to improve performance for repeated requests.
    """
    try:
        # Use cached credentials with user_id for better cache hit rate
        turn_config = get_turn_configuration(user_id=request.user.id, use_cache=True)
        logger.info("TURN credentials requested by user %s (cached: %s)", 
                   request.user.username, 
                   "yes" if turn_config.get("_from_cache") else "no")
        # Remove internal cache flag before sending to client
        turn_config.pop("_from_cache", None)
        return Response(turn_config, status=status.HTTP_200_OK)
    except Exception as e:
        logger.error("Error generating TURN credentials: %s", e, exc_info=True)
        return Response(
            {"error": "Failed to generate TURN credentials"},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )


class CallCreateView(APIView):
    """
    Create a call request.
    Uses WebRTC with TURN credentials instead of VideoSDK.
    """
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request):
        # Check wallet balance
        from ..utils.billing import check_call_wallet_balance
        
        has_balance, message, current_balance = check_call_wallet_balance(request.user)
        if not has_balance:
            return Response(
                {
                    "error": message,
                    "wallet_minutes": current_balance,
                    "required_minimum": MIN_CALL_BALANCE,
                },
                status=status.HTTP_400_BAD_REQUEST
            )
        
        call_type = request.data.get('call_type', Call.CALL_TYPE_VIDEO)
        counsellor_id = request.data.get('counsellor_id')
        doctor_id = request.data.get('doctor_id')
        session_id = request.data.get('session_id')
        
        if call_type not in [Call.CALL_TYPE_VIDEO, Call.CALL_TYPE_VOICE]:
            return Response(
                {"error": "Invalid call type. Must be 'video' or 'voice'"},
                status=status.HTTP_400_BAD_REQUEST
            )
            
        # If session_id is provided, check for existing call
        if session_id:
            from ..models import UpcomingSession
            try:
                session = UpcomingSession.objects.get(id=session_id)
                # Verify user access
                if request.user != session.user and request.user != session.counsellor and request.user != session.doctor:
                     return Response(
                        {"error": "Not authorized for this session"},
                        status=status.HTTP_403_FORBIDDEN
                    )
                
                # Check for existing call
                existing_call = Call.objects.filter(session=session).exclude(status=Call.STATUS_ENDED).first()
                if existing_call:
                     # Update status to ringing if it was scheduled
                    if existing_call.status == Call.STATUS_SCHEDULED:
                        existing_call.status = Call.STATUS_RINGING
                        existing_call.save()
                    
                    # Return existing call
                    # Get WebSocket URL dynamically
                    request_scheme = "wss" if request.is_secure() else "ws"
                    request_host = request.get_host()
                    websocket_url = f"{request_scheme}://{request_host}/ws/webrtc/{existing_call.id}/"
                    
                    # Get TURN credentials
                    try:
                        turn_config = get_turn_configuration(user_id=request.user.id, use_cache=True)
                        turn_config.pop("_from_cache", None)
                    except Exception:
                        turn_config = {}
                        
                    return Response(
                        CallSerializer(existing_call, context={"request": request}).data | {
                            "turn_config": turn_config,
                            "websocket_url": websocket_url,
                        },
                        status=status.HTTP_200_OK
                    )
            except UpcomingSession.DoesNotExist:
                 return Response(
                    {"error": "Session not found"},
                    status=status.HTTP_404_NOT_FOUND
                )

        # Get counsellor if provided
        counsellor = None
        if counsellor_id:
            from django.contrib.auth import get_user_model
            User = get_user_model()
            try:
                counsellor = User.objects.get(id=counsellor_id)
                if not hasattr(counsellor, 'counsellorprofile'):
                    return Response(
                        {"error": "User is not a counsellor"},
                        status=status.HTTP_400_BAD_REQUEST
                    )
            except User.DoesNotExist:
                return Response(
                    {"error": "Counsellor not found"},
                    status=status.HTTP_404_NOT_FOUND
                )
        
        # Get doctor if provided
        doctor = None
        if doctor_id:
            from django.contrib.auth import get_user_model
            User = get_user_model()
            try:
                doctor = User.objects.get(id=doctor_id)
                if not hasattr(doctor, 'doctorprofile'):
                    return Response(
                        {"error": "User is not a doctor"},
                        status=status.HTTP_400_BAD_REQUEST
                    )
            except User.DoesNotExist:
                return Response(
                    {"error": "Doctor not found"},
                    status=status.HTTP_404_NOT_FOUND
                )
        
        # Ensure only one provider is assigned
        if counsellor and doctor:
            return Response(
                {"error": "Cannot assign both counsellor and doctor to the same call"},
                status=status.HTTP_400_BAD_REQUEST
            )
            
        # Determine provider from session if not explicit
        session_obj = None
        if session_id:
             # We already validated session existence above
             session_obj = UpcomingSession.objects.get(id=session_id)
             if not counsellor and not doctor:
                 counsellor = session_obj.counsellor
                 doctor = session_obj.doctor
        
        # Create call
        call = Call.objects.create(
            user=request.user,
            counsellor=counsellor,
            doctor=doctor,
            session=session_obj,
            call_type=call_type,
            status=Call.STATUS_RINGING if (counsellor or doctor) else Call.STATUS_SCHEDULED,
        )
        
        # Get TURN credentials (using WebRTC instead of VideoSDK)
        try:
            turn_config = get_turn_configuration(user_id=request.user.id, use_cache=True)
            turn_config.pop("_from_cache", None)  # Remove internal flag
        except Exception as e:
            logger.error("Error generating TURN credentials: %s", e, exc_info=True)
            return Response(
                {"error": "Failed to generate TURN credentials"},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR
            )
        
        logger.info(
            "Call %s created by user %s (type: %s, wallet: %s minutes)",
            call.id, request.user.username, call_type, current_balance
        )
        
        # Send push notification to counsellor or doctor if assigned
        if counsellor:
            try:
                from api.utils.push_notifications import send_call_notification
                send_call_notification(
                    recipient=counsellor,
                    caller_name=request.user.username,
                    call_id=call.id,
                    call_type=call_type
                )
            except Exception as e:
                logger.warning(f"Failed to send push notification for call: {e}")
        elif doctor:
            try:
                from api.utils.push_notifications import send_call_notification
                send_call_notification(
                    recipient=doctor,
                    caller_name=request.user.username,
                    call_id=call.id,
                    call_type=call_type
                )
            except Exception as e:
                logger.warning(f"Failed to send push notification for call: {e}")
        else:
            # No provider assigned - notify all available counsellors and doctors via queued calls
            try:
                from api.utils.push_notifications import send_call_assigned_notification
                from api.utils.availability import get_available_counsellors
                from django.contrib.auth import get_user_model
                User = get_user_model()
                # Get all available counsellors based on their availability schedule
                available_counsellors = get_available_counsellors()
                for counsellor_user in available_counsellors:
                    send_call_assigned_notification(
                        counsellor=counsellor_user,
                        user_name=request.user.username,
                        call_id=call.id,
                        call_type=call_type
                    )
                # Get all active doctors
                active_doctors = User.objects.filter(
                    doctorprofile__isnull=False,
                    is_active=True
                )
                for doctor_user in active_doctors:
                    send_call_assigned_notification(
                        counsellor=doctor_user,  # Reuse same function
                        user_name=request.user.username,
                        call_id=call.id,
                        call_type=call_type
                    )
            except Exception as e:
                logger.warning(f"Failed to send push notification for queued call: {e}")
        
        # Get WebSocket URL dynamically
        request_scheme = "wss" if request.is_secure() else "ws"
        request_host = request.get_host()
        websocket_url = f"{request_scheme}://{request_host}/ws/webrtc/{call.id}/"
        
        return Response(
            CallSerializer(call, context={"request": request}).data | {
                "turn_config": turn_config,
                "websocket_url": websocket_url,
            },
            status=status.HTTP_201_CREATED
        )


class QueuedCallsView(generics.ListAPIView):
    """List all queued calls (ringing without assigned counsellor or doctor)."""
    serializer_class = CallSerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        is_counsellor = hasattr(self.request.user, 'counsellorprofile')
        is_doctor = hasattr(self.request.user, 'doctorprofile')
        
        if not is_counsellor and not is_doctor:
            logger.warning(
                "QueuedCallsView: User %s (ID: %s) is not a counsellor or doctor",
                self.request.user.username,
                self.request.user.id
            )
            return Call.objects.none()
        
        # Get all ringing calls without counsellor or doctor assigned, or scheduled calls
        queryset = Call.objects.filter(
            status__in=[Call.STATUS_RINGING, Call.STATUS_SCHEDULED],
            counsellor__isnull=True,
            doctor__isnull=True
        ).select_related('user').order_by("created_at")
        
        count = queryset.count()
        logger.debug(
            "QueuedCallsView: Found %d queued calls for %s %s (ID: %s)",
            count,
            "counsellor" if is_counsellor else "doctor",
            self.request.user.username,
            self.request.user.id
        )
        
        return queryset


class CallListView(generics.ListAPIView):
    """List calls for current user (user, counsellor, or doctor)."""
    serializer_class = CallSerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        # Check if user is a counsellor or doctor
        if hasattr(self.request.user, 'counsellorprofile'):
            # Counsellors see their assigned calls
            queryset = Call.objects.filter(counsellor=self.request.user)
        elif hasattr(self.request.user, 'doctorprofile'):
            # Doctors see their assigned calls
            queryset = Call.objects.filter(doctor=self.request.user)
        else:
            # Regular users see their own calls
            queryset = Call.objects.filter(user=self.request.user)
        
        return queryset.select_related('user', 'counsellor', 'doctor').order_by("-created_at")


class CallDetailView(generics.RetrieveUpdateAPIView):
    """Get or update call details."""
    serializer_class = CallSerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        if hasattr(self.request.user, 'counsellorprofile'):
            return Call.objects.filter(counsellor=self.request.user)
        elif hasattr(self.request.user, 'doctorprofile'):
            return Call.objects.filter(doctor=self.request.user)
        return Call.objects.filter(user=self.request.user)


class CallAcceptView(generics.UpdateAPIView):
    """Accept a queued call (counsellors or doctors only)."""
    serializer_class = CallAcceptSerializer
    permission_classes = [IsAuthenticated]
    lookup_url_kwarg = 'call_id'

    def get_queryset(self):
        is_counsellor = hasattr(self.request.user, 'counsellorprofile')
        is_doctor = hasattr(self.request.user, 'doctorprofile')
        
        if not is_counsellor and not is_doctor:
            return Call.objects.none()
        
        # Allow accepting:
        # 1. Queued/ringing calls assigned to this user OR unassigned
        # 2. Active calls already accepted by this user (idempotent)
        if is_counsellor:
            return Call.objects.filter(
                Q(status__in=[Call.STATUS_RINGING, Call.STATUS_SCHEDULED]) & 
                (Q(counsellor=self.request.user) | Q(counsellor__isnull=True, doctor__isnull=True))
            ) | Call.objects.filter(
                status=Call.STATUS_ACTIVE,
                counsellor=self.request.user
            )
        else:  # is_doctor
            return Call.objects.filter(
                Q(status__in=[Call.STATUS_RINGING, Call.STATUS_SCHEDULED]) & 
                (Q(doctor=self.request.user) | Q(counsellor__isnull=True, doctor__isnull=True))
            ) | Call.objects.filter(
                status=Call.STATUS_ACTIVE,
                doctor=self.request.user
            )

    def update(self, request: Request, *args, **kwargs) -> Response:
        try:
            call = self.get_object()
        except Call.DoesNotExist:
            # Call might have been accepted by another counsellor or doesn't exist
            return Response(
                {"error": "Call not found or already accepted by another counsellor"},
                status=status.HTTP_404_NOT_FOUND
            )
        
        # If already accepted by this counsellor or doctor, return current state (idempotent)
        is_counsellor = hasattr(request.user, 'counsellorprofile')
        is_doctor = hasattr(request.user, 'doctorprofile')
        
        if call.status == Call.STATUS_ACTIVE and (
            (is_counsellor and call.counsellor == request.user) or
            (is_doctor and call.doctor == request.user)
        ):
            provider_type = "counsellor" if is_counsellor else "doctor"
            logger.info(
                "Call %s already accepted by %s %s (idempotent request)",
                call.id,
                provider_type,
                request.user.username
            )
            # Get TURN credentials for already-accepted call
            try:
                turn_config = get_turn_configuration(user_id=request.user.id, use_cache=True)
                turn_config.pop("_from_cache", None)  # Remove internal flag
            except Exception as e:
                logger.error("Error generating TURN credentials: %s", e, exc_info=True)
                return Response(
                    {"error": "Failed to generate TURN credentials"},
                    status=status.HTTP_500_INTERNAL_SERVER_ERROR
                )
            
            # Get WebSocket URL dynamically
            request_scheme = "wss" if request.is_secure() else "ws"
            request_host = request.get_host()
            websocket_url = f"{request_scheme}://{request_host}/ws/webrtc/{call.id}/"
            
            serializer = CallSerializer(call)
            return Response({
                **serializer.data,
                "turn_config": turn_config,
                "websocket_url": websocket_url,
            }, status=status.HTTP_200_OK)
        else:
            # Assign counsellor or doctor and update status
            if is_counsellor:
                # Check if counsellor is available (warn if not, but allow manual acceptance)
                from api.utils.availability import is_counsellor_available
                if not is_counsellor_available(request.user):
                    logger.warning(
                        f"CallAcceptView: Counsellor {request.user.username} (ID: {request.user.id}) "
                        f"is accepting call {call.id} outside their scheduled availability"
                    )
                call.counsellor = request.user
                call.doctor = None  # Clear doctor if assigning counsellor
            elif is_doctor:
                call.doctor = request.user
                call.counsellor = None  # Clear counsellor if assigning doctor
            
            call.status = Call.STATUS_ACTIVE
            # DO NOT set started_at here - it will be set when media connects
            # This prevents billing from starting if media fails to connect
            call.save()
            
            # Send push notification to user that their call was accepted
            try:
                from api.utils.push_notifications import send_general_notification
                call_type_text = 'Video' if call.call_type == Call.CALL_TYPE_VIDEO else 'Audio'
                provider_type = "counsellor" if is_counsellor else "doctor"
                send_general_notification(
                    user=call.user,
                    title=f"{call_type_text} Call Accepted",
                    body=f"{request.user.username} is ready to connect",
                    notification_type='call_accepted',
                    data={
                        'call_id': str(call.id),
                        'call_type': call.call_type,
                        'provider_name': request.user.username,
                        'provider_type': provider_type,
                    }
                )
            except Exception as e:
                logger.warning(f"Failed to send push notification for call acceptance: {e}")
            
            logger.info(
                "Call %s accepted by %s %s",
                call.id,
                provider_type,
                request.user.username
            )
            
            # Get TURN credentials (cached per user) - using WebRTC instead of VideoSDK
            try:
                turn_config = get_turn_configuration(user_id=request.user.id, use_cache=True)
                turn_config.pop("_from_cache", None)  # Remove internal flag
            except Exception as e:
                logger.error("Error generating TURN credentials: %s", e, exc_info=True)
                return Response(
                    {"error": "Failed to generate TURN credentials"},
                    status=status.HTTP_500_INTERNAL_SERVER_ERROR
                )
            
            # Get WebSocket URL dynamically
            request_scheme = "wss" if request.is_secure() else "ws"
            request_host = request.get_host()
            websocket_url = f"{request_scheme}://{request_host}/ws/webrtc/{call.id}/"
            
            serializer = CallSerializer(call)
            return Response({
                **serializer.data,
                "turn_config": turn_config,
                "websocket_url": websocket_url,
            }, status=status.HTTP_200_OK)


class CallTokenView(APIView):
    """
    Get TURN credentials for a participant.
    Used when participant needs to join/rejoin the call.
    Returns WebRTC TURN configuration instead of VideoSDK token.
    """
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request, call_id):
        try:
            call = Call.objects.select_related('user', 'counsellor').get(id=call_id)
        except Call.DoesNotExist:
            return Response(
                {"error": "Call not found"},
                status=status.HTTP_404_NOT_FOUND
            )
        
        # Verify user is part of this call
        if request.user != call.user and request.user != call.counsellor:
            return Response(
                {"error": "Not authorized"},
                status=status.HTTP_403_FORBIDDEN
            )
        
        if call.status != Call.STATUS_ACTIVE:
            return Response(
                {"error": "Call is not active"},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        try:
            # Get TURN credentials (using WebRTC instead of VideoSDK)
            turn_config = get_turn_configuration(
                user_id=request.user.id,
                use_cache=True
            )
            turn_config.pop("_from_cache", None)  # Remove internal flag
        except Exception as e:
            logger.error("Failed to generate TURN credentials for call %s: %s", call_id, e)
            return Response(
                {"error": "Failed to generate TURN credentials"},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR
            )
        
        return Response({
            "turn_config": turn_config,
            "call_type": call.call_type,  # Include call type for frontend to enable video
        })


class CallEndView(APIView):
    """
    End a call.
    Both participants can call this to mark call as ended.
    """
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request, call_id):
        try:
            call = Call.objects.select_related('user', 'counsellor', 'doctor').get(id=call_id)
        except Call.DoesNotExist:
            return Response(
                {"error": "Call not found"},
                status=status.HTTP_404_NOT_FOUND
            )
        
        # Verify user is part of this call
        if request.user != call.user and request.user != call.counsellor and request.user != call.doctor:
            return Response(
                {"error": "Not authorized"},
                status=status.HTTP_403_FORBIDDEN
            )
        
        if call.status == Call.STATUS_ENDED:
            return Response(
                {"message": "Call already ended"},
                status=status.HTTP_200_OK
            )
        
        # Mark call as ended
        call.status = Call.STATUS_ENDED
        if call.started_at:
            call.ended_at = timezone.now()
            delta = call.ended_at - call.started_at
            call.duration_seconds = int(delta.total_seconds())
        else:
            call.ended_at = timezone.now()
        call.save()
        
        # Calculate and deduct billing from wallet
        try:
            from ..utils.billing import calculate_and_deduct_call_billing
            billing_success = calculate_and_deduct_call_billing(call)
            if billing_success:
                logger.info(
                    "Call %s ended by %s (duration: %d seconds) - billing deducted successfully",
                    call.id,
                    request.user.username,
                    call.duration_seconds
                )
            else:
                logger.warning(
                    "Call %s ended by %s (duration: %d seconds) - billing deduction failed",
                    call.id,
                    request.user.username,
                    call.duration_seconds
                )
        except Exception as e:
            logger.error(
                "Error processing billing for call %s: %s",
                call.id,
                e,
                exc_info=True
            )
        
        return Response({
            'status': 'ended',
            'call_id': call.id,
            'duration_seconds': call.duration_seconds,
            'duration_minutes': call.duration_seconds // 60 if call.duration_seconds else 0,
        }, status=status.HTTP_200_OK)


class CallHistoryView(APIView):
    """Get call history for users, separated into active calls and history."""
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request):
        # Check if user is a counsellor or doctor
        is_counsellor = hasattr(request.user, 'counsellorprofile')
        is_doctor = hasattr(request.user, 'doctorprofile')
        
        if is_counsellor:
            # Counsellors see their assigned calls
            all_calls = Call.objects.filter(
                counsellor=request.user
            ).select_related('user', 'counsellor', 'doctor').order_by('-created_at', '-id')
        elif is_doctor:
            # Doctors see their assigned calls
            all_calls = Call.objects.filter(
                doctor=request.user
            ).select_related('user', 'counsellor', 'doctor').order_by('-created_at', '-id')
        else:
            # Regular users see their own calls
            all_calls = Call.objects.filter(
                user=request.user
            ).select_related('user', 'counsellor', 'doctor').order_by('-created_at', '-id')
        
        # Separate into active and history
        active_calls = [
            call for call in all_calls 
            if call.status in [Call.STATUS_SCHEDULED, Call.STATUS_RINGING, Call.STATUS_ACTIVE]
        ]
        history_calls = [
            call for call in all_calls 
            if call.status in [Call.STATUS_ENDED, Call.STATUS_MISSED, Call.STATUS_CANCELLED]
        ]
        
        serializer = CallSerializer(active_calls, many=True, context={'request': request})
        active_data = serializer.data
        
        serializer = CallSerializer(history_calls, many=True, context={'request': request})
        history_data = serializer.data
        
        return Response({
            'active_calls': active_data,
            'history': history_data,
            'total_history_count': len(history_calls),
        })
