"""
Reminder API views with FCM support.
"""
from rest_framework import generics, permissions, status
from rest_framework.decorators import api_view, permission_classes
from rest_framework.response import Response
from rest_framework.request import Request
from django.utils import timezone
from api.models import Reminder, DeviceToken
from api.serializers import ReminderSerializer, DeviceTokenSerializer

class PendingRemindersListView(generics.ListAPIView):
    """Get pending reminders for the authenticated user."""
    serializer_class = ReminderSerializer
    permission_classes = [permissions.IsAuthenticated]
    
    def get_queryset(self):
        """Return pending reminders for current user."""
        now = timezone.now()
        return Reminder.objects.filter(
            user=self.request.user,
            is_sent=False,
            scheduled_for__lte=now
        ).order_by('scheduled_for')

@api_view(['POST'])
@permission_classes([permissions.IsAuthenticated])
def register_device_token(request: Request) -> Response:
    """Register or update FCM device token."""
    token = request.data.get('token')
    platform = request.data.get('platform', 'android')
    app_type = request.data.get('app_type', 'user')
    
    if not token:
        return Response(
            {'error': 'Device token is required'},
            status=status.HTTP_400_BAD_REQUEST
        )
    
    device_token, created = DeviceToken.objects.update_or_create(
        token=token,
        defaults={
            'user': request.user,
            'platform': platform,
            'app_type': app_type,
            'is_active': True,
        }
    )
    
    return Response(
        {
            'message': 'Device token registered successfully',
            'created': created,
            'id': device_token.id,
        },
        status=status.HTTP_201_CREATED if created else status.HTTP_200_OK
    )

@api_view(['POST'])
@permission_classes([permissions.IsAuthenticated])
def mark_reminder_sent(request: Request, reminder_id: int) -> Response:
    """Mark a reminder as sent."""
    try:
        reminder = Reminder.objects.get(
            id=reminder_id,
            user=request.user,
            is_sent=False
        )
        reminder.mark_as_sent()
        return Response(
            {'message': 'Reminder marked as sent'},
            status=status.HTTP_200_OK
        )
    except Reminder.DoesNotExist:
        return Response(
            {'error': 'Reminder not found'},
            status=status.HTTP_404_NOT_FOUND
        )

