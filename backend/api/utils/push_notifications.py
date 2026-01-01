"""
Generic push notification utility for all app events.
Can be used from anywhere in the codebase to send push notifications.
"""
from typing import Optional, List, Dict, Any
from django.contrib.auth.models import User
from api.models import DeviceToken
from api.utils.firebase_config import send_push_notification, is_firebase_available
import logging

logger = logging.getLogger(__name__)


def send_notification_to_user(
    user: User,
    title: str,
    body: str,
    notification_type: str = 'general',
    data: Optional[Dict[str, Any]] = None,
    app_type: str = 'user',
    collapse_key: Optional[str] = None
) -> Dict[str, Any]:
    """
    Send push notification to a specific user.
    
    Args:
        user: User to send notification to
        title: Notification title
        body: Notification body/message
        notification_type: Type of notification (chat, call, session, reminder, etc.)
        data: Additional data payload
        app_type: Which app to send to ('user' or 'counsellor')
        collapse_key: Optional collapse key for deduplication
    
    Returns:
        dict with success_count, failure_count, and errors
    """
    if not is_firebase_available():
        logger.warning(f"[PUSH] Cannot send notification to {user.username} - Firebase not initialized")
        return {'success_count': 0, 'failure_count': 0, 'errors': ['Firebase not initialized']}
    
    # Get user's device tokens
    device_tokens = DeviceToken.objects.filter(
        user=user,
        is_active=True,
        app_type=app_type
    ).values_list('token', flat=True)
    
    token_list = list(device_tokens)
    logger.info(
        f"[PUSH] Device tokens for {user.username} (app_type={app_type}): "
        f"found {len(token_list)} active token(s)"
    )
    
    if not token_list:
        logger.warning(
            f"[PUSH] No device tokens found for user {user.username} (app_type={app_type}). "
            f"User may need to register device token or app may not be installed."
        )
        return {'success_count': 0, 'failure_count': 0, 'errors': ['No device tokens found']}
    
    # Prepare data payload
    notification_data = {
        'type': notification_type,
        'user_id': str(user.id),
        **(data or {})
    }
    
    # Send notification
    result = send_push_notification(
        user_tokens=list(device_tokens),
        title=title,
        body=body,
        data=notification_data,
        collapse_key=collapse_key
    )
    
    logger.info(
        f"[PUSH] Sent {notification_type} notification to {user.username}: "
        f"{result['success_count']}/{len(device_tokens)} devices"
    )
    
    return result


def send_chat_message_notification(
    recipient: User,
    sender_name: str,
    message_text: str,
    chat_id: int,
    message_id: Optional[int] = None
) -> Dict[str, Any]:
    """Send push notification for a new chat message.
    
    Note: This function is now only called to notify USERS (not counsellors).
    Counsellors receive messages via WebSocket but don't get push notifications
    since they may be on web platform which doesn't support FCM.
    
    Args:
        recipient: User to notify
        sender_name: Name of the message sender
        message_text: Text content of the message
        chat_id: ID of the chat
        message_id: Optional message ID for deduplication
    """
    # Truncate message if too long
    display_text = message_text[:100] + '...' if len(message_text) > 100 else message_text
    
    # Always use 'user' app_type since we only notify users now
    app_type = 'user'
    
    # Create collapse key for deduplication: same chat + same message = same notification
    # This ensures only one notification per message per device, even if sent multiple times
    collapse_key = f"chat_{chat_id}_{message_id}" if message_id else f"chat_{chat_id}"
    
    logger.info(
        f"[PUSH] Sending chat message notification: chat_id={chat_id}, message_id={message_id}, "
        f"recipient={recipient.username} (id={recipient.id}, app_type={app_type}), "
        f"sender={sender_name}, message_preview={display_text[:50]}, collapse_key={collapse_key}"
    )
    
    return send_notification_to_user(
        user=recipient,
        title=f"New message from {sender_name}",
        body=display_text,
        notification_type='chat_message',
        data={
            'chat_id': str(chat_id),
            'sender_name': sender_name,
            'message_id': str(message_id) if message_id else '',
        },
        app_type=app_type,
        collapse_key=collapse_key
    )


def send_call_notification(
    recipient: User,
    caller_name: str,
    call_id: int,
    call_type: str = 'video'
) -> Dict[str, Any]:
    """Send push notification for an incoming call."""
    call_type_text = 'Video' if call_type == 'video' else 'Audio'
    
    return send_notification_to_user(
        user=recipient,
        title=f"Incoming {call_type_text} Call",
        body=f"{caller_name} is calling you",
        notification_type='call',
        data={
            'call_id': str(call_id),
            'call_type': call_type,
            'caller_name': caller_name,
        },
        app_type='user' if not hasattr(recipient, 'counsellorprofile') else 'counsellor'
    )


def send_chat_assigned_notification(
    counsellor: User,
    user_name: str,
    chat_id: int,
    initial_message: str = ""
) -> Dict[str, Any]:
    """Send push notification when a chat is assigned to a counsellor."""
    message = f"New chat from {user_name}"
    if initial_message:
        preview = initial_message[:50] + '...' if len(initial_message) > 50 else initial_message
        message += f": {preview}"
    
    return send_notification_to_user(
        user=counsellor,
        title="New Chat Assigned",
        body=message,
        notification_type='chat_assigned',
        data={
            'chat_id': str(chat_id),
            'user_name': user_name,
        },
        app_type='counsellor'
    )


def send_call_assigned_notification(
    counsellor: User,
    user_name: str,
    call_id: int,
    call_type: str = 'video'
) -> Dict[str, Any]:
    """Send push notification when a call is assigned to a counsellor."""
    call_type_text = 'Video' if call_type == 'video' else 'Audio'
    
    return send_notification_to_user(
        user=counsellor,
        title=f"New {call_type_text} Call Request",
        body=f"{user_name} wants to connect",
        notification_type='call_assigned',
        data={
            'call_id': str(call_id),
            'call_type': call_type,
            'user_name': user_name,
        },
        app_type='counsellor'
    )


def send_session_reminder_notification(
    user: User,
    session_title: str,
    session_time: str,
    session_id: Optional[int] = None
) -> Dict[str, Any]:
    """Send push notification for session reminder."""
    return send_notification_to_user(
        user=user,
        title="Upcoming Session",
        body=f"{session_title} at {session_time}",
        notification_type='session_reminder',
        data={
            'session_id': str(session_id) if session_id else '',
            'session_time': session_time,
        },
        app_type='user' if not hasattr(user, 'counsellorprofile') else 'counsellor'
    )


def send_session_confirmed_notification(
    user: User,
    counsellor_name: str,
    session_time: str,
    session_id: Optional[int] = None
) -> Dict[str, Any]:
    """Send push notification when session is confirmed."""
    return send_notification_to_user(
        user=user,
        title="Session Confirmed",
        body=f"Your session with {counsellor_name} is confirmed for {session_time}",
        notification_type='session_confirmed',
        data={
            'session_id': str(session_id) if session_id else '',
            'counsellor_name': counsellor_name,
        },
        app_type='user'
    )


def send_wallet_low_notification(
    user: User,
    current_balance: float
) -> Dict[str, Any]:
    """Send push notification when wallet balance is low."""
    return send_notification_to_user(
        user=user,
        title="Low Wallet Balance",
        body=f"Your wallet balance is ₹{current_balance:.2f}. Please recharge to continue using services.",
        notification_type='wallet_low',
        data={
            'balance': str(current_balance),
        },
        app_type='user'
    )


def send_general_notification(
    user: User,
    title: str,
    body: str,
    notification_type: str = 'general',
    data: Optional[Dict[str, Any]] = None
) -> Dict[str, Any]:
    """Send a general push notification."""
    return send_notification_to_user(
        user=user,
        title=title,
        body=body,
        notification_type=notification_type,
        data=data or {}
    )


def send_bulk_notification(
    users: List[User],
    title: str,
    body: str,
    notification_type: str = 'general',
    data: Optional[Dict[str, Any]] = None,
    app_type: str = 'user'
) -> Dict[str, Any]:
    """
    Send push notification to multiple users.
    
    Returns:
        dict with total_success, total_failure, and per_user_results
    """
    total_success = 0
    total_failure = 0
    per_user_results = {}
    
    for user in users:
        result = send_notification_to_user(
            user=user,
            title=title,
            body=body,
            notification_type=notification_type,
            data=data,
            app_type=app_type
        )
        total_success += result['success_count']
        total_failure += result['failure_count']
        per_user_results[user.id] = result
    
    logger.info(
        f"[PUSH] Bulk notification sent to {len(users)} users: "
        f"{total_success} successful, {total_failure} failed"
    )
    
    return {
        'total_success': total_success,
        'total_failure': total_failure,
        'per_user_results': per_user_results
    }

