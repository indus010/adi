"""Counsellor-specific views."""
from datetime import timedelta
from typing import Any

from django.db.models import Q, Avg, Count
from django.utils import timezone
from rest_framework import generics, permissions, status
from rest_framework.request import Request
from rest_framework.response import Response
from rest_framework.views import APIView

from ..models import (
    Call, Chat, ChatMessage, CounsellorProfile, CounsellorSignup, CounsellorTimeSlot, CounsellorBlockedTime, 
    UpcomingSession, UserProfile, MoodLog, WellnessTask, MyJournal, MeditationSession,
    BreathingSession, ContentInteraction, UserActivity, AssessmentResult, UserFeedback,
    GuidanceResource, Prescription
)
from ..serializers import (
    CounsellorAppointmentSerializer,
    CounsellorBlockedTimeSerializer,
    CounsellorProfileSerializer,
    CounsellorSignupSerializer,
    CounsellorStatsSerializer,
    CounsellorTimeSlotSerializer,
)


class CounsellorProfileView(generics.RetrieveUpdateAPIView):
    serializer_class = CounsellorProfileSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_object(self):
        if not hasattr(self.request.user, 'counsellorprofile'):
            from django.http import Http404
            raise Http404("Counsellor profile not found")
        return self.request.user.counsellorprofile


class CounsellorAppointmentsView(generics.ListAPIView):
    serializer_class = CounsellorAppointmentSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        if not hasattr(self.request.user, 'counsellorprofile'):
            return UpcomingSession.objects.none()
        
        # Get all sessions where counsellor is assigned to this counselor
        queryset = UpcomingSession.objects.filter(
            counsellor=self.request.user
        ).select_related('user', 'counsellor').order_by('start_time')
        
        # Filter by status if provided
        status = self.request.query_params.get('status', None)
        now = timezone.now()
        if status == 'upcoming':
            queryset = queryset.filter(start_time__gt=now)
        elif status == 'completed':
            queryset = queryset.filter(start_time__lt=now)
        elif status == 'today':
            today_start = now.replace(hour=0, minute=0, second=0, microsecond=0)
            today_end = today_start + timedelta(days=1)
            queryset = queryset.filter(start_time__gte=today_start, start_time__lt=today_end)
        
        return queryset


class CounsellorStatsView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request: Request) -> Response:
        if not hasattr(request.user, 'counsellorprofile'):
            return Response(
                {"error": "Counsellor profile not found"},
                status=status.HTTP_404_NOT_FOUND
            )
        
        counsellor_name = request.user.counsellorprofile.user.get_full_name() or request.user.username
        now = timezone.now()
        today_start = now.replace(hour=0, minute=0, second=0, microsecond=0)
        month_start = now.replace(day=1, hour=0, minute=0, second=0, microsecond=0)
        
        # Get all sessions for this counselor (UpcomingSession records)
        all_sessions = UpcomingSession.objects.filter(
            counsellor_name__icontains=counsellor_name
        )
        
        # Count completed chats and calls for this counselor
        completed_chats = Chat.objects.filter(
            counsellor=request.user,
            status='completed'
        ).count()
        
        completed_calls = Call.objects.filter(
            counsellor=request.user,
            status='ended'
        ).count()
        
        # Total sessions = formal sessions + completed chats + completed calls
        formal_sessions = all_sessions.count()
        total_sessions = formal_sessions + completed_chats + completed_calls
        
        today_sessions = all_sessions.filter(
            start_time__gte=today_start,
            start_time__lt=today_start + timedelta(days=1)
        ).count()
        
        # Add today's chats and calls (use created_at for both since that's when they started)
        today_chats = Chat.objects.filter(
            counsellor=request.user,
            status='completed',
            created_at__gte=today_start,
            created_at__lt=today_start + timedelta(days=1)
        ).count()
        today_calls = Call.objects.filter(
            counsellor=request.user,
            status='ended',
            created_at__gte=today_start,
            created_at__lt=today_start + timedelta(days=1)
        ).count()
        today_sessions += today_chats + today_calls
        
        upcoming_sessions = all_sessions.filter(start_time__gt=now).count()
        completed_sessions = all_sessions.filter(start_time__lt=now).count() + completed_chats + completed_calls
        
        # Get unique clients from all sources
        session_clients = all_sessions.values('user').distinct().count()
        chat_clients = Chat.objects.filter(counsellor=request.user).values('user').distinct().count()
        call_clients = Call.objects.filter(counsellor=request.user).values('user').distinct().count()
        total_clients = session_clients + chat_clients + call_clients  # May have some overlap
        
        # Get counselor profile for rating
        profile = request.user.counsellorprofile
        average_rating = float(profile.rating)
        
        # Get total reviews/ratings count
        from api.models import SessionRating
        total_reviews = SessionRating.objects.filter(counsellor=request.user).count()
        
        # Calculate earnings (simplified - 100 per session)
        session_rate = 100
        monthly_earnings = all_sessions.filter(
            start_time__gte=month_start,
            start_time__lt=now
        ).count() * session_rate
        total_earnings = completed_sessions * session_rate
        
        # Get queued chats count
        queued_chats = Chat.objects.filter(
            status="queued",
            counsellor__isnull=True
        ).count()
        
        stats = {
            "total_sessions": total_sessions,
            "today_sessions": today_sessions,
            "upcoming_sessions": upcoming_sessions,
            "completed_sessions": completed_sessions,
            "average_rating": average_rating,
            "total_reviews": total_reviews,
            "total_clients": total_clients,
            "monthly_earnings": monthly_earnings,
            "total_earnings": total_earnings,
            "queued_chats": queued_chats,
        }
        
        serializer = CounsellorStatsSerializer(stats)
        return Response(serializer.data)


class CounsellorTimeSlotListView(generics.ListCreateAPIView):
    """List and create counsellor time slots."""
    serializer_class = CounsellorTimeSlotSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        """Return time slots for the current counsellor."""
        if not hasattr(self.request.user, 'counsellorprofile'):
            return CounsellorTimeSlot.objects.none()
        
        queryset = CounsellorTimeSlot.objects.filter(
            counsellor=self.request.user
        ).select_related('counsellor')
        
        # Filter by day of week if provided
        day_of_week = self.request.query_params.get('day_of_week')
        if day_of_week:
            queryset = queryset.filter(day_of_week=day_of_week)
        
        # Filter by availability
        is_available = self.request.query_params.get('is_available')
        if is_available is not None:
            queryset = queryset.filter(is_available=is_available.lower() == 'true')
        
        return queryset

    def create(self, request, *args, **kwargs):
        """Create time slot for current counsellor."""
        if not hasattr(request.user, 'counsellorprofile'):
            from rest_framework.exceptions import PermissionDenied
            raise PermissionDenied("Only counsellors can create time slots")
        
        # Get serializer with request data
        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        
        # Save with counsellor set from request.user
        serializer.save(counsellor=request.user)
        
        return Response(serializer.data, status=status.HTTP_201_CREATED)


class CounsellorTimeSlotDetailView(generics.RetrieveUpdateDestroyAPIView):
    """Get, update, or delete a specific time slot."""
    serializer_class = CounsellorTimeSlotSerializer
    permission_classes = [permissions.IsAuthenticated]
    lookup_field = 'id'

    def get_queryset(self):
        """Return time slots for the current counsellor only."""
        if not hasattr(self.request.user, 'counsellorprofile'):
            return CounsellorTimeSlot.objects.none()
        return CounsellorTimeSlot.objects.filter(counsellor=self.request.user)


class CounsellorBlockedTimeListView(generics.ListCreateAPIView):
    """List and create counsellor blocked time off."""
    serializer_class = CounsellorBlockedTimeSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        """Return blocked times for the current counsellor."""
        if not hasattr(self.request.user, 'counsellorprofile'):
            return CounsellorBlockedTime.objects.none()
        
        queryset = CounsellorBlockedTime.objects.filter(
            counsellor=self.request.user
        ).select_related('counsellor')
        
        # Filter by date range if provided
        start_date = self.request.query_params.get('start_date')
        end_date = self.request.query_params.get('end_date')
        if start_date:
            queryset = queryset.filter(end_date__gte=start_date)
        if end_date:
            queryset = queryset.filter(start_date__lte=end_date)
        
        return queryset.order_by('start_date', 'start_time')

    def perform_create(self, serializer):
        """Create blocked time for current counsellor."""
        if not hasattr(self.request.user, 'counsellorprofile'):
            from rest_framework.exceptions import PermissionDenied
            raise PermissionDenied("Only counsellors can create blocked time")
        serializer.save(counsellor=self.request.user)


class CounsellorBlockedTimeDetailView(generics.RetrieveUpdateDestroyAPIView):
    """Get, update, or delete a specific blocked time."""
    serializer_class = CounsellorBlockedTimeSerializer
    permission_classes = [permissions.IsAuthenticated]
    lookup_field = 'id'

    def get_queryset(self):
        """Return blocked times for the current counsellor only."""
        if not hasattr(self.request.user, 'counsellorprofile'):
            return CounsellorBlockedTime.objects.none()
        return CounsellorBlockedTime.objects.filter(counsellor=self.request.user)


class UserStatsView(APIView):
    """Get comprehensive user statistics and activity for counsellors."""
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request: Request, user_id: int) -> Response:
        """Get comprehensive stats for a specific user."""
        # Only counsellors can access this
        if not hasattr(request.user, 'counsellorprofile'):
            return Response(
                {"error": "Only counsellors can view user stats"},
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
        
        # Verify counsellor has interacted with this user (via chat or call)
        has_interaction = (
            Chat.objects.filter(user=target_user, counsellor=request.user).exists() or
            Call.objects.filter(user=target_user, counsellor=request.user).exists() or
            UpcomingSession.objects.filter(user=target_user, counsellor=request.user).exists()
        )
        
        if not has_interaction:
            return Response(
                {"error": "You can only view stats for users you have interacted with"},
                status=status.HTTP_403_FORBIDDEN
            )
        
        now = timezone.now()
        thirty_days_ago = now - timedelta(days=30)
        seven_days_ago = now - timedelta(days=7)
        
        # Get user profile
        profile, _ = UserProfile.objects.get_or_create(user=target_user)
        
        # Mood statistics
        mood_logs = MoodLog.objects.filter(user=target_user).order_by('-recorded_at')
        recent_moods = mood_logs.filter(recorded_at__gte=thirty_days_ago)
        avg_mood = recent_moods.aggregate(avg=Avg('value'))['avg'] or 0.0
        
        # Wellness tasks
        total_tasks = WellnessTask.objects.filter(user=target_user).count()
        completed_tasks = WellnessTask.objects.filter(user=target_user, is_completed=True).count()
        pending_tasks = WellnessTask.objects.filter(user=target_user, is_completed=False).count()
        recent_pending_tasks = WellnessTask.objects.filter(
            user=target_user, 
            is_completed=False,
            created_at__gte=seven_days_ago
        )[:10]
        
        # Journal entries
        journal_entries = MyJournal.objects.filter(user=target_user).order_by('-date')[:10]
        total_journal_entries = MyJournal.objects.filter(user=target_user).count()
        
        # Meditation sessions (via ContentInteraction)
        meditation_interactions = ContentInteraction.objects.filter(
            user=target_user,
            content_type=ContentInteraction.CONTENT_TYPE_MEDITATION
        )
        meditation_completed = meditation_interactions.filter(
            interaction_type=ContentInteraction.INTERACTION_COMPLETE
        ).count()
        meditation_total = meditation_interactions.count()
        recent_meditation = meditation_interactions.filter(
            created_at__gte=seven_days_ago
        ).order_by('-created_at')[:5]
        
        # Breathing sessions
        breathing_sessions = BreathingSession.objects.filter(user=target_user).order_by('-created_at')
        total_breathing = breathing_sessions.count()
        recent_breathing = breathing_sessions.filter(created_at__gte=seven_days_ago)[:5]
        
        # Content interactions (for blogs/resources)
        resource_interactions = ContentInteraction.objects.filter(
            user=target_user,
            content_type__in=[ContentInteraction.CONTENT_TYPE_RESOURCE, ContentInteraction.CONTENT_TYPE_ASSESSMENT]
        )
        viewed_resources = resource_interactions.filter(
            interaction_type=ContentInteraction.INTERACTION_VIEW
        ).count()
        completed_resources = resource_interactions.filter(
            interaction_type=ContentInteraction.INTERACTION_COMPLETE
        ).count()
        completed_resource_ids = set(
            resource_interactions.filter(
                interaction_type=ContentInteraction.INTERACTION_COMPLETE
            ).values_list('content_id', flat=True)
        )
        pending_resources = GuidanceResource.objects.exclude(
            id__in=completed_resource_ids
        )[:10]
        
        # Previous connections (chats and calls)
        previous_chats = Chat.objects.filter(
            user=target_user,
            counsellor=request.user
        ).order_by('-created_at')[:10]
        
        previous_calls = Call.objects.filter(
            user=target_user,
            counsellor=request.user
        ).order_by('-created_at')[:10]
        
        previous_sessions = UpcomingSession.objects.filter(
            user=target_user,
            counsellor=request.user
        ).order_by('-start_time')[:10]
        
        # User activity
        recent_activity = UserActivity.objects.filter(
            user=target_user
        ).order_by('-created_at')[:20]
        
        # Assessment results
        assessment_results = AssessmentResult.objects.filter(
            user=target_user
        ).order_by('-created_at')[:5]
        
        # Suggestions from previous feedback
        previous_feedback = UserFeedback.objects.filter(
            user=target_user,
            counsellor=request.user
        ).order_by('-created_at')[:5]
        
        # Medications (Prescriptions) - get all prescriptions for this user
        prescriptions = Prescription.objects.filter(patient=target_user).select_related('doctor').order_by('-created_at')
        active_prescriptions = prescriptions.filter(status=Prescription.STATUS_SIGNED)[:10]
        pending_prescriptions = prescriptions.filter(status=Prescription.STATUS_PENDING)[:10]
        prescription_history = prescriptions.filter(status__in=[Prescription.STATUS_SIGNED, Prescription.STATUS_SENT])[:20]
        
        # Exercises (Wellness Tasks) - enhance with exercise-specific info
        exercise_tasks = WellnessTask.objects.filter(
            user=target_user,
            category__in=[WellnessTask.CATEGORY_DAILY, WellnessTask.CATEGORY_EVENING]
        )
        exercise_completed = exercise_tasks.filter(is_completed=True).count()
        exercise_pending = exercise_tasks.filter(is_completed=False).count()
        recent_exercises = exercise_tasks.order_by('-created_at')[:10]
        
        # Pending blocks (Wellness tasks that are not completed - these are the "blocks" user needs to complete)
        pending_blocks = WellnessTask.objects.filter(
            user=target_user,
            is_completed=False
        ).order_by('-created_at')[:20]
        
        # Build response
        data = {
            "user": {
                "id": target_user.id,
                "username": target_user.username,
                "email": target_user.email,
                "full_name": profile.full_name or target_user.username,
            },
            "profile": {
                "age": profile.age,
                "gender": profile.gender,
                "wallet_minutes": profile.wallet_minutes,
                "last_mood": float(profile.last_mood),
                "last_mood_updated": profile.last_mood_updated.isoformat() if profile.last_mood_updated else None,
            },
            "mood_stats": {
                "current_mood": float(profile.last_mood),
                "average_mood_30d": float(avg_mood),
                "total_logs": mood_logs.count(),
                "recent_logs_30d": recent_moods.count(),
                "recent_moods": [
                    {
                        "date": log.recorded_at.isoformat(),
                        "value": float(log.value),
                    }
                    for log in recent_moods[:10]
                ],
            },
            "wellness_tasks": {
                "total": total_tasks,
                "completed": completed_tasks,
                "pending": pending_tasks,
                "completion_rate": (completed_tasks / total_tasks * 100) if total_tasks > 0 else 0,
                "pending_tasks": [
                    {
                        "id": task.id,
                        "title": task.title,
                        "category": task.category,
                        "created_at": task.created_at.isoformat(),
                    }
                    for task in recent_pending_tasks
                ],
            },
            "journal": {
                "total_entries": total_journal_entries,
                "recent_entries": [
                    {
                        "id": entry.id,
                        "entry": entry.entry,
                        "emoji": entry.emoji,
                        "date": entry.date.isoformat(),
                        "preview": entry.write_something[:100] if entry.write_something else "",
                    }
                    for entry in journal_entries
                ],
            },
            "meditation": {
                "total_sessions": meditation_total,
                "completed_sessions": meditation_completed,
                "completion_rate": (meditation_completed / meditation_total * 100) if meditation_total > 0 else 0,
                "recent_sessions": [
                    {
                        "content_id": interaction.content_id,
                        "interaction_type": interaction.interaction_type,
                        "progress": interaction.progress_percentage,
                        "duration": interaction.duration_seconds,
                        "created_at": interaction.created_at.isoformat(),
                    }
                    for interaction in recent_meditation
                ],
            },
            "breathing": {
                "total_sessions": total_breathing,
                "recent_sessions": [
                    {
                        "id": session.id,
                        "total_duration": session.total_duration_seconds,
                        "cycles": session.inhale_count,
                        "created_at": session.created_at.isoformat(),
                    }
                    for session in recent_breathing
                ],
            },
            "content_interactions": {
                "resources_viewed": viewed_resources,
                "resources_completed": completed_resources,
                "pending_resources": [
                    {
                        "id": resource.id,
                        "title": resource.title,
                        "category": resource.category,
                    }
                    for resource in pending_resources
                ],
            },
            "previous_connections": {
                "total_chats": Chat.objects.filter(user=target_user, counsellor=request.user).count(),
                "total_calls": Call.objects.filter(user=target_user, counsellor=request.user).count(),
                "total_sessions": UpcomingSession.objects.filter(user=target_user, counsellor=request.user).count(),
                "recent_chats": [
                    {
                        "id": chat.id,
                        "status": chat.status,
                        "created_at": chat.created_at.isoformat(),
                        "message_count": ChatMessage.objects.filter(chat=chat).count(),
                    }
                    for chat in previous_chats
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
                "recent_sessions": [
                    {
                        "id": session.id,
                        "title": session.title,
                        "session_type": session.session_type,
                        "start_time": session.start_time.isoformat(),
                        "session_status": session.session_status,
                    }
                    for session in previous_sessions
                ],
            },
            "recent_activity": [
                {
                    "activity_type": activity.activity_type,
                    "screen_name": activity.screen_name,
                    "created_at": activity.created_at.isoformat(),
                }
                for activity in recent_activity
            ],
            "assessments": [
                {
                    "id": result.id,
                    "assessment_id": result.assessment_id,
                    "score": result.total_score,
                    "completed_at": result.created_at.isoformat() if result.created_at else None,
                }
                for result in assessment_results
            ],
            "previous_feedback": [
                {
                    "id": feedback.id,
                    "issue_category": feedback.issue_category,
                    "priority": feedback.priority,
                    "created_at": feedback.created_at.isoformat(),
                    "feedback_text": feedback.feedback_text[:200] if feedback.feedback_text else "",
                }
                for feedback in previous_feedback
            ],
            "medications": {
                "total": prescriptions.count(),
                "active": active_prescriptions.count(),
                "pending": pending_prescriptions.count(),
                "active_prescriptions": [
                    {
                        "id": rx.id,
                        "medication": rx.medication,
                        "strength": rx.strength,
                        "frequency": rx.frequency,
                        "duration": rx.duration,
                        "instructions": rx.instructions,
                        "status": rx.status,
                        "prescribed_date": rx.created_at.isoformat(),
                        "doctor_name": rx.doctor.get_full_name() or rx.doctor.username,
                    }
                    for rx in active_prescriptions
                ],
                "pending_prescriptions": [
                    {
                        "id": rx.id,
                        "medication": rx.medication,
                        "strength": rx.strength,
                        "frequency": rx.frequency,
                        "duration": rx.duration,
                        "instructions": rx.instructions,
                        "status": rx.status,
                        "prescribed_date": rx.created_at.isoformat(),
                        "doctor_name": rx.doctor.get_full_name() or rx.doctor.username,
                    }
                    for rx in pending_prescriptions
                ],
                "history": [
                    {
                        "id": rx.id,
                        "medication": rx.medication,
                        "strength": rx.strength,
                        "frequency": rx.frequency,
                        "duration": rx.duration,
                        "instructions": rx.instructions,
                        "status": rx.status,
                        "prescribed_date": rx.created_at.isoformat(),
                        "doctor_name": rx.doctor.get_full_name() or rx.doctor.username,
                    }
                    for rx in prescription_history
                ],
            },
            "exercises": {
                "total": exercise_tasks.count(),
                "completed": exercise_completed,
                "pending": exercise_pending,
                "completion_rate": (exercise_completed / exercise_tasks.count() * 100) if exercise_tasks.count() > 0 else 0,
                "recent_exercises": [
                    {
                        "id": task.id,
                        "title": task.title,
                        "category": task.category,
                        "is_completed": task.is_completed,
                        "created_at": task.created_at.isoformat(),
                        "updated_at": task.updated_at.isoformat(),
                    }
                    for task in recent_exercises
                ],
            },
            "pending_blocks": [
                {
                    "id": task.id,
                    "title": task.title,
                    "category": task.category,
                    "created_at": task.created_at.isoformat(),
                    "days_pending": (now - task.created_at).days,
                }
                for task in pending_blocks
            ],
        }
        
        return Response(data, status=status.HTTP_200_OK)


class CounsellorSignupListView(generics.ListAPIView):
    """List all counsellor signup attempts. Admin/staff only."""
    serializer_class = CounsellorSignupSerializer
    permission_classes = [permissions.IsAdminUser]

    def get_queryset(self):
        """Return signup records with optional filtering."""
        queryset = CounsellorSignup.objects.all().select_related('user')
        
        # Filter by completion status
        is_completed = self.request.query_params.get('is_completed')
        if is_completed is not None:
            queryset = queryset.filter(is_completed=is_completed.lower() == 'true')
        
        # Filter by email
        email = self.request.query_params.get('email')
        if email:
            queryset = queryset.filter(email__icontains=email)
        
        return queryset.order_by('-created_at')