"""
Views for tracking user activities and interactions.

All user actions should be logged through these endpoints to ensure
comprehensive data collection for analytics and personalization.
"""
from rest_framework import generics, status, permissions
from rest_framework.decorators import api_view, permission_classes
from rest_framework.request import Request
from rest_framework.response import Response
from rest_framework.views import APIView
from django.db.models import Count, Q, Avg
from django.utils import timezone
from typing import Any
import logging

from ..models import UserActivity, ContentInteraction, SupportGroupActivity, SupportGroup
from ..serializers import (
    UserActivityCreateSerializer,
    ContentInteractionCreateSerializer,
    SupportGroupActivityCreateSerializer,
    UserActivitySerializer,
    ContentInteractionSerializer,
    SupportGroupActivitySerializer,
)

logger = logging.getLogger(__name__)


class UserActivityCreateView(generics.CreateAPIView):
    """Create a user activity log entry."""
    permission_classes = [permissions.IsAuthenticated]
    serializer_class = UserActivityCreateSerializer

    def perform_create(self, serializer: UserActivityCreateSerializer) -> None:
        """Save activity with current user."""
        serializer.save(user=self.request.user)
        logger.info(
            f"UserActivity logged: user={self.request.user.username}, "
            f"type={serializer.validated_data.get('activity_type')}, "
            f"screen={serializer.validated_data.get('screen_name')}"
        )


class UserActivityListView(generics.ListAPIView):
    """List user activities (for analytics/admin)."""
    permission_classes = [permissions.IsAuthenticated]
    serializer_class = UserActivitySerializer

    def get_queryset(self):
        """Return activities for the current user with filtering options."""
        queryset = UserActivity.objects.filter(user=self.request.user).select_related('user')
        
        # Filter by activity type
        activity_type = self.request.query_params.get('activity_type')
        if activity_type:
            queryset = queryset.filter(activity_type=activity_type)
        
        # Filter by screen name
        screen_name = self.request.query_params.get('screen_name')
        if screen_name:
            queryset = queryset.filter(screen_name=screen_name)
        
        # Filter by date range
        date_from = self.request.query_params.get('date_from')
        date_to = self.request.query_params.get('date_to')
        if date_from:
            queryset = queryset.filter(created_at__gte=date_from)
        if date_to:
            queryset = queryset.filter(created_at__lte=date_to)
        
        return queryset


class UserActivityDetailView(generics.RetrieveAPIView):
    """Get a specific user activity by ID."""
    permission_classes = [permissions.IsAuthenticated]
    serializer_class = UserActivitySerializer
    lookup_field = 'id'

    def get_queryset(self):
        """Return activities for the current user only."""
        return UserActivity.objects.filter(user=self.request.user)


class ContentInteractionCreateView(generics.CreateAPIView):
    """Create a content interaction log entry."""
    permission_classes = [permissions.IsAuthenticated]
    serializer_class = ContentInteractionCreateSerializer

    def perform_create(self, serializer: ContentInteractionCreateSerializer) -> None:
        """Save interaction with current user."""
        serializer.save(user=self.request.user)
        logger.info(
            f"ContentInteraction logged: user={self.request.user.username}, "
            f"content_type={serializer.validated_data.get('content_type')}, "
            f"content_id={serializer.validated_data.get('content_id')}, "
            f"interaction_type={serializer.validated_data.get('interaction_type')}"
        )


class ContentInteractionListView(generics.ListAPIView):
    """List content interactions for the current user."""
    permission_classes = [permissions.IsAuthenticated]
    serializer_class = ContentInteractionSerializer

    def get_queryset(self):
        """Return interactions for the current user with filtering options."""
        queryset = ContentInteraction.objects.filter(user=self.request.user).select_related('user')
        
        # Filter by content type
        content_type = self.request.query_params.get('content_type')
        if content_type:
            queryset = queryset.filter(content_type=content_type)
        
        # Filter by content ID
        content_id = self.request.query_params.get('content_id')
        if content_id:
            queryset = queryset.filter(content_id=content_id)
        
        # Filter by interaction type
        interaction_type = self.request.query_params.get('interaction_type')
        if interaction_type:
            queryset = queryset.filter(interaction_type=interaction_type)
        
        # Filter by date range
        date_from = self.request.query_params.get('date_from')
        date_to = self.request.query_params.get('date_to')
        if date_from:
            queryset = queryset.filter(created_at__gte=date_from)
        if date_to:
            queryset = queryset.filter(created_at__lte=date_to)
        
        return queryset


class ContentInteractionDetailView(generics.RetrieveAPIView):
    """Get a specific content interaction by ID."""
    permission_classes = [permissions.IsAuthenticated]
    serializer_class = ContentInteractionSerializer
    lookup_field = 'id'

    def get_queryset(self):
        """Return interactions for the current user only."""
        return ContentInteraction.objects.filter(user=self.request.user)


class SupportGroupActivityCreateView(generics.CreateAPIView):
    """Create a support group activity log entry."""
    permission_classes = [permissions.IsAuthenticated]
    serializer_class = SupportGroupActivityCreateSerializer

    def perform_create(self, serializer: SupportGroupActivityCreateSerializer) -> None:
        """Save activity with current user and group."""
        group_id = serializer.validated_data['group_id']
        try:
            group = SupportGroup.objects.get(id=group_id)
        except SupportGroup.DoesNotExist:
            from rest_framework.exceptions import ValidationError
            raise ValidationError(f"Support group with id {group_id} not found")
        
        activity_type = serializer.validated_data['activity_type']
        metadata = serializer.validated_data.get('metadata', {})
        
        # Create the activity
        activity = SupportGroupActivity.objects.create(
            user=self.request.user,
            group=group,
            activity_type=activity_type,
            metadata=metadata,
        )
        
        logger.info(
            f"SupportGroupActivity logged: user={self.request.user.username}, "
            f"group={group.name}, activity_type={activity_type}"
        )
        
        # Handle join/leave activities by updating membership
        if activity_type == SupportGroupActivity.ACTIVITY_JOIN:
            from ..models import SupportGroupMembership
            membership, created = SupportGroupMembership.objects.get_or_create(
                user=self.request.user,
                group=group,
            )
            if created:
                logger.info(f"User {self.request.user.username} joined group {group.name}")
        elif activity_type == SupportGroupActivity.ACTIVITY_LEAVE:
            from ..models import SupportGroupMembership
            SupportGroupMembership.objects.filter(
                user=self.request.user,
                group=group,
            ).delete()
            logger.info(f"User {self.request.user.username} left group {group.name}")


class SupportGroupActivityListView(generics.ListAPIView):
    """List support group activities for the current user."""
    permission_classes = [permissions.IsAuthenticated]
    serializer_class = SupportGroupActivitySerializer

    def get_queryset(self):
        """Return activities for the current user with filtering options."""
        queryset = SupportGroupActivity.objects.filter(
            user=self.request.user
        ).select_related('user', 'group')
        
        # Filter by group ID
        group_id = self.request.query_params.get('group_id')
        if group_id:
            queryset = queryset.filter(group_id=group_id)
        
        # Filter by activity type
        activity_type = self.request.query_params.get('activity_type')
        if activity_type:
            queryset = queryset.filter(activity_type=activity_type)
        
        # Filter by date range
        date_from = self.request.query_params.get('date_from')
        date_to = self.request.query_params.get('date_to')
        if date_from:
            queryset = queryset.filter(created_at__gte=date_from)
        if date_to:
            queryset = queryset.filter(created_at__lte=date_to)
        
        return queryset


class SupportGroupActivityDetailView(generics.RetrieveAPIView):
    """Get a specific support group activity by ID."""
    permission_classes = [permissions.IsAuthenticated]
    serializer_class = SupportGroupActivitySerializer
    lookup_field = 'id'

    def get_queryset(self):
        """Return activities for the current user only."""
        return SupportGroupActivity.objects.filter(user=self.request.user).select_related('user', 'group')


@api_view(['POST'])
@permission_classes([permissions.IsAuthenticated])
def log_batch_activities(request: Request) -> Response:
    """
    Log multiple activities in a single request.
    Useful for logging multiple interactions at once (e.g., screen view + feature open).
    """
    activities_data = request.data.get('activities', [])
    
    if not isinstance(activities_data, list):
        return Response(
            {'error': 'activities must be a list'},
            status=status.HTTP_400_BAD_REQUEST
        )
    
    created_activities = []
    errors = []
    
    for idx, activity_data in enumerate(activities_data):
        serializer = UserActivityCreateSerializer(data=activity_data)
        if serializer.is_valid():
            activity = serializer.save(user=request.user)
            created_activities.append(UserActivitySerializer(activity).data)
        else:
            errors.append({
                'index': idx,
                'data': activity_data,
                'errors': serializer.errors,
            })
    
    response_data = {
        'created': len(created_activities),
        'failed': len(errors),
        'activities': created_activities,
    }
    
    if errors:
        response_data['errors'] = errors
    
    status_code = status.HTTP_201_CREATED if created_activities else status.HTTP_400_BAD_REQUEST
    
    return Response(response_data, status=status_code)


class ActivityAnalyticsView(APIView):
    """Get analytics and statistics for user activities."""
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request: Request) -> Response:
        """Return aggregated activity statistics for the current user."""
        user = request.user
        now = timezone.now()
        seven_days_ago = now - timezone.timedelta(days=7)
        thirty_days_ago = now - timezone.timedelta(days=30)

        # User Activity Analytics
        total_activities = UserActivity.objects.filter(user=user).count()
        recent_activities = UserActivity.objects.filter(
            user=user,
            created_at__gte=seven_days_ago
        ).count()
        
        activities_by_type = UserActivity.objects.filter(user=user).values(
            'activity_type'
        ).annotate(
            count=Count('id')
        ).order_by('-count')
        
        most_visited_screens = UserActivity.objects.filter(
            user=user,
            activity_type=UserActivity.ACTIVITY_SCREEN_VIEW
        ).values('screen_name').annotate(
            count=Count('id')
        ).order_by('-count')[:10]

        # Content Interaction Analytics
        total_interactions = ContentInteraction.objects.filter(user=user).count()
        recent_interactions = ContentInteraction.objects.filter(
            user=user,
            created_at__gte=seven_days_ago
        ).count()
        
        interactions_by_type = ContentInteraction.objects.filter(user=user).values(
            'content_type'
        ).annotate(
            count=Count('id')
        ).order_by('-count')
        
        completed_content = ContentInteraction.objects.filter(
            user=user,
            interaction_type=ContentInteraction.INTERACTION_COMPLETE
        ).count()
        
        # Most interacted content
        most_interacted = ContentInteraction.objects.filter(user=user).values(
            'content_type', 'content_id'
        ).annotate(
            count=Count('id')
        ).order_by('-count')[:10]

        # Support Group Activity Analytics
        total_group_activities = SupportGroupActivity.objects.filter(user=user).count()
        groups_joined = SupportGroupActivity.objects.filter(
            user=user,
            activity_type=SupportGroupActivity.ACTIVITY_JOIN
        ).count()

        return Response({
            'user_activities': {
                'total': total_activities,
                'recent_7_days': recent_activities,
                'by_type': list(activities_by_type),
                'most_visited_screens': list(most_visited_screens),
            },
            'content_interactions': {
                'total': total_interactions,
                'recent_7_days': recent_interactions,
                'by_type': list(interactions_by_type),
                'completed': completed_content,
                'most_interacted': list(most_interacted),
            },
            'support_group_activities': {
                'total': total_group_activities,
                'groups_joined': groups_joined,
            },
        }, status=status.HTTP_200_OK)

