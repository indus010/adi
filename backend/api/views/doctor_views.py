"""Doctor-specific views."""
import logging
from datetime import timedelta
from typing import Any

from django.db.models import Q, Avg, Count
from django.utils import timezone
from rest_framework import generics, permissions, status
from rest_framework.request import Request
from rest_framework.response import Response
from rest_framework.views import APIView

logger = logging.getLogger(__name__)

from ..models import (
    Call, Chat, ChatMessage, DoctorProfile, DoctorNote, UserClinicalNote,
    Prescription, FollowUp, DoctorTimeSlot, DoctorBlockedTime,
    UpcomingSession, UserProfile, MoodLog, WellnessTask, MyJournal, MeditationSession,
    BreathingSession, ContentInteraction, UserActivity, AssessmentResult, UserFeedback,
    GuidanceResource
)
from ..serializers import (
    DoctorAppointmentSerializer,
    DoctorProfileSerializer,
    DoctorStatsSerializer,
    DoctorNoteSerializer,
    UserClinicalNoteSerializer,
    UserClinicalNoteCreateSerializer,
    PrescriptionSerializer,
    PrescriptionCreateSerializer,
    FollowUpSerializer,
    DoctorTimeSlotSerializer,
    DoctorBlockedTimeSerializer,
)


class DoctorProfileView(generics.RetrieveUpdateAPIView):
    """Get or update doctor profile."""
    serializer_class = DoctorProfileSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_object(self):
        if not hasattr(self.request.user, 'doctorprofile'):
            raise generics.NotFound("Doctor profile not found")
        return self.request.user.doctorprofile


class DoctorAppointmentsView(generics.ListAPIView):
    """List appointments for the current doctor."""
    serializer_class = DoctorAppointmentSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        if not hasattr(self.request.user, 'doctorprofile'):
            return UpcomingSession.objects.none()
        
        # Get doctor's full name to match against counsellor_name field
        doctor_name = self.request.user.get_full_name() or self.request.user.username
        
        # Get sessions where counsellor_name matches doctor name OR where the doctor FK is set to this user.
        # Using doctor FK ensures sessions created specifically for doctors are returned correctly.
        queryset = UpcomingSession.objects.filter(
            Q(counsellor_name__icontains=doctor_name) | Q(doctor=self.request.user)
        ).select_related('user').order_by('start_time')
        
        # Also get calls assigned to this doctor
        # (Calls don't have the same restriction)
        
        # Filter by status if provided
        status_param = self.request.query_params.get('status', None)
        now = timezone.now()
        if status_param == 'upcoming':
            queryset = queryset.filter(start_time__gt=now)
        elif status_param == 'completed':
            queryset = queryset.filter(start_time__lt=now)
        elif status_param == 'today':
            today_start = now.replace(hour=0, minute=0, second=0, microsecond=0)
            today_end = today_start + timedelta(days=1)
            queryset = queryset.filter(start_time__gte=today_start, start_time__lt=today_end)
        
        return queryset


class DoctorStatsView(APIView):
    """Get statistics for the current doctor."""
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request: Request) -> Response:
        if not hasattr(request.user, 'doctorprofile'):
            return Response(
                {"error": "Doctor profile not found"},
                status=status.HTTP_404_NOT_FOUND
            )
        
        doctor_name = request.user.get_full_name() or request.user.username
        now = timezone.now()
        today_start = now.replace(hour=0, minute=0, second=0, microsecond=0)
        month_start = now.replace(day=1, hour=0, minute=0, second=0, microsecond=0)
        
        # Get sessions for this doctor (matching by name)
        all_sessions = UpcomingSession.objects.filter(
            counsellor_name__icontains=doctor_name
        )
        
        # Get calls for this doctor (if Call model supports doctor field)
        # For now, we'll use calls where counsellor is this user if they're a doctor
        completed_calls = Call.objects.filter(
            counsellor=request.user,
            status='ended'
        ).count()
        
        # Get chats for this doctor
        completed_chats = Chat.objects.filter(
            counsellor=request.user,
            status='completed'
        ).count()
        
        # Total consultations = sessions + calls + chats
        formal_sessions = all_sessions.count()
        total_consultations = formal_sessions + completed_chats + completed_calls
        
        today_sessions = all_sessions.filter(
            start_time__gte=today_start,
            start_time__lt=today_start + timedelta(days=1)
        ).count()
        
        today_calls = Call.objects.filter(
            counsellor=request.user,
            status='ended',
            created_at__gte=today_start,
            created_at__lt=today_start + timedelta(days=1)
        ).count()
        
        today_chats = Chat.objects.filter(
            counsellor=request.user,
            status='completed',
            created_at__gte=today_start,
            created_at__lt=today_start + timedelta(days=1)
        ).count()
        
        today_consultations = today_sessions + today_chats + today_calls
        
        upcoming_sessions = all_sessions.filter(start_time__gt=now).count()
        completed_sessions = all_sessions.filter(start_time__lt=now).count() + completed_chats + completed_calls
        
        # Get unique patients
        session_patients = all_sessions.values('user').distinct().count()
        chat_patients = Chat.objects.filter(counsellor=request.user).values('user').distinct().count()
        call_patients = Call.objects.filter(counsellor=request.user).values('user').distinct().count()
        # Combine (may have overlap, but this gives an estimate)
        total_patients = max(session_patients, chat_patients, call_patients)
        
        # Get doctor profile for rating (use stored value if present, otherwise compute)
        profile = request.user.doctorprofile
        average_rating = float(profile.rating) if getattr(profile, 'rating', None) else None

        # Get total reviews for doctor from DoctorRating and compute average if needed
        from api.models import DoctorRating
        doctor_ratings_qs = DoctorRating.objects.filter(doctor=request.user)
        total_reviews = doctor_ratings_qs.count()
        if average_rating is None or average_rating == 0.0:
            avg_agg = doctor_ratings_qs.aggregate(avg=Avg('rating'))
            average_rating = float(avg_agg.get('avg') or 0.0)
        
        # Calculate earnings (simplified - can be customized)
        session_rate = 150  # Doctors might charge more than counsellors
        monthly_earnings = all_sessions.filter(
            start_time__gte=month_start,
            start_time__lt=now
        ).count() * session_rate
        total_earnings = completed_sessions * session_rate
        
        # Pending prescriptions
        pending_prescriptions = Prescription.objects.filter(
            doctor=request.user,
            status=Prescription.STATUS_PENDING
        ).count()
        # Additional computed metrics
        thirty_days_ago = now - timedelta(days=30)

        # Follow-up completion rate: proportion of follow-ups in the last 30 days that were completed
        followups_total = FollowUp.objects.filter(
            doctor=request.user,
            scheduled_date__gte=thirty_days_ago,
            scheduled_date__lt=now
        ).count()
        followups_completed = FollowUp.objects.filter(
            doctor=request.user,
            status=FollowUp.STATUS_COMPLETED,
            scheduled_date__gte=thirty_days_ago,
            scheduled_date__lt=now
        ).count()
        follow_up_rate = (followups_completed / followups_total) if followups_total > 0 else 0.0

        # No-show rate: proportion of sessions in the last 30 days marked as no_show
        sessions_30d = all_sessions.filter(
            start_time__gte=thirty_days_ago,
            start_time__lt=now
        )
        sessions_30d_count = sessions_30d.count()
        no_show_count = sessions_30d.filter(session_status='no_show').count()
        no_show_rate = (no_show_count / sessions_30d_count) if sessions_30d_count > 0 else 0.0

        # Prescriptions issued in the last 30 days
        prescriptions_30d = Prescription.objects.filter(
            doctor=request.user,
            created_at__gte=thirty_days_ago
        ).count()

        stats = {
            "total_consultations": total_consultations,
            "today_consultations": today_consultations,
            "upcoming_consultations": upcoming_sessions,
            "completed_consultations": completed_sessions,
            "average_rating": average_rating,
            "total_reviews": total_reviews,
            "total_patients": total_patients,
            "monthly_earnings": monthly_earnings,
            "total_earnings": total_earnings,
            "pending_prescriptions": pending_prescriptions,
            "follow_up_rate": follow_up_rate,
            "no_show_rate": no_show_rate,
            "prescriptions_30d": prescriptions_30d,
        }
        
        serializer = DoctorStatsSerializer(stats)
        return Response(serializer.data)


class DoctorPatientStatsView(APIView):
    """Get comprehensive patient statistics for doctors."""
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request: Request, user_id: int) -> Response:
        """Get comprehensive stats for a specific patient."""
        # Only doctors can access this
        if not hasattr(request.user, 'doctorprofile'):
            return Response(
                {"error": "Only doctors can view patient stats"},
                status=status.HTTP_403_FORBIDDEN
            )
        
        try:
            from django.contrib.auth.models import User
            target_user = User.objects.get(id=user_id)
        except User.DoesNotExist:
            return Response(
                {"error": "User not found"},
                status=status.HTTP_404_NOT_FOUND
            )
        
        # Verify doctor has interacted with this patient
        has_interaction = (
            Chat.objects.filter(user=target_user, counsellor=request.user).exists() or
            Call.objects.filter(user=target_user, counsellor=request.user).exists() or
            UpcomingSession.objects.filter(
                user=target_user,
                counsellor_name__icontains=(request.user.get_full_name() or request.user.username)
            ).exists()
        )
        
        if not has_interaction:
            return Response(
                {"error": "You can only view stats for patients you have interacted with"},
                status=status.HTTP_403_FORBIDDEN
            )
        
        now = timezone.now()
        thirty_days_ago = now - timedelta(days=30)
        
        # Get user profile
        profile, _ = UserProfile.objects.get_or_create(user=target_user)
        
        # Mood statistics
        mood_logs = MoodLog.objects.filter(user=target_user).order_by('-recorded_at')
        recent_moods = mood_logs.filter(recorded_at__gte=thirty_days_ago)
        avg_mood = recent_moods.aggregate(avg=Avg('value'))['avg'] or 0.0
        
        # Previous consultations
        previous_sessions = UpcomingSession.objects.filter(
            user=target_user,
            counsellor_name__icontains=(request.user.get_full_name() or request.user.username)
        ).order_by('-start_time')[:10]
        
        previous_calls = Call.objects.filter(
            user=target_user,
            counsellor=request.user
        ).order_by('-created_at')[:10]
        
        previous_chats = Chat.objects.filter(
            user=target_user,
            counsellor=request.user
        ).order_by('-created_at')[:10]
        
        # Build response
        data = {
            "patient": {
                "id": target_user.id,
                "username": target_user.username,
                "email": target_user.email,
                "full_name": profile.full_name or target_user.username,
            },
            "profile": {
                "age": profile.age,
                "gender": profile.gender,
                "last_mood": float(profile.last_mood),
                "last_mood_updated": profile.last_mood_updated.isoformat() if profile.last_mood_updated else None,
            },
            "mood_stats": {
                "current_mood": float(profile.last_mood),
                "average_mood_30d": float(avg_mood),
                "total_logs": mood_logs.count(),
                "recent_moods": [
                    {
                        "date": log.recorded_at.isoformat(),
                        "value": float(log.value),
                    }
                    for log in recent_moods[:10]
                ],
            },
            "consultation_history": {
                "total_sessions": previous_sessions.count(),
                "total_calls": previous_calls.count(),
                "total_chats": previous_chats.count(),
                "recent_sessions": [
                    {
                        "id": session.id,
                        "title": session.title,
                        "start_time": session.start_time.isoformat(),
                        "session_status": session.session_status,
                    }
                    for session in previous_sessions
                ],
                "recent_calls": [
                    {
                        "id": call.id,
                        "call_type": call.call_type,
                        "status": call.status,
                        "created_at": call.created_at.isoformat(),
                    }
                    for call in previous_calls
                ],
            },
        }
        
        return Response(data, status=status.HTTP_200_OK)


class DoctorNoteListCreateView(generics.ListCreateAPIView):
    """List and create doctor notes."""
    serializer_class = DoctorNoteSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        """Return notes for the current doctor."""
        if not hasattr(self.request.user, 'doctorprofile'):
            logger.warning(
                f"DoctorNoteListCreateView: User {self.request.user.username} (ID: {self.request.user.id}) "
                f"does not have doctorprofile"
            )
            return DoctorNote.objects.none()
        
        try:
            queryset = DoctorNote.objects.filter(doctor=self.request.user)
            
            # Filter by category if provided
            category = self.request.query_params.get('category')
            if category:
                queryset = queryset.filter(category=category)
            
            # Filter by pinned status
            is_pinned = self.request.query_params.get('is_pinned')
            if is_pinned is not None:
                queryset = queryset.filter(is_pinned=is_pinned.lower() == 'true')
            
            return queryset.order_by('-is_pinned', '-created_at')
        except Exception as e:
            logger.error(f"Error in DoctorNoteListCreateView.get_queryset: {e}", exc_info=True)
            return DoctorNote.objects.none()

    def list(self, request, *args, **kwargs):
        """Override list to handle errors gracefully."""
        try:
            return super().list(request, *args, **kwargs)
        except Exception as e:
            logger.error(f"Error in DoctorNoteListCreateView.list: {e}", exc_info=True)
            return Response(
                {"error": f"Failed to load notes: {str(e)}"},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR
            )

    def create(self, request, *args, **kwargs):
        """Override create to handle errors gracefully."""
        try:
            if not hasattr(request.user, 'doctorprofile'):
                logger.warning(
                    f"DoctorNoteListCreateView.create: User {request.user.username} (ID: {request.user.id}) "
                    f"does not have doctorprofile"
                )
                return Response(
                    {"error": "Only doctors can create notes"},
                    status=status.HTTP_403_FORBIDDEN
                )
            
            # Log the incoming request data for debugging
            logger.info(
                f"DoctorNoteListCreateView.create: User {request.user.username} (ID: {request.user.id}) "
                f"creating note with data: {request.data}"
            )
            
            # Validate serializer
            serializer = self.get_serializer(data=request.data)
            if not serializer.is_valid():
                logger.warning(
                    f"DoctorNoteListCreateView.create: Validation errors: {serializer.errors}"
                )
                return Response(
                    {"error": "Validation failed", "details": serializer.errors},
                    status=status.HTTP_400_BAD_REQUEST
                )
            
            # Perform create
            self.perform_create(serializer)
            headers = self.get_success_headers(serializer.data)
            
            logger.info(
                f"DoctorNoteListCreateView.create: Note created successfully with ID {serializer.instance.id}"
            )
            
            return Response(
                serializer.data,
                status=status.HTTP_201_CREATED,
                headers=headers
            )
        except Exception as e:
            logger.error(f"Error in DoctorNoteListCreateView.create: {e}", exc_info=True)
            return Response(
                {"error": f"Failed to create note: {str(e)}"},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR
            )

    def create(self, request, *args, **kwargs):
        """Override create to add comprehensive logging and error handling."""
        import logging
        logger = logging.getLogger(__name__)
        
        # Log the incoming request
        logger.info(f"ðŸ“ Doctor note creation request from user: {request.user.username} (ID: {request.user.id})")
        logger.info(f"   Request method: {request.method}")
        logger.info(f"   Request data: {request.data}")
        logger.info(f"   User authenticated: {request.user.is_authenticated}")
        
        # Check if user has doctor profile BEFORE serializer validation
        if not hasattr(request.user, 'doctorprofile'):
            logger.warning(f"âŒ User {request.user.username} (ID: {request.user.id}) attempted to create note but has no doctorprofile")
            return Response(
                {"detail": "Only doctors can create notes. Please ensure you have a doctor profile. Run: python backend/create_doctor.py"},
                status=status.HTTP_403_FORBIDDEN
            )
        
        logger.info(f"âœ… User {request.user.username} has doctor profile (ID: {request.user.doctorprofile.id})")
        
        # Validate serializer
        serializer = self.get_serializer(data=request.data)
        if not serializer.is_valid():
            logger.warning(f"âŒ Serializer validation failed: {serializer.errors}")
            return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)
        
        logger.info(f"âœ… Serializer is valid. Data: {serializer.validated_data}")
        
        # Create the note using perform_create
        try:
            self.perform_create(serializer)
            logger.info(f"âœ…âœ…âœ… perform_create completed successfully")
            
            # Get the created note
            note = serializer.instance
            if note and note.id:
                logger.info(f"âœ…âœ…âœ… Successfully created doctor note ID: {note.id}")
                logger.info(f"   Note text: {note.note_text[:100]}...")
                logger.info(f"   Doctor ID: {note.doctor_id}")
                
                # Verify in database
                try:
                    saved_note = DoctorNote.objects.get(id=note.id)
                    logger.info(f"âœ… Verified: Note {saved_note.id} exists in database")
                except DoctorNote.DoesNotExist:
                    logger.error(f"âŒ CRITICAL: Note {note.id} not found in database!")
            
            headers = self.get_success_headers(serializer.data)
            return Response(serializer.data, status=status.HTTP_201_CREATED, headers=headers)
        except Exception as e:
            logger.error(f"âŒ Error in create method: {str(e)}", exc_info=True)
            return Response(
                {"detail": f"Failed to create note: {str(e)}"},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR
            )

    def perform_create(self, serializer):
        """Create note for current doctor."""
        serializer.save(doctor=self.request.user)


class DoctorNoteDetailView(generics.RetrieveUpdateDestroyAPIView):
    """Get, update, or delete a specific doctor note."""
    serializer_class = DoctorNoteSerializer
    permission_classes = [permissions.IsAuthenticated]
    lookup_field = 'id'

    def get_queryset(self):
        """Return notes for the current doctor only."""
        if not hasattr(self.request.user, 'doctorprofile'):
            return DoctorNote.objects.none()
        return DoctorNote.objects.filter(doctor=self.request.user)


class UserClinicalNoteListCreateView(generics.ListCreateAPIView):
    """List and create user clinical notes."""
    serializer_class = UserClinicalNoteSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        """Return clinical notes for the current doctor."""
        if not hasattr(self.request.user, 'doctorprofile'):
            return UserClinicalNote.objects.none()
        
        queryset = UserClinicalNote.objects.filter(doctor=self.request.user).select_related('patient', 'consult')
        
        # Filter by patient_id if provided
        patient_id = self.request.query_params.get('patient_id')
        if patient_id:
            try:
                queryset = queryset.filter(patient_id=int(patient_id))
            except ValueError:
                pass
        
        # Filter by consult_id if provided
        consult_id = self.request.query_params.get('consult_id')
        if consult_id:
            try:
                queryset = queryset.filter(consult_id=int(consult_id))
            except ValueError:
                pass
        
        return queryset.order_by('-created_at')

    def get_serializer_class(self):
        """Use create serializer for POST requests."""
        if self.request.method == 'POST':
            return UserClinicalNoteCreateSerializer
        return UserClinicalNoteSerializer


class UserClinicalNoteDetailView(generics.RetrieveUpdateDestroyAPIView):
    """Get, update, or delete a specific clinical note."""
    serializer_class = UserClinicalNoteSerializer
    permission_classes = [permissions.IsAuthenticated]
    lookup_field = 'id'

    def get_queryset(self):
        """Return clinical notes for the current doctor only."""
        if not hasattr(self.request.user, 'doctorprofile'):
            return UserClinicalNote.objects.none()
        return UserClinicalNote.objects.filter(doctor=self.request.user)


class PrescriptionListCreateView(generics.ListCreateAPIView):
    """List and create prescriptions."""
    serializer_class = PrescriptionSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        """Return prescriptions for the current doctor."""
        if not hasattr(self.request.user, 'doctorprofile'):
            return Prescription.objects.none()
        
        queryset = Prescription.objects.filter(
            doctor=self.request.user
        ).select_related('patient', 'doctor').order_by('-created_at')
        
        # Filter by status
        status_param = self.request.query_params.get('status')
        if status_param:
            queryset = queryset.filter(status=status_param)
        
        # Filter by patient
        patient_id = self.request.query_params.get('patient_id')
        if patient_id:
            queryset = queryset.filter(patient_id=patient_id)
        
        return queryset

    def get_serializer_class(self):
        """Use create serializer for POST, regular serializer for GET."""
        if self.request.method == 'POST':
            return PrescriptionCreateSerializer
        return PrescriptionSerializer

    def perform_create(self, serializer):
        """Create prescription for current doctor - automatically set to signed."""
        if not hasattr(self.request.user, 'doctorprofile'):
            from rest_framework.exceptions import PermissionDenied
            raise PermissionDenied("Only doctors can create prescriptions")
        # Prescriptions are automatically signed when created (no sign step needed)
        serializer.save(doctor=self.request.user, status=Prescription.STATUS_SIGNED)


class PrescriptionDetailView(generics.RetrieveUpdateDestroyAPIView):
    """Get, update, or delete a specific prescription."""
    serializer_class = PrescriptionSerializer
    permission_classes = [permissions.IsAuthenticated]
    lookup_field = 'id'

    def get_queryset(self):
        """Return prescriptions for the current doctor only."""
        if not hasattr(self.request.user, 'doctorprofile'):
            return Prescription.objects.none()
        return Prescription.objects.filter(doctor=self.request.user)


# PrescriptionSignView removed - prescriptions are now automatically signed when created

class UserPrescriptionListView(generics.ListAPIView):
    """Get prescriptions for the current user (patient)."""
    serializer_class = PrescriptionSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        """Return prescriptions for the current user as a patient."""
        # Users can view their own prescriptions
        queryset = Prescription.objects.filter(
            patient=self.request.user
        ).exclude(status=Prescription.STATUS_CANCELLED).select_related('patient', 'doctor').order_by('-created_at')
        
        return queryset


class UserClinicalNoteListView(generics.ListAPIView):
    """Get clinical notes for the current user (patient)."""
    serializer_class = UserClinicalNoteSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        """Return clinical notes for the current user as a patient."""
        # Users can view their own clinical notes
        queryset = UserClinicalNote.objects.filter(
            patient=self.request.user
        ).select_related('patient', 'doctor', 'consult').order_by('-created_at')
        
        return queryset


class PrescriptionHistoryView(generics.ListAPIView):
    """Get prescription history for a patient."""
    serializer_class = PrescriptionSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        """Return prescription history for a specific patient."""
        if not hasattr(self.request.user, 'doctorprofile'):
            return Prescription.objects.none()
        
        patient_id = self.request.query_params.get('patient_id')
        if not patient_id:
            return Prescription.objects.none()
        
        # All prescriptions are now automatically signed, so show all (excluding cancelled)
        queryset = Prescription.objects.filter(
            doctor=self.request.user,
            patient_id=patient_id
        ).exclude(status=Prescription.STATUS_CANCELLED).select_related('patient', 'doctor').order_by('-created_at')
        
        return queryset


class FollowUpListCreateView(generics.ListCreateAPIView):
    """List and create follow-ups."""
    serializer_class = FollowUpSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        """Return follow-ups for the current doctor."""
        # If caller is a doctor, return their follow-ups
        if hasattr(self.request.user, 'doctorprofile'):
            queryset = FollowUp.objects.filter(
                doctor=self.request.user
            ).select_related('patient', 'doctor').order_by('scheduled_date')
            # Filter by status
        else:
            # Non-doctor callers may request their own follow-ups by passing patient_id
            patient_id = self.request.query_params.get('patient_id')
            if patient_id:
                try:
                    pid = int(patient_id)
                    if pid == self.request.user.id:
                        return FollowUp.objects.filter(patient=self.request.user).order_by('scheduled_date')
                except Exception:
                    pass
            return FollowUp.objects.none()
        
        # Filter by status
        status_param = self.request.query_params.get('status')
        if status_param:
            queryset = queryset.filter(status=status_param)
        
        # Filter by patient
        patient_id = self.request.query_params.get('patient_id')
        if patient_id:
            queryset = queryset.filter(patient_id=patient_id)
        
        # Filter by date range
        start_date = self.request.query_params.get('start_date')
        end_date = self.request.query_params.get('end_date')
        if start_date:
            queryset = queryset.filter(scheduled_date__gte=start_date)
        if end_date:
            queryset = queryset.filter(scheduled_date__lte=end_date)
        
        return queryset

    def perform_create(self, serializer):
        """Create follow-up for current doctor."""
        if not hasattr(self.request.user, 'doctorprofile'):
            from rest_framework.exceptions import PermissionDenied
            raise PermissionDenied("Only doctors can create follow-ups")
        serializer.save(doctor=self.request.user)


class FollowUpDetailView(generics.RetrieveUpdateDestroyAPIView):
    """Get, update, or delete a specific follow-up."""
    serializer_class = FollowUpSerializer
    permission_classes = [permissions.IsAuthenticated]
    lookup_field = 'id'

    def get_queryset(self):
        """Return follow-ups for the current doctor only."""
        if not hasattr(self.request.user, 'doctorprofile'):
            return FollowUp.objects.none()
        return FollowUp.objects.filter(doctor=self.request.user)


class UserFollowUpListView(generics.ListAPIView):
    """List follow-ups for the authenticated patient (user view)."""
    serializer_class = FollowUpSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        # Return follow-ups where the current user is the patient
        return FollowUp.objects.filter(patient=self.request.user).order_by('scheduled_date')


class DoctorTimeSlotListView(generics.ListCreateAPIView):
    """List and create doctor time slots."""
    serializer_class = DoctorTimeSlotSerializer
    permission_classes = [permissions.IsAuthenticated]
    def get_queryset(self):
        """Return time slots for the current doctor."""
        if not hasattr(self.request.user, 'doctorprofile'):
            return DoctorTimeSlot.objects.none()

        queryset = DoctorTimeSlot.objects.filter(
            doctor=self.request.user
        ).select_related('doctor')

        # Filter by date if provided
        date_param = self.request.query_params.get('date')
        if date_param:
            try:
                from datetime import datetime
                date_obj = datetime.strptime(date_param, '%Y-%m-%d').date()
                queryset = queryset.filter(date=date_obj)
            except ValueError:
                pass  # Invalid date format, ignore filter

        # Filter by date range if provided
        start_date = self.request.query_params.get('start_date')
        end_date = self.request.query_params.get('end_date')
        if start_date:
            try:
                from datetime import datetime
                start_date_obj = datetime.strptime(start_date, '%Y-%m-%d').date()
                queryset = queryset.filter(date__gte=start_date_obj)
            except ValueError:
                pass
        if end_date:
            try:
                from datetime import datetime
                end_date_obj = datetime.strptime(end_date, '%Y-%m-%d').date()
                queryset = queryset.filter(date__lte=end_date_obj)
            except ValueError:
                pass

        # Filter by availability
        is_available = self.request.query_params.get('is_available')
        if is_available is not None:
            queryset = queryset.filter(is_available=is_available.lower() == 'true')

        return queryset

    def create(self, request, *args, **kwargs):
        """Create time slot for current doctor."""
        if not hasattr(request.user, 'doctorprofile'):
            from rest_framework.exceptions import PermissionDenied
            raise PermissionDenied("Only doctors can create time slots")

        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        # Ensure is_available is True by default if not specified
        slot = serializer.save(doctor=request.user)
        if not slot.is_available:
            slot.is_available = True
            slot.save(update_fields=['is_available'])
        return Response(serializer.data, status=status.HTTP_201_CREATED)


class DoctorTimeSlotsPublicView(generics.ListAPIView):
    """Public read-only view to fetch a doctor's available time slots.

    URL: /api/doctors/<doctor_id>/time-slots/
    Query params supported: start_date, end_date (YYYY-MM-DD)
    """
    serializer_class = DoctorTimeSlotSerializer
    permission_classes = [permissions.AllowAny]

    def get_queryset(self):
        from datetime import datetime, date, time as dtime
        from django.utils import timezone
        from api.models import UpcomingSession

        doctor_id = self.kwargs.get('doctor_id')
        if not doctor_id:
            return DoctorTimeSlot.objects.none()

        queryset = DoctorTimeSlot.objects.filter(doctor_id=doctor_id, is_available=True)

        # Filter by date range
        start_date = self.request.query_params.get('start_date')
        end_date = self.request.query_params.get('end_date')
        try:
            if start_date:
                sd = datetime.strptime(start_date, '%Y-%m-%d').date()
                queryset = queryset.filter(date__gte=sd)
            else:
                # default: from today onwards
                today = date.today()
                queryset = queryset.filter(date__gte=today)
                # exclude any slots earlier than now today
                now = timezone.localtime()
                queryset = queryset.exclude(date=today, start_time__lte=now.time())
            if end_date:
                ed = datetime.strptime(end_date, '%Y-%m-%d').date()
                queryset = queryset.filter(date__lte=ed)
        except ValueError:
            pass

        # Exclude slots that already have booked sessions
        # Get all booked sessions for this doctor (excluding cancelled and completed)
        # Only active sessions (scheduled, in_progress) should block slots
        booked_sessions = UpcomingSession.objects.filter(
            doctor_id=doctor_id,
            session_status__in=['scheduled', 'in_progress']
        )
        
        # Build a list of (date, time) tuples for booked slots
        # Convert UTC session times to local timezone for comparison with time slots
        booked_datetimes = set()
        for session in booked_sessions:
            if session.start_time:
                local_start_time = timezone.localtime(session.start_time)
                booked_datetimes.add((local_start_time.date(), local_start_time.time()))
        
        # Filter queryset to exclude booked slots
        # We need to check each slot against booked sessions
        # Since we can't easily do this in a single query, we'll filter in Python
        # but only for a reasonable number of slots
        available_slot_ids = []
        for slot in queryset:
            slot_key = (slot.date, slot.start_time)
            # Slot is available if:
            # 1. is_available=True (not manually marked as unavailable)
            # 2. No active session is booked for this time
            if slot_key not in booked_datetimes:
                available_slot_ids.append(slot.id)
        
        if available_slot_ids:
            return DoctorTimeSlot.objects.filter(id__in=available_slot_ids).order_by('date', 'start_time')
        else:
            return DoctorTimeSlot.objects.none()
    
    def list(self, request, *args, **kwargs):
        """Override list to ensure slots are returned even if queryset is empty."""
        queryset = self.get_queryset()
        serializer = self.get_serializer(queryset, many=True)
        return Response(serializer.data)


class DoctorTimeSlotDetailView(generics.RetrieveUpdateDestroyAPIView):
    """Get, update, or delete a specific doctor time slot."""
    serializer_class = DoctorTimeSlotSerializer
    permission_classes = [permissions.IsAuthenticated]
    lookup_field = 'id'

    def get_queryset(self):
        """Return time slots for the current doctor only, or allow any authenticated user to update availability."""
        if hasattr(self.request.user, 'doctorprofile'):
            # Doctors can see and manage their own slots
            return DoctorTimeSlot.objects.filter(doctor=self.request.user)
        else:
            # Regular users can only see slots (for booking), but can update is_available
            return DoctorTimeSlot.objects.all()
    
    def update(self, request, *args, **kwargs):
        """Allow updating slot availability for booking."""
        partial = kwargs.pop('partial', False)
        instance = self.get_object()
        
        # If user is not the doctor, only allow updating is_available field
        if not hasattr(request.user, 'doctorprofile') or instance.doctor != request.user:
            # Only allow updating is_available for booking
            if 'is_available' in request.data and len(request.data) == 1:
                instance.is_available = request.data.get('is_available', False)
                instance.save(update_fields=['is_available'])
                serializer = self.get_serializer(instance)
                return Response(serializer.data)
            else:
                from rest_framework.exceptions import PermissionDenied
                raise PermissionDenied("Only the doctor can modify slot details. Users can only mark slots as unavailable when booking.")
        
        # Doctor can update all fields
        serializer = self.get_serializer(instance, data=request.data, partial=partial)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return Response(serializer.data)


class DoctorBlockedTimeListView(generics.ListCreateAPIView):
    """List and create doctor blocked times."""
    serializer_class = DoctorBlockedTimeSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        """Return blocked times for the current doctor."""
        if not hasattr(self.request.user, 'doctorprofile'):
            return DoctorBlockedTime.objects.none()
        
        return DoctorBlockedTime.objects.filter(
            doctor=self.request.user
        ).select_related('doctor')

    def create(self, request, *args, **kwargs):
        """Create blocked time for current doctor."""
        if not hasattr(request.user, 'doctorprofile'):
            from rest_framework.exceptions import PermissionDenied
            raise PermissionDenied("Only doctors can create blocked times")
        
        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        serializer.save(doctor=request.user)
        return Response(serializer.data, status=status.HTTP_201_CREATED)


class DoctorBlockedTimeDetailView(generics.RetrieveUpdateDestroyAPIView):
    """Get, update, or delete a specific doctor blocked time."""
    serializer_class = DoctorBlockedTimeSerializer
    permission_classes = [permissions.IsAuthenticated]
    lookup_field = 'id'

    def get_queryset(self):
        """Return blocked times for the current doctor only."""
        if not hasattr(self.request.user, 'doctorprofile'):
            return DoctorBlockedTime.objects.none()
        return DoctorBlockedTime.objects.filter(doctor=self.request.user)