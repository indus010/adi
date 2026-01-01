"""User profile and settings views."""
import logging
from datetime import datetime, timedelta
from typing import Any

from django.utils import timezone
import pytz
from rest_framework import generics, permissions, status
from rest_framework.request import Request
from rest_framework.response import Response
from rest_framework.views import APIView

from ..models import MoodLog, UserProfile
from ..serializers import MoodUpdateSerializer, UserProfileSerializer, UserSettingsSerializer

logger = logging.getLogger(__name__)


class ProfileView(generics.RetrieveUpdateAPIView):
    serializer_class = UserProfileSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_object(self):
        profile, _created = UserProfile.objects.get_or_create(user=self.request.user)
        return profile

    def retrieve(self, request: Request, *args, **kwargs):
        """Retrieve profile with additional user fields like is_staff and is_superuser."""
        instance = self.get_object()
        serializer = self.get_serializer(instance)
        data = dict(serializer.data)
        # Add user admin fields for admin app login check
        data['is_staff'] = request.user.is_staff
        data['is_superuser'] = request.user.is_superuser
        # Return full URL for profile_photo if it exists
        if instance.profile_photo:
            data['profile_photo'] = request.build_absolute_uri(instance.profile_photo.url)
        return Response(data)

    def update(self, request: Request, *args, **kwargs):
        """Update profile and also update User model's first_name and last_name if full_name is provided."""
        partial = kwargs.pop('partial', False)
        instance = self.get_object()
        
        # Validate file upload if present
        if 'profile_photo' in request.FILES:
            uploaded_file = request.FILES['profile_photo']
            # Check file size (5MB limit)
            max_size = 5 * 1024 * 1024  # 5MB in bytes
            if uploaded_file.size > max_size:
                return Response(
                    {'profile_photo': ['File size exceeds 5MB limit. Please upload a smaller image.']},
                    status=status.HTTP_400_BAD_REQUEST
                )
            
            # Check file type (only JPG/JPEG/PNG)
            # Check both content_type and file extension for better compatibility
            allowed_types = ['image/jpeg', 'image/jpg', 'image/png']
            file_name = uploaded_file.name.lower() if hasattr(uploaded_file, 'name') else ''
            file_extension = file_name.split('.')[-1] if '.' in file_name else ''
            
            content_type_valid = uploaded_file.content_type in allowed_types if uploaded_file.content_type else False
            extension_valid = file_extension in ['jpg', 'jpeg', 'png']
            
            if not content_type_valid and not extension_valid:
                return Response(
                    {'profile_photo': ['Invalid file type. Only JPG and PNG images are allowed.']},
                    status=status.HTTP_400_BAD_REQUEST
                )
            
            # Delete old photo if exists
            if instance.profile_photo:
                try:
                    instance.profile_photo.delete(save=False)
                except Exception as e:
                    logger.warning(f"Failed to delete old profile photo: {e}")
        
        serializer = self.get_serializer(instance, data=request.data, partial=partial)
        serializer.is_valid(raise_exception=True)
        
        # If full_name is being updated, also update User's first_name and last_name
        if 'full_name' in serializer.validated_data:
            full_name = serializer.validated_data.get('full_name', '').strip()
            if full_name:
                name_parts = full_name.split(maxsplit=1)
                first_name = name_parts[0] if len(name_parts) >= 1 else ""
                last_name = name_parts[1] if len(name_parts) >= 2 else ""
                
                # Update User model's first_name and last_name
                user = request.user
                user.first_name = first_name
                user.last_name = last_name
                user.save(update_fields=['first_name', 'last_name'])
                logger.info(f"Updated User {user.username} first_name={first_name}, last_name={last_name}")
        
        self.perform_update(serializer)
        # Refresh instance to get updated photo URL
        instance.refresh_from_db()
        # Return full URL for profile_photo if it exists
        response_data = dict(serializer.data)
        if instance.profile_photo:
            response_data['profile_photo'] = request.build_absolute_uri(instance.profile_photo.url)
        return Response(response_data)


class UserSettingsView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request: Request) -> Response:
        profile, _ = UserProfile.objects.select_related('user').get_or_create(user=request.user)
        serializer = UserSettingsSerializer(profile)
        data = dict(serializer.data)
        # Ensure email is included from user object
        if 'email' not in data or not data.get('email'):
            data['email'] = request.user.email or ''
        return Response(data)

    def put(self, request: Request) -> Response:
        profile, _ = UserProfile.objects.select_related('user').get_or_create(user=request.user)
        serializer = UserSettingsSerializer(profile, data=request.data, partial=True)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        
        # Update user email if provided (email is stored in User model, not UserProfile)
        if 'email' in request.data:
            email = request.data.get('email', '').strip()
            if email:
                user = request.user
                user.email = email
                user.save(update_fields=['email'])
                logger.info(f"Updated User {user.username} email={email}")
        
        # Refresh profile to get updated data
        profile.refresh_from_db()
        serializer = UserSettingsSerializer(profile)
        data = dict(serializer.data)
        # Ensure email is included from user object
        if 'email' not in data or not data.get('email'):
            data['email'] = request.user.email or ''
        return Response(data)


class DashboardView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request: Request) -> Response:
        profile, _ = UserProfile.objects.get_or_create(user=request.user)
        profile_data = UserProfileSerializer(profile).data

        data = {
            "profile": profile_data | {"display_name": request.user.username.title()},
            "wallet": {"minutes": profile.wallet_minutes},
            "mood": {
                "value": profile.last_mood,
                "updated_at": profile.last_mood_updated,
            },
            "upcoming": {
                "title": "Upcoming",
                "description": "No sessions scheduled",
            },
            "quick_actions": [
                {"title": "Schedule Session", "icon": "calendar_today"},
                {"title": "Mental Health", "icon": "psychology"},
                {"title": "Expert Connect", "icon": "person_outline"},
                {"title": "Meditation", "icon": "self_improvement"},
            ],
        }
        return Response(data)


class MoodUpdateView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request: Request) -> Response:
        serializer = MoodUpdateSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        profile, _ = UserProfile.objects.get_or_create(user=request.user)
        incoming_tz: str | None = serializer.validated_data.get("timezone")
        tzinfo = timezone.get_current_timezone()
        tz_source = incoming_tz or profile.timezone
        resolved_tz_name = getattr(tzinfo, "zone", str(tzinfo))
        if tz_source:
            try:
                # Normalize timezone format (handle UTC+00:00, UTC, etc.)
                normalized_tz = tz_source.strip().upper()
                # Convert UTC+00:00 format to UTC
                if normalized_tz.startswith('UTC+') or normalized_tz.startswith('UTC-'):
                    # Extract offset and convert to UTC
                    if normalized_tz == 'UTC+00:00' or normalized_tz == 'UTC-00:00' or normalized_tz == 'UTC+0' or normalized_tz == 'UTC-0':
                        normalized_tz = 'UTC'
                    else:
                        # For other offsets, try to parse or default to UTC
                        normalized_tz = 'UTC'
                tzinfo = pytz.timezone(normalized_tz)
                resolved_tz_name = getattr(tzinfo, "zone", normalized_tz)
            except (pytz.UnknownTimeZoneError, AttributeError):
                # Silently use default timezone instead of warning
                tzinfo = timezone.get_current_timezone()
                resolved_tz_name = getattr(tzinfo, "zone", "UTC")
        timezone_updated = False
        if incoming_tz and resolved_tz_name != profile.timezone:
            profile.timezone = resolved_tz_name
            timezone_updated = True

        now_utc = timezone.now()
        local_now = now_utc.astimezone(tzinfo)
        local_date = local_now.date()

        if profile.mood_updates_date != local_date:
            profile.mood_updates_date = local_date
            profile.mood_updates_count = 0

        if profile.mood_updates_count >= 3:
            next_reset_naive = datetime.combine(local_date + timedelta(days=1), datetime.min.time())
            next_reset = timezone.make_aware(next_reset_naive, tzinfo)
            return Response(
                {
                    "status": "limit_reached",
                    "detail": "You can update your mood only 3 times per day.",
                    "reset_at_local": next_reset.isoformat(),
                    "timezone": tzinfo.zone if hasattr(tzinfo, "zone") else str(tzinfo),
                },
                status=status.HTTP_429_TOO_MANY_REQUESTS,
            )

        profile.last_mood = serializer.validated_data["value"]
        profile.last_mood_updated = now_utc
        profile.mood_updates_count += 1
        profile.mood_updates_date = local_date
        update_fields = [
            "last_mood",
            "last_mood_updated",
            "mood_updates_count",
            "mood_updates_date",
        ]
        if timezone_updated:
            update_fields.append("timezone")
        profile.save(update_fields=update_fields)
        MoodLog.objects.create(user=request.user, value=profile.last_mood)
        return Response(
            {
                "status": "ok",
                "mood": float(profile.last_mood),
                "updated_at": profile.last_mood_updated,
                "updates_used": profile.mood_updates_count,
                "updates_remaining": max(0, 3 - profile.mood_updates_count),
            }
        )

