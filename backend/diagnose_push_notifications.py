"""
Diagnostic script to check push notification setup in backend
Run: python manage.py shell < diagnose_push_notifications.py
Or: python diagnose_push_notifications.py
"""
import os
import django

os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'core.settings')
django.setup()

from django.contrib.auth.models import User
from api.models.notification_models import DeviceToken
from api.models.chat_models import Chat, ChatMessage
from api.utils.firebase_config import is_firebase_available, initialize_firebase
from api.utils.push_notifications import send_chat_message_notification
import logging

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

def diagnose_push_notifications():
    print("=" * 80)
    print("PUSH NOTIFICATION DIAGNOSTIC TOOL")
    print("=" * 80)
    print()
    
    # 1. Check Firebase
    print("1. FIREBASE CONFIGURATION")
    print("-" * 80)
    if is_firebase_available():
        print("✅ Firebase is available")
        try:
            initialize_firebase()
            print("✅ Firebase initialized successfully")
        except Exception as e:
            print(f"❌ Firebase initialization failed: {e}")
    else:
        print("❌ Firebase is NOT available")
        print("   Check: firebase-service-account.json file exists")
    print()
    
    # 2. Check Device Tokens
    print("2. DEVICE TOKENS")
    print("-" * 80)
    all_tokens = DeviceToken.objects.filter(is_active=True)
    user_tokens = DeviceToken.objects.filter(is_active=True, app_type='user')
    counsellor_tokens = DeviceToken.objects.filter(is_active=True, app_type='counsellor')
    
    print(f"Total active device tokens: {all_tokens.count()}")
    print(f"  - User app tokens: {user_tokens.count()}")
    print(f"  - Counsellor app tokens: {counsellor_tokens.count()}")
    print()
    
    if user_tokens.exists():
        print("Active USER device tokens:")
        for token in user_tokens[:5]:  # Show first 5
            print(f"  - User: {token.user.username} (id={token.user.id})")
            print(f"    Platform: {token.platform}")
            print(f"    Token: {token.token[:50]}...")
            print(f"    Created: {token.created_at}")
            print()
    else:
        print("⚠️  No active USER device tokens found!")
        print("   Users need to register their device tokens from the app")
    print()
    
    # 3. Check Recent Chats
    print("3. RECENT CHATS")
    print("-" * 80)
    recent_chats = Chat.objects.filter(status=Chat.STATUS_ACTIVE).order_by('-created_at')[:5]
    print(f"Active chats: {recent_chats.count()}")
    for chat in recent_chats:
        print(f"  - Chat ID: {chat.id}")
        print(f"    User: {chat.user.username} (id={chat.user.id})")
        print(f"    Counsellor: {chat.counsellor.username if chat.counsellor else 'None'}")
        print(f"    Status: {chat.status}")
        print(f"    Messages: {ChatMessage.objects.filter(chat=chat).count()}")
        print()
    print()
    
    # 4. Check Recent Messages
    print("4. RECENT MESSAGES")
    print("-" * 80)
    recent_messages = ChatMessage.objects.select_related('chat', 'sender').order_by('-created_at')[:5]
    print(f"Recent messages: {recent_messages.count()}")
    for msg in recent_messages:
        is_user = msg.sender == msg.chat.user
        print(f"  - Message ID: {msg.id}")
        print(f"    Chat ID: {msg.chat.id}")
        print(f"    Sender: {msg.sender.username} ({'USER' if is_user else 'COUNSELLOR'})")
        print(f"    Text: {msg.text[:50]}...")
        print(f"    Created: {msg.created_at}")
        print()
    print()
    
    # 5. Test Push Notification (if user specified)
    print("5. TEST PUSH NOTIFICATION")
    print("-" * 80)
    print("To test push notification, provide:")
    print("  - Username to send notification to")
    print("  - Or chat ID to test with")
    print()
    
    # Find a user with device token
    user_with_token = user_tokens.first()
    if user_with_token:
        print(f"Found user with device token: {user_with_token.user.username}")
        print("You can test by:")
        print(f"  - Creating a chat for user: {user_with_token.user.username}")
        print(f"  - Having a counsellor send a message")
        print(f"  - Check logs for push notification attempts")
    else:
        print("⚠️  No users with device tokens found!")
        print("   Cannot test push notifications without device tokens")
    print()
    
    # 6. Check Logs Location
    print("6. LOGGING")
    print("-" * 80)
    print("Push notification logs should show:")
    print("  - [PUSH] Sending chat message notification")
    print("  - [PUSH] Device tokens for <user>")
    print("  - [FIREBASE] Sent notification to X/Y devices")
    print("  - PUSH: Starting push notification process")
    print("  - PUSH: Sending push notification")
    print()
    
    print("=" * 80)
    print("DIAGNOSTIC COMPLETE")
    print("=" * 80)

if __name__ == '__main__':
    diagnose_push_notifications()

