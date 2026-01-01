"""
Firebase configuration and initialization for FCM push notifications.
"""
import os
import firebase_admin
from firebase_admin import credentials, messaging
from django.conf import settings
import logging

logger = logging.getLogger(__name__)

# Initialize Firebase Admin SDK
_firebase_initialized = False

def initialize_firebase():
    """Initialize Firebase Admin SDK."""
    global _firebase_initialized
    
    if _firebase_initialized:
        return
    
    try:
        # Try to get service account key path from environment
        service_account_path = os.environ.get('FIREBASE_SERVICE_ACCOUNT_PATH')
        
        if service_account_path and os.path.exists(service_account_path):
            cred = credentials.Certificate(service_account_path)
            firebase_admin.initialize_app(cred)
            logger.info("[FIREBASE] Initialized with service account file")
        else:
            # Try default location
            default_path = os.path.join(settings.BASE_DIR, 'firebase-service-account.json')
            if os.path.exists(default_path):
                cred = credentials.Certificate(default_path)
                firebase_admin.initialize_app(cred)
                logger.info("[FIREBASE] Initialized with default service account file")
            else:
                # Try environment variables (for Docker/production)
                if os.environ.get('FIREBASE_PROJECT_ID'):
                    firebase_admin.initialize_app()
                    logger.info("[FIREBASE] Initialized with environment variables")
                else:
                    logger.warning("[FIREBASE] No service account found - push notifications disabled")
                    return
        
        _firebase_initialized = True
        logger.info("[FIREBASE] Firebase Admin SDK initialized successfully")
    except Exception as e:
        logger.error(f"[FIREBASE] Failed to initialize: {e}")
        _firebase_initialized = False

def is_firebase_available():
    """Check if Firebase is available."""
    if not _firebase_initialized:
        initialize_firebase()
    return _firebase_initialized

def send_push_notification(user_tokens, title, body, data=None, collapse_key=None):
    """
    Send push notification to multiple devices.
    
    Args:
        user_tokens: List of FCM device tokens
        title: Notification title
        body: Notification body
        data: Optional data payload (dict)
        collapse_key: Optional collapse key for deduplication (same key = same notification replaces previous)
    
    Returns:
        dict with success_count and failure_count
    """
    if not is_firebase_available():
        logger.warning("[FIREBASE] Cannot send notification - Firebase not initialized")
        return {'success_count': 0, 'failure_count': len(user_tokens), 'errors': ['Firebase not initialized']}
    
    if not user_tokens:
        return {'success_count': 0, 'failure_count': 0, 'errors': ['No device tokens provided']}
    
    try:
        # Convert data dict to string values (FCM requires string values)
        fcm_data = {}
        if data:
            for key, value in data.items():
                fcm_data[str(key)] = str(value)
        
        # Configure Android-specific options for background notifications
        android_config = messaging.AndroidConfig(
            priority='high',  # High priority ensures notification shows even when app is in background
            notification=messaging.AndroidNotification(
                channel_id='soul_support_channel',  # Match the channel ID in Flutter app
                priority='high',
                sound='default',
            ),
            collapse_key=collapse_key,  # Use collapse_key to prevent duplicate notifications
        )
        
        # Configure APNS (iOS) options
        apns_headers = {}
        if collapse_key:
            apns_headers['apns-collapse-id'] = collapse_key  # iOS collapse key for deduplication
        
        apns_config = messaging.APNSConfig(
            payload=messaging.APNSPayload(
                aps=messaging.Aps(
                    sound='default',
                    badge=None,  # Let the app handle badge count
                    content_available=True,  # Enable background notifications
                ),
            ),
            headers=apns_headers if apns_headers else None,
        )
        
        # Send messages individually using send() method
        # This works reliably across all Firebase Admin SDK versions
        logger.info(f"[FIREBASE] Sending {len(user_tokens)} notification(s) individually (collapse_key={collapse_key})")
        success_count = 0
        failure_count = 0
        errors = []
        
        for token in user_tokens:
            try:
                message = messaging.Message(
                    notification=messaging.Notification(
                        title=title,
                        body=body,
                    ),
                    data=fcm_data,
                    android=android_config,
                    apns=apns_config,
                    token=token,
                )
                
                messaging.send(message)
                success_count += 1
                logger.debug(f"[FIREBASE] Successfully sent notification to token {token[:20]}...")
            except Exception as e:
                failure_count += 1
                error_msg = f"Token {token[:20]}...: {str(e)}"
                errors.append(error_msg)
                logger.warning(f"[FIREBASE] Failed to send to token {token[:20]}...: {e}")
        
        logger.info(
            f"[FIREBASE] Sent notification to {success_count}/{len(user_tokens)} devices"
        )
        
        return {
            'success_count': success_count,
            'failure_count': failure_count,
            'errors': errors,
        }
    except Exception as e:
        logger.error(f"[FIREBASE] Error sending notification: {e}")
        return {'success_count': 0, 'failure_count': len(user_tokens), 'errors': [str(e)]}

