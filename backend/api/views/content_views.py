"""Content-related views (reports, guidance, music, meditation)."""
from collections import defaultdict
from typing import Any

from django.db.models import Avg, Count
from django.db.models.functions import TruncDate
from django.utils import timezone
from rest_framework import permissions, status
from rest_framework.request import Request
from rest_framework.response import Response
from rest_framework.views import APIView

from ..models import (
    Affirmation,
    BreathingSession,
    GuidanceResource,
    MeditationSession,
    MindCareBooster,
    MindCareBoosterGameAttempt,
    MoodLog,
    MusicTrack,
    UpcomingSession,
    UserProfile,
    WellnessTask,
)
from ..serializers import (
    AffirmationSerializer,
    BreathingSessionSerializer,
    GuidanceResourceSerializer,
    MeditationSessionSerializer,
    MindCareBoosterSerializer,
    MusicTrackSerializer,
)


class ReportsAnalyticsView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request: Request) -> Response:
        user = request.user
        now = timezone.now()
        seven_days_ago = now - timezone.timedelta(days=6)
        thirty_days_ago = now - timezone.timedelta(days=29)

        weekly_logs = (
            MoodLog.objects.filter(user=user, recorded_at__date__gte=seven_days_ago.date())
            .annotate(day=TruncDate("recorded_at"))
            .values("day")
            .annotate(average=Avg("value"), count=Count("id"))
            .order_by("day")
        )
        monthly_logs = (
            MoodLog.objects.filter(user=user, recorded_at__date__gte=thirty_days_ago.date())
            .annotate(day=TruncDate("recorded_at"))
            .values("day")
            .annotate(average=Avg("value"), count=Count("id"))
            .order_by("day")
        )

        weekly_data = [
            {"date": entry["day"].isoformat(), "average": round(entry["average"], 2), "count": entry["count"]}
            for entry in weekly_logs
        ]
        monthly_data = [
            {"date": entry["day"].isoformat(), "average": round(entry["average"], 2), "count": entry["count"]}
            for entry in monthly_logs
        ]

        tasks_qs = WellnessTask.objects.filter(user=user)
        tasks_total = tasks_qs.count()
        tasks_completed = tasks_qs.filter(is_completed=True).count()
        tasks_daily = tasks_qs.filter(category=WellnessTask.CATEGORY_DAILY).count()
        tasks_evening = tasks_qs.filter(category=WellnessTask.CATEGORY_EVENING).count()
        completion_rate = (tasks_completed / tasks_total) if tasks_total else 0

        top_tasks = list(
            tasks_qs.values("title")
            .annotate(total=Count("id"))
            .order_by("-total", "title")[:5]
        )

        sessions_qs = UpcomingSession.objects.filter(user=user)
        total_sessions = sessions_qs.count()
        upcoming_sessions = sessions_qs.filter(start_time__gte=now).count()
        past_sessions = total_sessions - upcoming_sessions

        profile, _ = UserProfile.objects.get_or_create(user=user)

        if completion_rate >= 0.7 and weekly_data:
            insight = "Fantastic consistency! You're completing most of your planned tasks."
        elif upcoming_sessions == 0 and total_sessions > 0:
            insight = "You have no upcoming sessions. Consider booking a follow-up to stay on track."
        elif profile.last_mood <= 2:
            insight = "Your recent mood updates seem low. Try a relaxation activity or journaling."
        else:
            insight = "Great work staying engaged with your wellness plan. Keep the momentum going!"

        return Response(
            {
                "mood": {
                    "weekly": weekly_data,
                    "monthly": monthly_data,
                },
                "tasks": {
                    "total": tasks_total,
                    "completed": tasks_completed,
                    "completion_rate": round(completion_rate, 2),
                    "by_category": {
                        "daily": tasks_daily,
                        "evening": tasks_evening,
                    },
                    "top_tasks": top_tasks,
                },
                "sessions": {
                    "total": total_sessions,
                    "upcoming": upcoming_sessions,
                    "completed": past_sessions if past_sessions > 0 else 0,
                },
                "wallet": {"minutes": profile.wallet_minutes},
                "insight": insight,
            }
        )


class ProfessionalGuidanceListView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request: Request) -> Response:
        resource_type = request.query_params.get("type")
        category = request.query_params.get("category")
        featured = request.query_params.get("featured")

        queryset = GuidanceResource.objects.all()
        if resource_type:
            queryset = queryset.filter(resource_type=resource_type)
        if category:
            queryset = queryset.filter(category__iexact=category)
        if featured:
            queryset = queryset.filter(is_featured=True)

        serializer = GuidanceResourceSerializer(queryset, many=True)
        categories = (
            GuidanceResource.objects.exclude(category="")
            .order_by("category")
            .values_list("category", flat=True)
            .distinct()
        )
        return Response(
            {
                "resources": serializer.data,
                "categories": list(categories),
            }
        )


class MusicTrackListView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request: Request) -> Response:
        mood = request.query_params.get("mood")
        queryset = MusicTrack.objects.all()
        if mood:
            queryset = queryset.filter(mood=mood)

        serializer = MusicTrackSerializer(queryset, many=True)
        moods = (
            MusicTrack.objects.order_by("mood")
            .values_list("mood", flat=True)
            .distinct()
        )
        return Response(
            {
                "tracks": serializer.data,
                "moods": list(moods),
                "count": queryset.count(),
            }
        )


class MusicTrackRegisterView(APIView):
    """Register a music track (create if doesn't exist, return existing if found)."""
    permission_classes = []  # Allow anonymous access

    def post(self, request: Request) -> Response:
        title = request.data.get("title", "").strip()
        if not title:
            return Response(
                {"error": "Title is required"},
                status=status.HTTP_400_BAD_REQUEST
            )

        # Get user info if authenticated
        user = request.user if request.user.is_authenticated else None
        userid = user.id if user else None
        
        # Get user's full name
        user_full_name = ""
        if user:
            user_full_name = user.get_full_name()
            if not user_full_name.strip():
                # Try to get from profile
                if hasattr(user, 'profile') and user.profile.full_name:
                    user_full_name = user.profile.full_name
                else:
                    # Fallback to username
                    user_full_name = user.username

        # Try to get existing track by title
        track, created = MusicTrack.objects.get_or_create(
            title=title,
            defaults={
                "user": user,
                "userid": userid,
                "username": user_full_name,
                "description": request.data.get("description", "").strip(),
                "duration_seconds": request.data.get("duration_seconds", 180),
                "audio_url": request.data.get("audio_url", "").strip(),
                "mood": request.data.get("mood", MusicTrack.MOOD_CALM),
                "thumbnail": request.data.get("thumbnail", "").strip(),
            }
        )

        # If track already exists, update fields if provided
        if not created:
            # Update user info if authenticated
            if user:
                track.user = user
                track.userid = userid
                track.username = user_full_name
            
            if "description" in request.data:
                track.description = request.data.get("description", "").strip()
            if "duration_seconds" in request.data:
                track.duration_seconds = request.data.get("duration_seconds", 180)
            if "audio_url" in request.data:
                track.audio_url = request.data.get("audio_url", "").strip()
            if "mood" in request.data:
                track.mood = request.data.get("mood", MusicTrack.MOOD_CALM)
            if "thumbnail" in request.data:
                track.thumbnail = request.data.get("thumbnail", "").strip()
            track.save()

        serializer = MusicTrackSerializer(track)
        return Response(
            serializer.data,
            status=status.HTTP_201_CREATED if created else status.HTTP_200_OK
        )


class MindCareBoosterListView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request: Request) -> Response:
        category = request.query_params.get("category")
        queryset = MindCareBooster.objects.all()
        if category:
            queryset = queryset.filter(category=category)

        serializer = MindCareBoosterSerializer(queryset, many=True)
        grouped: dict[str, list[dict]] = defaultdict(list)
        for item in serializer.data:
            grouped[item["category"]].append(item)

        categories = (
            MindCareBooster.objects.order_by("category")
            .values_list("category", flat=True)
            .distinct()
        )
        grouped_dict = {key: value for key, value in grouped.items()}
        return Response(
            {
                "boosters": serializer.data,
                "categories": list(categories),
                "grouped": grouped_dict,
            }
        )

    def post(self, request: Request) -> Response:
        """Create a new mindcare booster."""
        serializer = MindCareBoosterSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return Response(serializer.data, status=status.HTTP_201_CREATED)


class MindCareBoosterGameAttemptCreateView(APIView):
    """Create a game attempt record when user plays booster games."""
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request: Request) -> Response:
        """Create a new game attempt and automatically determine if answer is correct."""
        from ..serializers import MindCareBoosterGameAttemptCreateSerializer
        
        serializer = MindCareBoosterGameAttemptCreateSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        
        # Get validated data
        game_type = serializer.validated_data['game_type']
        word = serializer.validated_data['word'].strip().lower()
        user_answer = serializer.validated_data['user_answer'].strip().lower()
        
        # Determine if answer is correct (case-insensitive comparison)
        is_correct = word == user_answer
        
        # Create the game attempt
        game_attempt = MindCareBoosterGameAttempt.objects.create(
            user=request.user,
            game_type=game_type,
            word=word,
            user_answer=user_answer,
            is_correct=is_correct,
        )
        
        # Return the full serialized response
        from ..serializers import MindCareBoosterGameAttemptSerializer
        response_serializer = MindCareBoosterGameAttemptSerializer(game_attempt)
        return Response(response_serializer.data, status=status.HTTP_201_CREATED)


class MeditationSessionListView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request: Request) -> Response:
        category = request.query_params.get("category")
        difficulty = request.query_params.get("difficulty")
        featured = request.query_params.get("featured")

        queryset = MeditationSession.objects.all()
        if category:
            queryset = queryset.filter(category__iexact=category)
        if difficulty:
            queryset = queryset.filter(difficulty=difficulty)
        if featured:
            queryset = queryset.filter(is_featured=True)

        serializer = MeditationSessionSerializer(queryset, many=True)
        grouped: dict[str, list[dict]] = defaultdict(list)
        featured_items = []
        for item in serializer.data:
            grouped[item["category"]].append(item)
            if item["is_featured"]:
                featured_items.append(item)

        categories = (
            MeditationSession.objects.order_by("category")
            .values_list("category", flat=True)
            .distinct()
        )
        grouped_dict = {key: value for key, value in grouped.items()}
        return Response(
            {
                "sessions": serializer.data,
                "categories": list(categories),
                "grouped": grouped_dict,
                "featured": featured_items,
            }
        )


class BreathingSessionListCreateView(APIView):
    """List and create breathing sessions."""
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request: Request) -> Response:
        """Get all breathing sessions for the authenticated user."""
        sessions = BreathingSession.objects.filter(user=request.user)
        serializer = BreathingSessionSerializer(sessions, many=True)
        return Response({"sessions": serializer.data})

    def post(self, request: Request) -> Response:
        """Create a new breathing session."""
        # Get user info
        user = request.user
        userid = user.id
        
        # Get user's full name
        user_full_name = user.get_full_name()
        if not user_full_name.strip():
            # Try to get from profile
            if hasattr(user, 'profile') and user.profile.full_name:
                user_full_name = user.profile.full_name
            else:
                # Fallback to username
                user_full_name = user.username

        # Create session data
        session_data = {
            "user": user.id,
            "userid": userid,
            "username": user_full_name,
            "inhale_seconds": request.data.get("inhale_seconds", 4),
            "hold_seconds": request.data.get("hold_seconds", 4),
            "exhale_seconds": request.data.get("exhale_seconds", 4),
            "inhale_count": request.data.get("inhale_count", 0),
            "hold_count": request.data.get("hold_count", 0),
            "exhale_count": request.data.get("exhale_count", 0),
            "total_duration_seconds": request.data.get("total_duration_seconds", 0),
        }

        serializer = BreathingSessionSerializer(data=session_data)
        serializer.is_valid(raise_exception=True)
        serializer.save(user=user, userid=userid, username=user_full_name)
        
        return Response(serializer.data, status=status.HTTP_201_CREATED)


class BreathingSessionDetailView(APIView):
    """Retrieve, update, or delete a breathing session."""
    permission_classes = [permissions.IsAuthenticated]

    def get_object(self, session_id: int, user):
        """Get breathing session or raise 404."""
        try:
            return BreathingSession.objects.get(id=session_id, user=user)
        except BreathingSession.DoesNotExist:
            from rest_framework.exceptions import NotFound
            raise NotFound("Breathing session not found")

    def get(self, request: Request, session_id: int) -> Response:
        """Get a specific breathing session."""
        session = self.get_object(session_id, request.user)
        serializer = BreathingSessionSerializer(session)
        return Response(serializer.data)

    def patch(self, request: Request, session_id: int) -> Response:
        """Update a breathing session (e.g., update counts)."""
        session = self.get_object(session_id, request.user)
        
        # Update counts if provided
        if "inhale_count" in request.data:
            session.inhale_count = request.data.get("inhale_count", session.inhale_count)
        if "hold_count" in request.data:
            session.hold_count = request.data.get("hold_count", session.hold_count)
        if "exhale_count" in request.data:
            session.exhale_count = request.data.get("exhale_count", session.exhale_count)
        if "total_duration_seconds" in request.data:
            session.total_duration_seconds = request.data.get("total_duration_seconds", session.total_duration_seconds)
        
        session.save()
        serializer = BreathingSessionSerializer(session)
        return Response(serializer.data)

    def delete(self, request: Request, session_id: int) -> Response:
        """Delete a breathing session."""
        session = self.get_object(session_id, request.user)
        session.delete()
        return Response(status=status.HTTP_204_NO_CONTENT)


class AffirmationListView(APIView):
    """List all active affirmations."""
    permission_classes = [permissions.AllowAny]  # Allow anonymous access

    def get(self, request: Request) -> Response:
        """Get all active affirmations."""
        affirmations = Affirmation.objects.filter(is_active=True).order_by('order', 'created_at')
        serializer = AffirmationSerializer(affirmations, many=True)
        return Response({"affirmations": serializer.data})


class DailyAffirmationView(APIView):
    """Get the daily affirmation - returns one affirmation per day (deterministic)."""
    permission_classes = [permissions.AllowAny]  # Allow anonymous access

    def get(self, request: Request) -> Response:
        """Get today's affirmation based on day of year."""
        from datetime import datetime
        
        # Get day of year (1-365/366)
        today = datetime.now()
        day_of_year = today.timetuple().tm_yday
        
        # Get all active affirmations ordered by id for consistency
        affirmations = list(Affirmation.objects.filter(is_active=True).order_by('id'))
        
        if not affirmations:
            return Response(
                {"error": "No affirmations available"},
                status=status.HTTP_404_NOT_FOUND
            )
        
        # Select affirmation based on day of year (deterministic)
        # This ensures the same affirmation is shown on the same day for all users
        affirmation_index = (day_of_year - 1) % len(affirmations)
        daily_affirmation = affirmations[affirmation_index]
        
        serializer = AffirmationSerializer(daily_affirmation)
        return Response(serializer.data)


class AffirmationDetailView(APIView):
    """Retrieve, update, or delete an affirmation (admin only)."""
    permission_classes = [permissions.IsAuthenticated]

    def get_object(self, affirmation_id: int):
        """Get affirmation or raise 404."""
        try:
            return Affirmation.objects.get(id=affirmation_id)
        except Affirmation.DoesNotExist:
            from rest_framework.exceptions import NotFound
            raise NotFound("Affirmation not found")

    def get(self, request: Request, affirmation_id: int) -> Response:
        """Get a specific affirmation."""
        affirmation = self.get_object(affirmation_id)
        serializer = AffirmationSerializer(affirmation)
        return Response(serializer.data)

    def patch(self, request: Request, affirmation_id: int) -> Response:
        """Update an affirmation (admin only)."""
        affirmation = self.get_object(affirmation_id)
        serializer = AffirmationSerializer(affirmation, data=request.data, partial=True)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return Response(serializer.data)

    def delete(self, request: Request, affirmation_id: int) -> Response:
        """Delete an affirmation (admin only)."""
        affirmation = self.get_object(affirmation_id)
        affirmation.delete()
        return Response(status=status.HTTP_204_NO_CONTENT)


class AffirmationCreateView(APIView):
    """Create a new affirmation (admin only)."""
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request: Request) -> Response:
        """Create a new affirmation."""
        serializer = AffirmationSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return Response(serializer.data, status=status.HTTP_201_CREATED)

