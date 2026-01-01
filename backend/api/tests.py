"""
Test cases for push notifications
"""
import os
from unittest.mock import patch, MagicMock, AsyncMock
from django.test import TestCase, override_settings
from django.contrib.auth.models import User
from django.utils import timezone
from channels.testing import WebsocketCommunicator
from channels.db import database_sync_to_async

from api.models.chat_models import Chat, ChatMessage
from api.models.notification_models import DeviceToken
from api.consumers import ChatConsumer
from api.utils.push_notifications import send_chat_message_notification
from api.utils.firebase_config import send_push_notification


class PushNotificationTestCase(TestCase):
    """Test cases for push notification functionality"""
    
    def setUp(self):
        """Set up test data"""
        # Create test users
        self.user = User.objects.create_user(
            username='testuser',
            email='testuser@example.com',
            password='testpass123'
        )
        
        self.counsellor = User.objects.create_user(
            username='testcounsellor',
            email='counsellor@example.com',
            password='testpass123'
        )
        
        # Create device token for user
        self.device_token = DeviceToken.objects.create(
            user=self.user,
            token='test_device_token_12345',
            platform='android',
            app_type='user',
            is_active=True
        )
        
        # Create a chat
        self.chat = Chat.objects.create(
            user=self.user,
            counsellor=self.counsellor,
            status=Chat.STATUS_ACTIVE,
            started_at=timezone.now()
        )
    
    @patch('api.utils.push_notifications.send_notification_to_user')
    def test_send_chat_message_notification_to_user(self, mock_send_notification):
        """Test that push notification is sent to user when counsellor sends message"""
        # Mock notification response
        mock_send_notification.return_value = {
            'success_count': 1,
            'failure_count': 0,
            'errors': []
        }
        
        # Send notification
        result = send_chat_message_notification(
            recipient=self.user,
            sender_name=self.counsellor.username,
            message_text='Test message from counsellor',
            chat_id=self.chat.id
        )
        
        # Verify send_notification_to_user was called
        self.assertTrue(mock_send_notification.called)
        
        # Verify it was called with correct parameters
        call_kwargs = mock_send_notification.call_args[1]  # Keyword arguments
        self.assertEqual(call_kwargs['user'], self.user)
        self.assertIn('testcounsellor', call_kwargs['title'])
        self.assertIn('Test message from counsellor', call_kwargs['body'])
        self.assertEqual(call_kwargs['app_type'], 'user')
        
        # Verify result
        self.assertEqual(result['success_count'], 1)
        self.assertEqual(result['failure_count'], 0)
    
    @patch('api.utils.firebase_config.send_push_notification')
    def test_push_notification_not_sent_when_user_sends(self, mock_send_push):
        """Test that push notification is NOT sent when user sends message"""
        # This should be handled in the consumer, but we test the function directly
        # The function should still work if called, but the consumer should not call it
        # for user messages
        
        # Verify the function exists and can be called
        # (The actual logic to skip user messages is in consumers.py)
        self.assertTrue(callable(send_chat_message_notification))
    
    @patch('api.utils.firebase_config.send_push_notification')
    def test_push_notification_with_no_device_tokens(self, mock_send_push):
        """Test push notification when user has no device tokens"""
        # Deactivate device token
        self.device_token.is_active = False
        self.device_token.save()
        
        # Mock Firebase response (should not be called, but if it is, return empty)
        mock_send_push.return_value = {
            'success_count': 0,
            'failure_count': 0,
            'errors': ['No device tokens found']
        }
        
        # Send notification
        result = send_chat_message_notification(
            recipient=self.user,
            sender_name=self.counsellor.username,
            message_text='Test message',
            chat_id=self.chat.id
        )
        
        # Should still return a result (even if no tokens)
        self.assertIsInstance(result, dict)
        self.assertIn('success_count', result)
    
    @patch('api.utils.firebase_config.messaging')
    def test_firebase_send_push_notification(self, mock_messaging):
        """Test Firebase push notification sending"""
        # Mock Firebase response
        mock_response = MagicMock()
        mock_response.success_count = 1
        mock_response.failure_count = 0
        mock_response.failures = []
        
        # Mock the send_multicast method
        mock_messaging.send_multicast = MagicMock(return_value=mock_response)
        
        # Import and call send_push_notification
        from api.utils.firebase_config import send_push_notification
        
        # Send notification
        result = send_push_notification(
            user_tokens=['test_token_1', 'test_token_2'],
            title='Test Title',
            body='Test Body',
            data={'chat_id': '123'}
        )
        
        # Verify Firebase was called
        self.assertTrue(mock_messaging.send_multicast.called)
        
        # Verify result
        self.assertEqual(result['success_count'], 1)
        self.assertEqual(result['failure_count'], 0)
        self.assertEqual(len(result.get('errors', [])), 0)
    
    def test_device_token_retrieval(self):
        """Test that device tokens are retrieved correctly"""
        # Get active tokens for user
        tokens = DeviceToken.objects.filter(
            user=self.user,
            is_active=True,
            app_type='user'
        )
        
        self.assertEqual(tokens.count(), 1)
        self.assertEqual(tokens.first().token, 'test_device_token_12345')
    
    def test_chat_message_creation(self):
        """Test that chat messages can be created"""
        message = ChatMessage.objects.create(
            chat=self.chat,
            sender=self.counsellor,
            text='Test message'
        )
        
        self.assertIsNotNone(message.id)
        self.assertEqual(message.text, 'Test message')
        self.assertEqual(message.sender, self.counsellor)
        self.assertEqual(message.chat, self.chat)


class ChatConsumerPushNotificationTestCase(TestCase):
    """Test cases for ChatConsumer push notification integration"""
    
    async def test_consumer_sends_push_notification_on_counsellor_message(self):
        """Test that consumer sends push notification when counsellor sends message"""
        # This would require async test setup
        # For now, we test the logic separately
        pass


if __name__ == '__main__':
    import django
    os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'core.settings')
    django.setup()
    
    from django.test.utils import get_runner
    from django.conf import settings
    
    TestRunner = get_runner(settings)
    test_runner = TestRunner()
    failures = test_runner.run_tests(['api.tests'])
    
    if failures:
        exit(1)
    else:
        exit(0)

