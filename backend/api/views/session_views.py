"""Session management views."""
# type: ignore
# pyright: reportAttributeAccessIssue=false
# pylint: disable=no-member,broad-except
import logging
from datetime import datetime, timedelta

from django.db.models import Q
from django.utils import timezone
from rest_framework import generics, permissions, status
from rest_framework.request import Request
from rest_framework.response import Response
from rest_framework.views import APIView

from ..models import Chat, ChatMessage, SessionRating, UpcomingSession, DoctorRating
from ..models.call_models import Call
from ..serializers import (
    QuickSessionSerializer,
    SessionRatingCreateSerializer,
    SessionRatingSerializer,
    UpcomingSessionSerializer,
    DoctorRatingCreateSerializer,
    DoctorRatingSerializer,
)

logger = logging.getLogger(__name__)


class UpcomingSessionListCreateView(generics.ListCreateAPIView):
    serializer_class = UpcomingSessionSerializer
    permission_classes = [permissions.IsAuthenticated]
    
    def create(self, request, *args, **kwargs):
        """Override create to add better error handling."""
        try:
            return super().create(request, *args, **kwargs)
        except Exception as e:
            logger.error(f"Error in UpcomingSessionListCreateView.create: {e}", exc_info=True)
            raise

    def get_queryset(self):
        # Django models dynamically add .objects manager via metaclass
        return UpcomingSession.objects.filter(user=self.request.user).order_by("start_time", "id")  # type: ignore[attr-defined]  # pylint: disable=no-member

    def perform_create(self, serializer):
        try:
            session = serializer.save(user=self.request.user)
            logger.info(f"Created session {session.id} for user {self.request.user.username}, doctor={session.doctor_id}, counsellor={session.counsellor_id}")
            
            # Mark the corresponding time slot as unavailable if doctor and time are set
            if session.doctor and session.start_time:
                try:
                    from api.models import DoctorTimeSlot
                    # Convert UTC start_time to local timezone for comparison with time slots
                    local_start_time = timezone.localtime(session.start_time)
                    slot_date = local_start_time.date()
                    slot_time = local_start_time.time()
                    
                    # Find and mark the matching time slot as unavailable
                    slot = DoctorTimeSlot.objects.filter(
                        doctor=session.doctor,
                        date=slot_date,
                        start_time=slot_time,
                        is_available=True
                    ).first()
                    
                    if slot:
                        slot.is_available = False
                        slot.save(update_fields=['is_available'])
                        logger.info(
                            f"Marked time slot {slot.id} as unavailable for doctor {session.doctor_id} "
                            f"on {slot_date} at {slot_time} (session {session.id})"
                        )
                except Exception as e:
                    logger.warning(f"Error marking time slot as unavailable for session {session.id}: {e}")
            
            # Send push notification to counsellor if assigned
            if session.counsellor:
                try:
                    from api.utils.push_notifications import send_session_reminder_notification
                    from django.utils.dateformat import format
                    session_time = format(session.start_time, 'F j, Y \a\t g:i A')
                    send_session_reminder_notification(
                        user=session.counsellor,
                        session_title=session.title or "Counselling Session",
                        session_time=session_time,
                        session_id=session.id
                    )
                except Exception as e:
                    logger.warning(f"Failed to send push notification for session creation: {e}")
        except Exception as e:
            logger.error(f"Error creating session: {e}", exc_info=True)
            raise


class UpcomingSessionDetailView(generics.RetrieveUpdateDestroyAPIView):
    serializer_class = UpcomingSessionSerializer
    permission_classes = [permissions.IsAuthenticated]
    lookup_url_kwarg = "session_id"

    def get_queryset(self):
        # Django models dynamically add .objects manager via metaclass
        return UpcomingSession.objects.filter(user=self.request.user)  # type: ignore  # pylint: disable=no-member
    
    def update(self, request, *args, **kwargs):
        """Override update to free up time slot when session is cancelled or completed."""
        partial = kwargs.pop('partial', False)
        instance = self.get_object()
        old_status = instance.session_status
        
        # Perform the update
        serializer = self.get_serializer(instance, data=request.data, partial=partial)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        
        # Check if status changed to cancelled or completed
        new_status = instance.session_status
        if old_status != new_status and new_status in ['cancelled', 'completed']:
            # Free up the corresponding time slot if it exists
            self._free_up_time_slot(instance)
        
        return Response(serializer.data)
    
    def _free_up_time_slot(self, session):
        """Free up the time slot associated with this session."""
        try:
            from api.models import DoctorTimeSlot
            from datetime import datetime
            
            if not session.doctor or not session.start_time:
                return
            
            # Find the time slot that matches this session
            slot_date = session.start_time.date()
            slot_time = session.start_time.time()
            
            # Find matching slot
            slot = DoctorTimeSlot.objects.filter(
                doctor=session.doctor,
                date=slot_date,
                start_time=slot_time,
                is_available=False
            ).first()
            
            if slot:
                slot.is_available = True
                slot.save(update_fields=['is_available'])
                logger.info(
                    f"Freed up time slot {slot.id} for doctor {session.doctor_id} "
                    f"on {slot_date} at {slot_time} (session {session.id} {session.session_status})"
                )
        except Exception as e:
            logger.warning(f"Error freeing up time slot for session {session.id}: {e}")


class SessionStartView(APIView):
    """Endpoint to start a session. Accepts session_id or chat_id."""
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request: Request, session_id: int) -> Response:
        try:
            session = None
            
            # Try to find session by ID first
            session = UpcomingSession.objects.filter(
                Q(id=session_id) & (Q(user=request.user) | Q(counsellor=request.user))
            ).first()
            
            # If not found by session_id, try to find by chat_id (session_id might be chat_id)
            if not session:
                try:
                    chat_id = int(session_id)
                    chat = Chat.objects.filter(
                        Q(id=chat_id) & (Q(user=request.user) | Q(counsellor=request.user))
                    ).first()
                    
                    if chat and chat.user and chat.counsellor:
                        # Find or create associated UpcomingSession by user and counsellor
                        session = UpcomingSession.objects.filter(
                            Q(user=chat.user) & 
                            Q(counsellor=chat.counsellor) &
                            Q(session_status__in=['scheduled', 'in_progress'])
                        ).order_by('-start_time', '-id').first()
                        
                        # If no session exists, create one
                        if not session:
                            session = UpcomingSession.objects.create(
                                user=chat.user,
                                counsellor=chat.counsellor,
                                title=f"Chat Session with {chat.user.username}",
                                session_type=UpcomingSession.SESSION_TYPE_ONE_ON_ONE,
                                start_time=timezone.now(),
                                counsellor_name=chat.counsellor.username,
                                session_status='scheduled',
                            )
                            logger.info(
                                "Created new session %s for chat %s (user=%s, counsellor=%s)",
                                session.id,
                                chat_id,
                                chat.user.username,
                                chat.counsellor.username
                            )
                        else:
                            logger.info(
                                "Found existing session %s for chat %s (user=%s, counsellor=%s)",
                                session.id,
                                chat_id,
                                chat.user.username,
                                chat.counsellor.username
                            )
                except (ValueError, TypeError):
                    # session_id is not a valid integer, continue to return error
                    pass
            
            if not session:
                return Response(
                    {"error": "Session not found or access denied"},
                    status=status.HTTP_404_NOT_FOUND
                )
            
            # If already started, return current state
            if session.actual_start_time and session.session_status == 'in_progress':
                return Response(
                    {
                        "status": "already_started",
                        "session_id": session.id,
                        "chat_id": session_id if str(session_id) != str(session.id) else None,
                        "message": "Session already started",
                        "start_time": session.actual_start_time.isoformat(),
                        "duration_seconds": session.duration_seconds,
                    },
                    status=status.HTTP_200_OK
                )
            
            # Store actual start time and update status
            now = timezone.now()
            session.actual_start_time = now
            session.session_status = 'in_progress'
            session.is_confirmed = True
            
            # Add start note to notes field
            start_note = f"\n[Session started at {now.strftime('%Y-%m-%d %H:%M:%S')}]"
            if session.notes:
                session.notes += start_note
            else:
                session.notes = start_note.strip()
            
            session.save()
            
            # Send push notification to user that session is confirmed/started
            if session.counsellor:
                try:
                    from api.utils.push_notifications import send_session_confirmed_notification
                    from django.utils.dateformat import format
                    session_time = format(session.start_time, 'F j, Y \a\t g:i A')
                    send_session_confirmed_notification(
                        user=session.user,
                        counsellor_name=session.counsellor.username,
                        session_time=session_time,
                        session_id=session.id
                    )
                except Exception as e:
                    logger.warning(f"Failed to send push notification for session confirmation: {e}")
            
            logger.info("Session %s started by user %s at %s", session_id, request.user.username, now)
            
            return Response(
                {
                    "status": "started",
                    "session_id": session.id,
                    "chat_id": session_id if str(session_id) != str(session.id) else None,
                    "message": "Session started successfully",
                    "start_time": session.actual_start_time.isoformat(),
                    "duration_seconds": 0,
                },
                status=status.HTTP_200_OK
            )
        except Exception as e:  # noqa: BLE001  # type: ignore[assignment]  # pylint: disable=broad-except
            logger.error("Error starting session %s: %s", session_id, e, exc_info=True)
            return Response(
                {"error": f"Failed to start session: {str(e)}"},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR
            )


class SessionEndView(APIView):
    """Endpoint to end a session. Accepts session_id or chat_id."""
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request: Request, session_id: int) -> Response:
        logger.info("=" * 80)
        logger.info("SessionEndView: ===== REQUEST TO END SESSION =====")
        logger.info(
            "SessionEndView: Request to end session. session_id=%s (type=%s), user=%s (id=%s), is_counsellor=%s",
            session_id,
            type(session_id).__name__,
            request.user.username,
            request.user.id,
            hasattr(request.user, 'counsellorprofile')
        )
        
        try:
            session = None
            
            # Try to find session by ID first
            session = UpcomingSession.objects.filter(
                Q(id=session_id) & (Q(user=request.user) | Q(counsellor=request.user))
            ).first()
            
            if session:
                user_name = getattr(session.user, 'username', None) if session.user else None
                counsellor_name = getattr(session.counsellor, 'username', None) if session.counsellor else None
                logger.info(
                    "SessionEndView: Found session %s by session_id. status=%s, user=%s, counsellor=%s",
                    session.id,
                    session.session_status,
                    user_name,
                    counsellor_name
                )
            
            # If not found by session_id, try to find by chat_id (session_id might be chat_id)
            chat = None
            if not session:
                try:
                    chat_id = int(session_id)
                    chat = Chat.objects.filter(id=chat_id).first()
                    
                    if chat:
                        chat_user_name = getattr(chat.user, 'username', None) if chat.user else None
                        chat_counsellor_name = getattr(chat.counsellor, 'username', None) if chat.counsellor else None
                        logger.info(
                            "SessionEndView: Found chat %s by session_id. Request by user=%s "
                            "(chat.user=%s, counsellor=%s, status=%s)",
                            chat_id,
                            request.user.username,
                            chat_user_name,
                            chat_counsellor_name,
                            chat.status
                        )
                        
                        # Access control: only the chat user or assigned counsellor may end the chat
                        if not (chat.user_id == request.user.id or (chat.counsellor_id and chat.counsellor_id == request.user.id)):
                            logger.warning(
                                "SessionEndView: Access denied to end chat %s for user %s. "
                                "Chat owned by user_id=%s, counsellor_id=%s, request.user.id=%s",
                                chat.id,
                                request.user.username,
                                chat.user_id,
                                chat.counsellor_id,
                                request.user.id
                            )
                            return Response(
                                {"error": "Access denied to end this chat"},
                                status=status.HTTP_403_FORBIDDEN
                            )
                        
                        # If chat has a counsellor, try to find associated session
                        if chat.user and chat.counsellor:
                            session = UpcomingSession.objects.filter(
                                Q(user=chat.user) & 
                                Q(counsellor=chat.counsellor)
                            ).order_by('-start_time', '-id').first()
                            
                            if session:
                                logger.info(
                                    "SessionEndView: Found session %s for chat %s (user=%s, counsellor=%s, status=%s)",
                                    session.id,
                                    chat_id,
                                    chat.user.username,
                                    chat.counsellor.username,
                                    session.session_status
                                )
                            else:
                                logger.info(
                                    "SessionEndView: No session found for chat %s, will end chat directly if active/inactive",
                                    chat_id
                                )
                        else:
                            logger.info(
                                "SessionEndView: Chat %s has no counsellor assigned (status=%s)",
                                chat.id,
                                chat.status
                            )
                except (ValueError, TypeError) as e:
                    logger.debug(
                        "SessionEndView: session_id=%s is not a valid integer. Error: %s",
                        session_id,
                        e
                    )
            
            # If still no session found, but we have a chat, handle ending the chat directly
            if not session and chat:
                chat_user_name = getattr(chat.user, 'username', None) if chat.user else None
                chat_counsellor_name = getattr(chat.counsellor, 'username', None) if chat.counsellor else None
                logger.info(
                    "SessionEndView: No session exists for chat %s. Request by user=%s "
                    "(chat.user=%s, counsellor=%s, status=%s)",
                    chat.id,
                    request.user.username,
                    chat_user_name,
                    chat_counsellor_name,
                    chat.status
                )
                
                # If there's no counsellor assigned and chat is queued, return a clear message
                if chat.counsellor is None:
                    logger.info(
                        "SessionEndView: Chat %s has no counsellor assigned — cannot end session by chat id",
                        chat.id
                    )
                    return Response(
                        {"error": "Chat has no counselor assigned; cannot end session by chat id"},
                        status=status.HTTP_400_BAD_REQUEST
                    )
                
                # If chat is active or inactive, proceed to end and bill
                if chat.status in [Chat.STATUS_ACTIVE, Chat.STATUS_INACTIVE]:
                    now = timezone.now()
                    
                    # End the chat
                    chat.status = Chat.STATUS_COMPLETED
                    
                    # Ensure started_at is set (use created_at as fallback)
                    if not chat.started_at:
                        chat.started_at = chat.created_at if chat.created_at else now
                    
                    # Ensure ended_at is set and is after started_at
                    if not chat.ended_at:
                        chat.ended_at = now
                    elif chat.ended_at < chat.started_at:
                        # Fix: ended_at is before started_at (invalid), use current time
                        logger.warning(
                            "SessionEndView: Chat %s has ended_at (%s) before started_at (%s), "
                            "fixing by setting ended_at to current time",
                            chat.id, chat.ended_at, chat.started_at
                        )
                        chat.ended_at = now
                    
                    # Save (this should trigger billing in Chat.save())
                    chat.save()
                    
                    # Explicitly trigger billing to ensure it happens
                    from ..utils.billing import calculate_and_deduct_chat_billing
                    try:
                        chat.refresh_from_db()
                        if not chat.is_billed:
                            logger.info("Explicitly triggering billing for chat %s from SessionEndView", chat.id)
                            calculate_and_deduct_chat_billing(chat)
                    except Exception as e:  # noqa: BLE001  # type: ignore[assignment]  # pylint: disable=broad-except
                        logger.error("Error explicitly triggering billing for chat %s: %s", chat.id, e, exc_info=True)
                    
                    # Refresh to get billing info
                    chat.refresh_from_db()
                    
                    # Calculate duration manually if needed
                    duration_seconds = 0
                    duration_minutes = 0
                    if chat.started_at and chat.ended_at:
                        delta = chat.ended_at - chat.started_at
                        from math import ceil
                        duration_seconds = int(delta.total_seconds())
                        duration_minutes = int(ceil(duration_seconds / 60))
                    
                    # Get billing info - try to get from chat object first
                    billing_info = None
                    billed_amount = 0.0
                    
                    # Try to get billed_amount from chat object (even if not marked as billed yet)
                    if hasattr(chat, "billed_amount") and chat.billed_amount is not None:
                        billed_amount = float(chat.billed_amount)
                    elif hasattr(chat, "is_billed") and chat.is_billed:
                        billed_amount = float(getattr(chat, "billed_amount", 0.0))
                    else:
                        # Calculate billing amount if not set yet (2 rupees per minute)
                        from ..utils.billing import calculate_chat_billing
                        billed_amount = float(calculate_chat_billing(chat))
                    
                    if getattr(chat, "is_billed", False) or billed_amount > 0:
                        billing_info = {
                            "billed_amount": billed_amount,
                            "duration_minutes": getattr(chat, "duration_minutes", duration_minutes),
                        }
                    
                    logger.info(
                        "SessionEndView: Chat %s ended successfully (no session existed). "
                        "Duration: %s minutes, Billing: Rs %.2f",
                        chat.id,
                        duration_minutes,
                        billed_amount
                    )
                    
                    return Response(
                        {
                            "status": "ended",
                            "message": "Chat ended successfully (no session existed)",
                            "chat_id": chat.id,
                            "end_time": chat.ended_at.isoformat() if chat.ended_at else None,
                            "duration_seconds": duration_seconds,
                            "duration_minutes": duration_minutes,
                            "billing": billing_info,
                        },
                        status=status.HTTP_200_OK
                    )
                
                # Chat cannot be ended because it's not active/inactive
                logger.info(
                    "SessionEndView: Chat %s is in status %s, cannot end",
                    chat.id,
                    chat.status
                )
                return Response(
                    {"error": f"Chat {chat.id} is currently {chat.status} and cannot be ended"},
                    status=status.HTTP_400_BAD_REQUEST
                )
            
            # Final check: if still no session found
            if not session:
                logger.warning("=" * 80)
                logger.warning("SessionEndView: ===== FINAL CHECK - NO SESSION FOUND =====")
                
                # Check if chat lookup failed because chat doesn't exist or access denied
                if chat is None:
                    try:
                        chat_id = int(session_id)
                        existing_chat = Chat.objects.filter(id=chat_id).first()
                        if existing_chat:
                            logger.warning(
                                "SessionEndView: Chat %s EXISTS but ACCESS DENIED. "
                                "Request by user=%s (id=%s), chat.user_id=%s, chat.counsellor_id=%s, chat.status=%s",
                                chat_id,
                                request.user.username,
                                request.user.id,
                                existing_chat.user_id,
                                existing_chat.counsellor_id,
                                existing_chat.status
                            )
                            return Response(
                                {
                                    "error": "Access denied to end this chat",
                                    "chat_id": chat_id,
                                    "details": f"Chat exists but user {request.user.username} does not have access"
                                },
                                status=status.HTTP_403_FORBIDDEN
                            )
                        else:
                            logger.warning(
                                "SessionEndView: Chat %s DOES NOT EXIST in database. Request by user=%s",
                                chat_id,
                                request.user.username
                            )
                    except (ValueError, TypeError) as parse_error:
                        logger.warning(
                            "SessionEndView: Cannot parse session_id=%s as integer. Error: %s",
                            session_id,
                            parse_error
                        )
                
                logger.warning("SessionEndView: ===== SUMMARY =====")
                logger.warning("SessionEndView: session_id provided: %s (type=%s)", session_id, type(session_id).__name__)
                logger.warning("SessionEndView: session found: %s", session is not None)
                logger.warning("SessionEndView: chat found: %s", chat is not None)
                if chat:
                    logger.warning(
                        "SessionEndView: chat.id=%s, chat.status=%s, chat.user_id=%s, chat.counsellor_id=%s",
                        chat.id,
                        chat.status,
                        chat.user_id,
                        chat.counsellor_id
                    )
                logger.warning(
                    "SessionEndView: requesting user=%s (id=%s), is_counsellor=%s",
                    request.user.username,
                    request.user.id,
                    hasattr(request.user, 'counsellorprofile')
                )
                logger.warning("=" * 80)
                
                return Response(
                    {
                        "error": "Session not found or access denied",
                        "details": f"No session or chat found with id={session_id} for user={request.user.username}",
                        "session_id": session_id,
                        "debug_info": {
                            "session_found": session is not None,
                            "chat_found": chat is not None,
                            "chat_id": chat.id if chat else None,
                            "chat_status": chat.status if chat else None,
                        }
                    },
                    status=status.HTTP_404_NOT_FOUND
                )
            
            # If already ended, return current state
            if session.actual_end_time and session.session_status == 'completed':
                # Ensure chat status is also updated if it's still active
                if chat and chat.status == Chat.STATUS_ACTIVE:
                    now = timezone.now()
                    chat.status = Chat.STATUS_COMPLETED
                    
                    # Ensure started_at is set (use created_at as fallback)
                    if not chat.started_at:
                        chat.started_at = chat.created_at if chat.created_at else now
                    
                    # Ensure ended_at is set and is after started_at
                    if not chat.ended_at:
                        chat.ended_at = now
                    elif chat.ended_at < chat.started_at:
                        # Fix: ended_at is before started_at (invalid), use current time
                        logger.warning(
                            "SessionEndView: Chat %s has ended_at (%s) before started_at (%s), "
                            "fixing by setting ended_at to current time",
                            chat.id, chat.ended_at, chat.started_at
                        )
                        chat.ended_at = now
                    
                    chat.save()
                    
                    # Trigger billing if not already billed
                    from ..utils.billing import calculate_and_deduct_chat_billing
                    try:
                        chat.refresh_from_db()
                        if not chat.is_billed:
                            logger.info("SessionEndView: Triggering billing for already-ended chat %s", chat.id)
                            calculate_and_deduct_chat_billing(chat)
                    except Exception as e:  # noqa: BLE001
                        logger.error("Error triggering billing for already-ended chat %s: %s", chat.id, e, exc_info=True)
                    
                    logger.info(
                        "SessionEndView: Updated chat %s status from active to completed "
                        "(session was already ended)",
                        chat.id
                    )
                
                return Response(
                    {
                        "status": "already_ended",
                        "session_id": session.id,
                        "chat_id": session_id if str(session_id) != str(session.id) else None,
                        "message": "Session already ended",
                        "end_time": session.actual_end_time.isoformat(),
                        "duration_seconds": session.duration_seconds,
                    },
                    status=status.HTTP_200_OK
                )
            
            # Store actual end time and calculate duration
            now = timezone.now()
            session.actual_end_time = now
            session.session_status = 'completed'
            session.is_confirmed = False
            
            # Ensure start time exists (for duration calculation)
            if not session.actual_start_time:
                session.actual_start_time = now
            
            # Add end note to notes field
            end_note = f"\n[Session ended at {now.strftime('%Y-%m-%d %H:%M:%S')}]"
            if session.notes:
                session.notes += end_note
            else:
                session.notes = end_note.strip()
            
            session.save()
            
            # Process billing for associated chat if exists
            billing_info = None
            if session.user and session.counsellor:
                try:
                    chat = Chat.objects.filter(
                        user=session.user,
                        counsellor=session.counsellor,
                        status__in=[Chat.STATUS_ACTIVE, Chat.STATUS_INACTIVE]
                    ).order_by('-started_at', '-id').first()
                    
                    if chat and not chat.is_billed and chat.started_at:
                        logger.info(
                            "Processing billing for chat %s when session %s ended: "
                            "current_status=%s, started_at=%s, ended_at=%s",
                            chat.id,
                            session.id,
                            chat.status,
                            chat.started_at,
                            chat.ended_at
                        )
                        
                        # Ensure chat is ended if session is ending
                        if chat.status != Chat.STATUS_COMPLETED:
                            chat.status = Chat.STATUS_COMPLETED
                            if not chat.ended_at:
                                chat.ended_at = now
                            chat.save()
                        
                        # Get billing info after save
                        chat.refresh_from_db()
                        
                        # If billing wasn't triggered by save(), trigger it explicitly
                        if not chat.is_billed and chat.started_at and chat.ended_at:
                            logger.warning(
                                "Billing not triggered automatically for chat %s, triggering explicitly...",
                                chat.id
                            )
                            from ..utils.billing import calculate_and_deduct_chat_billing
                            try:
                                success = calculate_and_deduct_chat_billing(chat)
                                chat.refresh_from_db()
                                if success:
                                    logger.info("[OK] Explicit billing triggered successfully for chat %s", chat.id)
                                else:
                                    logger.error("[FAILED] Explicit billing failed for chat %s", chat.id)
                            except Exception as e:  # noqa: BLE001  # type: ignore[assignment]  # pylint: disable=broad-except
                                logger.error(
                                    "Error triggering explicit billing for chat %s: %s",
                                    chat.id,
                                    e,
                                    exc_info=True
                                )
                        
                        if chat.is_billed:
                            billing_info = {
                                "billed_amount": float(chat.billed_amount),
                                "duration_minutes": chat.duration_minutes,
                            }
                            logger.info(
                                "[OK] Billing processed for chat %s when session %s ended: Rs %s for %s minutes",
                                chat.id,
                                session.id,
                                chat.billed_amount,
                                chat.duration_minutes
                            )
                        else:
                            logger.warning(
                                "[WARNING] Billing not processed for chat %s after session %s ended: "
                                "is_billed=%s, duration_minutes=%s",
                                chat.id,
                                session.id,
                                chat.is_billed,
                                chat.duration_minutes
                            )
                except Exception as e:  # noqa: BLE001  # type: ignore[assignment]  # pylint: disable=broad-except
                    logger.error("Error processing billing when session %s ended: %s", session.id, e, exc_info=True)
            
            logger.info("Session %s ended by user %s at %s", session_id, request.user.username, now)
            
            response_data = {
                "status": "ended",
                "session_id": session.id,
                "chat_id": session_id if str(session_id) != str(session.id) else None,
                "message": "Session ended successfully",
                "end_time": session.actual_end_time.isoformat(),
                "duration_seconds": session.duration_seconds,
                "duration_minutes": session.duration_minutes,
            }
            
            if billing_info:
                response_data["billing"] = billing_info
            
            return Response(
                response_data,
                status=status.HTTP_200_OK
            )
        except Exception as e:  # noqa: BLE001  # type: ignore[assignment]  # pylint: disable=broad-except
            logger.error("=" * 80)
            logger.error("SessionEndView: ===== EXCEPTION IN END SESSION =====")
            logger.error(
                "SessionEndView: Error ending session. session_id=%s, user=%s (id=%s), error=%s, type=%s",
                session_id,
                request.user.username,
                request.user.id,
                str(e),
                type(e).__name__
            )
            logger.error("SessionEndView: Full traceback:", exc_info=True)
            logger.error("=" * 80)
            return Response(
                {
                    "error": f"Failed to end session: {str(e)}",
                    "session_id": session_id,
                    "details": f"An unexpected error occurred: {type(e).__name__}: {str(e)}"
                },
                status=status.HTTP_500_INTERNAL_SERVER_ERROR
            )


class SessionDurationView(APIView):
    """Get current session duration from backend."""
    permission_classes = [permissions.IsAuthenticated]
    
    def get(self, request: Request, session_id: int) -> Response:
        try:
            session = UpcomingSession.objects.filter(
                Q(id=session_id) & (Q(user=request.user) | Q(counsellor=request.user))
            ).first()
            
            if not session:
                return Response(
                    {"error": "Session not found or access denied"},
                    status=status.HTTP_404_NOT_FOUND
                )
            
            duration_seconds = session.duration_seconds
            duration_minutes = session.duration_minutes
            
            return Response({
                "session_id": session_id,
                "status": session.session_status,
                "start_time": session.actual_start_time.isoformat() if session.actual_start_time else None,
                "end_time": session.actual_end_time.isoformat() if session.actual_end_time else None,
                "duration_seconds": duration_seconds,
                "duration_minutes": duration_minutes,
                "is_active": session.session_status == 'in_progress',
            }, status=status.HTTP_200_OK)
        except Exception as e:  # noqa: BLE001  # type: ignore[assignment]  # pylint: disable=broad-except
            logger.error("Error getting session duration %s: %s", session_id, e, exc_info=True)
            return Response(
                {"error": f"Failed to get session duration: {str(e)}"},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR
            )


class SessionUpdateView(APIView):
    """Update session risk level, notes, manual flag."""
    permission_classes = [permissions.IsAuthenticated]
    
    def patch(self, request: Request, session_id: int) -> Response:
        try:
            session = UpcomingSession.objects.filter(
                Q(id=session_id) & (Q(user=request.user) | Q(counsellor=request.user))
            ).first()
            
            if not session:
                return Response(
                    {"error": "Session not found or access denied"},
                    status=status.HTTP_404_NOT_FOUND
                )
            
            # Update allowed fields
            allowed_fields = ['risk_level', 'manual_flag', 'notes']
            update_data = {k: v for k, v in request.data.items() if k in allowed_fields}
            
            if not update_data:
                return Response(
                    {"error": "No valid fields to update"},
                    status=status.HTTP_400_BAD_REQUEST
                )
            
            # Validate risk_level
            if 'risk_level' in update_data:
                valid_risk_levels = ['none', 'low', 'medium', 'high', 'critical']
                if update_data['risk_level'] not in valid_risk_levels:
                    return Response(
                        {"error": f"Invalid risk_level. Must be one of: {valid_risk_levels}"},
                        status=status.HTTP_400_BAD_REQUEST
                    )
            
            # Validate manual_flag
            if 'manual_flag' in update_data:
                valid_flags = ['green', 'yellow', 'red']
                if update_data['manual_flag'] not in valid_flags:
                    return Response(
                        {"error": f"Invalid manual_flag. Must be one of: {valid_flags}"},
                        status=status.HTTP_400_BAD_REQUEST
                    )
            
            # Update session
            for field, value in update_data.items():
                setattr(session, field, value)
            
            session.save()
            
            logger.info("Session %s updated by user %s: %s", session_id, request.user.username, update_data)
            
            serializer = UpcomingSessionSerializer(session)
            return Response(serializer.data, status=status.HTTP_200_OK)
        except Exception as e:  # noqa: BLE001  # type: ignore[assignment]  # pylint: disable=broad-except
            logger.error("Error updating session %s: %s", session_id, e, exc_info=True)
            return Response(
                {"error": f"Failed to update session: {str(e)}"},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR
            )


class SessionSummaryView(APIView):
    """Get complete session summary with all data."""
    permission_classes = [permissions.IsAuthenticated]
    
    def get(self, request: Request, session_id: int) -> Response:
        try:
            session = UpcomingSession.objects.filter(
                Q(id=session_id) & (Q(user=request.user) | Q(counsellor=request.user))
            ).first()
            
            if not session:
                return Response(
                    {"error": "Session not found or access denied"},
                    status=status.HTTP_404_NOT_FOUND
                )
            
            # Get associated chat to count messages
            chat = None
            message_count = 0
            if session.user and session.counsellor:
                chat = Chat.objects.filter(
                    user=session.user,
                    counsellor=session.counsellor
                ).order_by('-created_at').first()
                
                if chat:
                    message_count = ChatMessage.objects.filter(chat=chat).count()
            
            return Response({
                "session_id": session.id,
                "client_name": session.counsellor_name or session.user.username if session.user else "Unknown",
                "session_type": session.session_type,
                "scheduled_time": session.start_time.isoformat() if session.start_time else None,
                "start_time": session.actual_start_time.isoformat() if session.actual_start_time else None,
                "end_time": session.actual_end_time.isoformat() if session.actual_end_time else None,
                "duration_seconds": session.duration_seconds,
                "duration_minutes": session.duration_minutes,
                "message_count": message_count,
                "risk_level": session.risk_level,
                "manual_flag": session.manual_flag,
                "notes": session.notes,
                "status": session.session_status,
                "is_confirmed": session.is_confirmed,
            }, status=status.HTTP_200_OK)
        except Exception as e:  # noqa: BLE001  # type: ignore[assignment]  # pylint: disable=broad-except
            logger.error("Error getting session summary %s: %s", session_id, e, exc_info=True)
            return Response(
                {"error": f"Failed to get session summary: {str(e)}"},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR
            )


class QuickSessionView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request: Request) -> Response:
        serializer = QuickSessionSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)

        session_date = serializer.validated_data["date"]
        session_time = serializer.validated_data["time"]
        start_naive = datetime.combine(session_date, session_time)
        start_at = timezone.make_aware(start_naive, timezone.get_current_timezone())

        session = UpcomingSession.objects.create(
            user=request.user,
            title=serializer.validated_data.get("title") or "Counselling Session",
            session_type="one_on_one",
            start_time=start_at,
            counsellor_name="Assigned Counsellor",
            notes=serializer.validated_data.get("notes", ""),
            is_confirmed=False,
        )
        return Response(
            {
                "status": "scheduled",
                "session": UpcomingSessionSerializer(session).data,
            },
            status=status.HTTP_201_CREATED,
        )


class SessionHistoryView(generics.ListAPIView):
    """Get session history (completed sessions) for user or counsellor."""
    serializer_class = UpcomingSessionSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        # Check if user is a counsellor
        is_counsellor = hasattr(self.request.user, 'counsellorprofile')
        
        if is_counsellor:
            # Counsellors see their assigned sessions
            queryset = UpcomingSession.objects.filter(
                counsellor=self.request.user,
                session_status='completed'
            )
        else:
            # Regular users see their own sessions
            queryset = UpcomingSession.objects.filter(
                user=self.request.user,
                session_status='completed'
            )
        
        # Optional filtering by date range
        start_date = self.request.query_params.get('start_date')
        end_date = self.request.query_params.get('end_date')
        
        if start_date:
            try:
                from datetime import datetime
                start = datetime.fromisoformat(start_date.replace('Z', '+00:00'))
                queryset = queryset.filter(actual_end_time__gte=start)
            except (ValueError, AttributeError):
                pass
        
        if end_date:
            try:
                from datetime import datetime
                end = datetime.fromisoformat(end_date.replace('Z', '+00:00'))
                queryset = queryset.filter(actual_end_time__lte=end)
            except (ValueError, AttributeError):
                pass
        
        return queryset.select_related('user', 'counsellor').order_by('-actual_end_time', '-id')


class SessionRatingCreateView(APIView):
    """Create a rating for a completed session."""
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request: Request) -> Response:
        serializer = SessionRatingCreateSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        
        session_id = serializer.validated_data['session_id']
        rating_value = serializer.validated_data['rating']
        feedback = serializer.validated_data.get('feedback', '')
        
        # Try to get the session - it might be a chat ID or call ID
        session = None
        chat = None
        call = None
        counsellor = None
        
        # First, try to find an UpcomingSession
        try:
            session = UpcomingSession.objects.select_related('user', 'counsellor').get(id=session_id)
            counsellor = session.counsellor
        except UpcomingSession.DoesNotExist:
            # If not found, try to find a Chat
            try:
                chat = Chat.objects.select_related('user', 'counsellor').get(id=session_id)
                counsellor = chat.counsellor
                
                # Verify chat is completed or inactive (both represent ended chats)
                # Don't allow rating active chats (chat is still ongoing)
                if chat.status not in ['completed', 'inactive']:
                    return Response(
                        {"error": "You can only rate completed or inactive chats"},
                        status=status.HTTP_400_BAD_REQUEST
                    )
                
                # Verify user has access to this chat
                if chat.user != request.user:
                    return Response(
                        {"error": "You can only rate your own chats"},
                        status=status.HTTP_403_FORBIDDEN
                    )
                    
            except Chat.DoesNotExist:
                # If not found, try to find a Call
                try:
                    call = Call.objects.select_related('user', 'counsellor').get(id=session_id)
                    counsellor = call.counsellor
                    
                    # Verify call is completed (calls use 'ended' status)
                    if call.status not in ['completed', 'ended']:
                        return Response(
                            {"error": "You can only rate completed calls"},
                            status=status.HTTP_400_BAD_REQUEST
                        )
                    
                    # Verify user has access to this call
                    if call.user != request.user:
                        return Response(
                            {"error": "You can only rate your own calls"},
                            status=status.HTTP_403_FORBIDDEN
                        )
                        
                except (Call.DoesNotExist, ImportError):
                    return Response(
                        {"error": "Session not found"},
                        status=status.HTTP_404_NOT_FOUND
                    )
        
        # Verify we found something to rate
        if not session and not chat and not call:
            return Response(
                {"error": "Session not found"},
                status=status.HTTP_404_NOT_FOUND
            )
        
        # For UpcomingSession, do additional checks
        if session:
            # Verify user has access to this session
            if session.user != request.user:
                return Response(
                    {"error": "You can only rate your own sessions"},
                    status=status.HTTP_403_FORBIDDEN
                )
            
            # Verify session is completed
            if session.session_status != 'completed':
                return Response(
                    {"error": "You can only rate completed sessions"},
                    status=status.HTTP_400_BAD_REQUEST
                )
        
        # Verify counsellor exists
        if not counsellor:
            # If no counsellor assigned, check if this was a doctor session/call and create a DoctorRating instead
            from api.models import DoctorRating
            from api.serializers import DoctorRatingSerializer

            doctor = None
            # Prefer session.doctor, then call.doctor
            if session and getattr(session, 'doctor', None):
                doctor = session.doctor
            elif call and getattr(call, 'doctor', None):
                doctor = call.doctor

            # Also support explicit doctor_id in payload
            if not doctor:
                try:
                    doctor_id = int(request.data.get('doctor_id')) if request.data.get('doctor_id') else None
                    if doctor_id:
                        from django.contrib.auth.models import User
                        doctor = User.objects.get(id=doctor_id)
                except Exception:
                    doctor = None

            if doctor:
                # Validate ownership and completion similar to DoctorRatingCreateView
                if session:
                    if session.user != request.user:
                        return Response({"error": "You can only rate your own sessions"}, status=status.HTTP_403_FORBIDDEN)
                    if session.session_status != 'completed':
                        return Response({"error": "You can only rate completed sessions"}, status=status.HTTP_400_BAD_REQUEST)
                if call:
                    if call.user != request.user:
                        return Response({"error": "You can only rate your own calls"}, status=status.HTTP_403_FORBIDDEN)
                    if call.status not in ['completed', 'ended']:
                        return Response({"error": "You can only rate completed calls"}, status=status.HTTP_400_BAD_REQUEST)

                # Prevent duplicate doctor ratings
                from django.utils import timezone
                existing = DoctorRating.objects.filter(user=request.user, doctor=doctor)
                if session:
                    existing = existing.filter(session=session)
                else:
                    existing = existing.filter(created_at__gte=timezone.now() - timedelta(minutes=10))

                if existing.exists():
                    return Response({"error": "You have already rated this session/doctor"}, status=status.HTTP_400_BAD_REQUEST)

                rating = DoctorRating.objects.create(
                    session=session,
                    user=request.user,
                    doctor=doctor,
                    rating=rating_value,
                    feedback=feedback,
                )

                logger.info("Doctor %s rated %d stars by user %s (fallthrough from SessionRatingCreate)", doctor.username, rating_value, request.user.username)
                return Response(DoctorRatingSerializer(rating).data, status=status.HTTP_201_CREATED)

            # No counsellor or doctor found — return the original error
            return Response(
                {"error": "Session has no counsellor assigned"},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Check if rating already exists for this session/chat/call
        existing_rating = SessionRating.objects.filter(
            user=request.user,
            counsellor=counsellor
        )
        
        if session:
            existing_rating = existing_rating.filter(session=session)
        elif chat:
            # Check by timestamp proximity (same chat session within a few minutes)
            existing_rating = existing_rating.filter(
                created_at__gte=timezone.now() - timedelta(minutes=10)
            )
        elif call:
            # Check by timestamp proximity (same call session within a few minutes)
            existing_rating = existing_rating.filter(
                created_at__gte=timezone.now() - timedelta(minutes=10)
            )
        
        if existing_rating.exists():
            return Response(
                {"error": "You have already rated this session"},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Create rating
        rating = SessionRating.objects.create(
            session=session,  # Can be None for chat/call ratings
            user=request.user,
            counsellor=counsellor,
            rating=rating_value,
            feedback=feedback
        )
        
        logger.info(
            "Session/Chat/Call %s rated %d stars by user %s for counsellor %s",
            session_id,
            rating_value,
            request.user.username,
            counsellor.username if counsellor else 'Unknown'
        )
        
        return Response(
            SessionRatingSerializer(rating).data,
            status=status.HTTP_201_CREATED
        )


class DoctorRatingCreateView(APIView):
    """Create a rating for a completed session specifically for doctors."""
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request: Request) -> Response:
        serializer = DoctorRatingCreateSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)

        session_id = serializer.validated_data.get('session_id')
        rating_value = serializer.validated_data['rating']
        feedback = serializer.validated_data.get('feedback', '')

        # Try to find an UpcomingSession and its doctor
        session = None
        doctor = None
        try:
            if session_id:
                session = UpcomingSession.objects.select_related('user', 'doctor').get(id=session_id)
                doctor = session.doctor
        except UpcomingSession.DoesNotExist:
            session = None

        # If we don't have a doctor from session, try to read explicit doctor id
        if not doctor:
            doctor_id = request.data.get('doctor_id')
            if doctor_id:
                try:
                    from django.contrib.auth.models import User
                    doctor = User.objects.get(id=int(doctor_id))
                except Exception:
                    doctor = None

        if not doctor:
            return Response({"error": "Doctor not found or session has no doctor"}, status=status.HTTP_404_NOT_FOUND)

        # Verify session if present
        if session:
            if session.user != request.user:
                return Response({"error": "You can only rate your own sessions"}, status=status.HTTP_403_FORBIDDEN)
            if session.session_status != 'completed':
                return Response({"error": "You can only rate completed sessions"}, status=status.HTTP_400_BAD_REQUEST)

        # Prevent duplicate ratings: same user -> same doctor for same session
        existing = DoctorRating.objects.filter(user=request.user, doctor=doctor)
        if session:
            existing = existing.filter(session=session)
        else:
            # Recent rating dedupe window (same as chats/calls): 10 minutes
            existing = existing.filter(created_at__gte=timezone.now() - timedelta(minutes=10))

        if existing.exists():
            return Response({"error": "You have already rated this session/doctor"}, status=status.HTTP_400_BAD_REQUEST)

        # Create rating
        rating = DoctorRating.objects.create(
            session=session,
            user=request.user,
            doctor=doctor,
            rating=rating_value,
            feedback=feedback,
        )

        logger.info("Doctor %s rated %d stars by user %s", doctor.username, rating_value, request.user.username)

        return Response(DoctorRatingSerializer(rating).data, status=status.HTTP_201_CREATED)


class DoctorRatingListView(generics.ListAPIView):
    serializer_class = DoctorRatingSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        # Doctors see ratings they received, users see ratings they gave
        if hasattr(self.request.user, 'doctorprofile'):
            return DoctorRating.objects.filter(doctor=self.request.user)
        return DoctorRating.objects.filter(user=self.request.user)


class DoctorRatingDetailView(generics.RetrieveAPIView):
    serializer_class = DoctorRatingSerializer
    permission_classes = [permissions.IsAuthenticated]
    lookup_url_kwarg = 'rating_id'

    def get_queryset(self):
        if hasattr(self.request.user, 'doctorprofile'):
            return DoctorRating.objects.filter(doctor=self.request.user)
        return DoctorRating.objects.filter(user=self.request.user)


class SessionRatingListView(generics.ListAPIView):
    """List ratings for sessions (for counsellors to see their ratings)."""
    serializer_class = SessionRatingSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        # Check if user is a counsellor
        is_counsellor = hasattr(self.request.user, 'counsellorprofile')
        
        if is_counsellor:
            # Counsellors see ratings they received
            queryset = SessionRating.objects.filter(counsellor=self.request.user)
        else:
            # Regular users see ratings they gave
            queryset = SessionRating.objects.filter(user=self.request.user)
        
        return queryset.select_related('session', 'user', 'counsellor').order_by('-created_at')


class SessionRatingDetailView(generics.RetrieveAPIView):
    """Get a specific session rating."""
    serializer_class = SessionRatingSerializer
    permission_classes = [permissions.IsAuthenticated]
    lookup_url_kwarg = "rating_id"

    def get_queryset(self):
        # Check if user is a counsellor
        is_counsellor = hasattr(self.request.user, 'counsellorprofile')
        
        if is_counsellor:
            # Counsellors see ratings they received
            return SessionRating.objects.filter(counsellor=self.request.user)
        else:
            # Regular users see ratings they gave
            return SessionRating.objects.filter(user=self.request.user)


class PendingSessionsView(generics.ListAPIView):
    """
    Get sessions accepted by counselor but user hasn't connected yet.
    These are scheduled sessions that have been confirmed but haven't started.
    """
    serializer_class = UpcomingSessionSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        # Only counsellors can access this view
        if not hasattr(self.request.user, 'counsellorprofile'):
            logger.warning(
                "PendingSessionsView: User %s (ID: %s) is not a counsellor",
                self.request.user.username,
                self.request.user.id
            )
            return UpcomingSession.objects.none()
        
        # Get sessions that are:
        # 1. Assigned to this counselor
        # 2. Scheduled or confirmed (is_confirmed=True)
        # 3. Haven't started yet (actual_start_time is null)
        # 4. Are in the future or present
        queryset = UpcomingSession.objects.filter(
            counsellor=self.request.user,
            session_status='scheduled',
            is_confirmed=True,
            actual_start_time__isnull=True,
            start_time__gte=timezone.now() - timezone.timedelta(hours=1)  # Include sessions from last hour
        ).select_related('user', 'counsellor').order_by('start_time')
        
        count = queryset.count()
        logger.debug(
            "PendingSessionsView: Found %d pending sessions for counselor %s (ID: %s)",
            count,
            self.request.user.username,
            self.request.user.id
        )
        
        return queryset

