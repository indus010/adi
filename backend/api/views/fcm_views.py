"""
Firebase Cloud Messaging (FCM) Token Management Views

Handles registration and management of FCM tokens for push notifications.
"""

from rest_framework import status
from rest_framework.decorators import api_view, permission_classes
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from django.utils import timezone
import logging

logger = logging.getLogger(__name__)


@api_view(['POST'])
@permission_classes([IsAuthenticated])
def register_fcm_token(request):
    """
    Register or update FCM token for the authenticated user
    
    POST /api/fcm/register/
    Body: {
        "token": "fcm_token_string"
    }
    
    Returns:
        200: Token registered successfully
        400: Invalid request
    """
    try:
        fcm_token = request.data.get('token')
        
        if not fcm_token:
            return Response(
                {"error": "FCM token is required"},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Update user profile with FCM token
        profile = request.user.profile
        profile.fcm_token = fcm_token
        profile.fcm_token_updated = timezone.now()
        profile.save()
        
        logger.info(f"FCM token registered for user {request.user.id}")
        
        return Response({
            "status": "ok",
            "message": "FCM token registered successfully"
        })
        
    except Exception as e:
        logger.error(f"Failed to register FCM token: {str(e)}")
        return Response(
            {"error": "Failed to register FCM token"},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )


@api_view(['POST'])
@permission_classes([IsAuthenticated])
def unregister_fcm_token(request):
    """
    Unregister FCM token for the authenticated user
    
    POST /api/fcm/unregister/
    
    Returns:
        200: Token unregistered successfully
    """
    try:
        profile = request.user.profile
        profile.fcm_token = None
        profile.fcm_token_updated = None
        profile.save()
        
        logger.info(f"FCM token unregistered for user {request.user.id}")
        
        return Response({
            "status": "ok",
            "message": "FCM token unregistered successfully"
        })
        
    except Exception as e:
        logger.error(f"Failed to unregister FCM token: {str(e)}")
        return Response(
            {"error": "Failed to unregister FCM token"},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def get_fcm_token_status(request):
    """
    Get FCM token registration status
    
    GET /api/fcm/status/
    
    Returns:
        200: Token status
    """
    try:
        profile = request.user.profile
        
        return Response({
            "registered": bool(profile.fcm_token),
            "token_updated": profile.fcm_token_updated,
            "notifications_enabled": profile.notifications_enabled
        })
        
    except Exception as e:
        logger.error(f"Failed to get FCM token status: {str(e)}")
        return Response(
            {"error": "Failed to get FCM token status"},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )


@api_view(['POST'])
@permission_classes([IsAuthenticated])
def send_test_notification(request):
    """
    Send a test push notification to the authenticated user
    
    POST /api/fcm/test/
    
    Returns:
        200: Notification sent successfully
        400: No FCM token registered
    """
    try:
        from api.utils.firebase_service import send_push_notification
        
        profile = request.user.profile
        
        if not profile.fcm_token:
            return Response(
                {"error": "No FCM token registered. Please register a token first."},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Send test notification
        success = send_push_notification(
            user_id=request.user.id,
            title="Test Notification",
            body="This is a test notification from SoulSupport!",
            data={"type": "test", "timestamp": str(timezone.now())}
        )
        
        if success:
            return Response({
                "status": "ok",
                "message": "Test notification sent successfully"
            })
        else:
            return Response(
                {"error": "Failed to send notification. Check Firebase configuration."},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR
            )
        
    except Exception as e:
        logger.error(f"Failed to send test notification: {str(e)}")
        return Response(
            {"error": f"Failed to send test notification: {str(e)}"},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )
