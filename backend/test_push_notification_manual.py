"""
Manual test script to send a push notification
Usage: python test_push_notification_manual.py
"""
import os
import django

os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'core.settings')
django.setup()

from django.contrib.auth.models import User
from api.models.notification_models import DeviceToken
from api.utils.push_notifications import send_chat_message_notification
from api.utils.firebase_config import is_firebase_available, initialize_firebase
import logging

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

def test_push_notification():
    print("=" * 80)
    print("MANUAL PUSH NOTIFICATION TEST")
    print("=" * 80)
    print()
    
    # Initialize Firebase
    if not is_firebase_available():
        print("❌ Firebase is not available!")
        return
    
    try:
        initialize_firebase()
        print("✅ Firebase initialized")
    except Exception as e:
        print(f"❌ Firebase initialization failed: {e}")
        return
    
    # Find user with device token
    user_token = DeviceToken.objects.filter(is_active=True, app_type='user').first()
    if not user_token:
        print("❌ No active device tokens found!")
        print("   Please register a device token from the app first")
        return
    
    user = user_token.user
    print(f"✅ Found user with device token: {user.username} (id={user.id})")
    print(f"   Token: {user_token.token[:50]}...")
    print()
    
    # Test sending push notification
    print("Sending test push notification...")
    print("-" * 80)
    
    try:
        result = send_chat_message_notification(
            recipient=user,
            sender_name='Test Counsellor',
            message_text='This is a test push notification from the diagnostic tool',
            chat_id=999  # Dummy chat ID for testing
        )
        
        print()
        print("Result:")
        print(f"  Success count: {result.get('success_count', 0)}")
        print(f"  Failure count: {result.get('failure_count', 0)}")
        
        if result.get('errors'):
            print(f"  Errors: {result.get('errors')}")
        
        if result.get('success_count', 0) > 0:
            print()
            print("✅ Push notification sent successfully!")
            print("   Check your device for the notification")
        else:
            print()
            print("❌ Push notification failed to send")
            print("   Check the errors above and backend logs")
            
    except Exception as e:
        print(f"❌ Error sending push notification: {e}")
        import traceback
        traceback.print_exc()
    
    print()
    print("=" * 80)

if __name__ == '__main__':
    test_push_notification()

