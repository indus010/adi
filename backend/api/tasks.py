"""
Celery tasks for reminder system with FCM push notifications.
"""
from celery import shared_task
from django.utils import timezone
from datetime import timedelta
from api.models import Reminder, DeviceToken
from django.contrib.auth.models import User
from api.utils.firebase_config import send_push_notification, is_firebase_available
import random
import logging

logger = logging.getLogger(__name__)

@shared_task
def create_daily_reminders():
    """Create daily reminders for all active users."""
    active_users = User.objects.filter(is_active=True)
    
    tomorrow = timezone.now().date() + timedelta(days=1)
    
    reminders_created = 0
    
    for user in active_users:
        # Morning reminder (8:00 AM)
        reminder, created = Reminder.objects.get_or_create(
            user=user,
            reminder_type=Reminder.REMINDER_TYPE_MORNING,
            scheduled_for=timezone.make_aware(
                timezone.datetime.combine(tomorrow, timezone.datetime.min.time().replace(hour=8))
            ),
            defaults={
                'title': 'Good Morning! 🌅',
                'message': 'Start your day with positivity. Take a moment to breathe and set your intentions.',
            }
        )
        if created:
            reminders_created += 1
            # Schedule push notification
            send_reminder_push_notification.apply_async(
                args=[reminder.id],
                eta=reminder.scheduled_for
            )
        
        # Meal reminders (12:00 PM, 6:00 PM)
        for hour in [12, 18]:
            reminder, created = Reminder.objects.get_or_create(
                user=user,
                reminder_type=Reminder.REMINDER_TYPE_MEAL,
                scheduled_for=timezone.make_aware(
                    timezone.datetime.combine(tomorrow, timezone.datetime.min.time().replace(hour=hour))
                ),
                defaults={
                    'title': 'Meal Time 🍽️',
                    'message': f"Don't forget to have your {'lunch' if hour == 12 else 'dinner'}. Stay hydrated!",
                }
            )
            if created:
                reminders_created += 1
                send_reminder_push_notification.apply_async(
                    args=[reminder.id],
                    eta=reminder.scheduled_for
                )
        
        # Exercise reminder (5:00 PM)
        reminder, created = Reminder.objects.get_or_create(
            user=user,
            reminder_type=Reminder.REMINDER_TYPE_EXERCISE,
            scheduled_for=timezone.make_aware(
                timezone.datetime.combine(tomorrow, timezone.datetime.min.time().replace(hour=17))
            ),
            defaults={
                'title': 'Time to Move! 🏃',
                'message': 'A little exercise can boost your mood. Even a 10-minute walk helps!',
            }
        )
        if created:
            reminders_created += 1
            send_reminder_push_notification.apply_async(
                args=[reminder.id],
                eta=reminder.scheduled_for
            )
        
        # Motivational quote (random time between 2-4 PM)
        quote_hour = random.randint(14, 15)
        quote_minute = random.randint(0, 59)
        reminder, created = Reminder.objects.get_or_create(
            user=user,
            reminder_type=Reminder.REMINDER_TYPE_QUOTE,
            scheduled_for=timezone.make_aware(
                timezone.datetime.combine(tomorrow, timezone.datetime.min.time().replace(hour=quote_hour, minute=quote_minute))
            ),
            defaults={
                'title': 'Daily Inspiration 💫',
                'message': get_random_quote(),
            }
        )
        if created:
            reminders_created += 1
            send_reminder_push_notification.apply_async(
                args=[reminder.id],
                eta=reminder.scheduled_for
            )
    
    return f"Created {reminders_created} reminders for {active_users.count()} users"

@shared_task
def send_reminder_push_notification(reminder_id):
    """Send push notification for a reminder."""
    try:
        reminder = Reminder.objects.get(id=reminder_id, is_sent=False)
        
        # Get user's device tokens
        device_tokens = DeviceToken.objects.filter(
            user=reminder.user,
            is_active=True,
            app_type='user'  # Only send to user app
        ).values_list('token', flat=True)
        
        if not device_tokens:
            logger.warning(f"[FCM] No device tokens found for user {reminder.user.username}")
            reminder.mark_as_sent()  # Mark as sent even if no tokens
            return "No device tokens found"
        
        # Send push notification
        result = send_push_notification(
            user_tokens=list(device_tokens),
            title=reminder.title,
            body=reminder.message,
            data={
                'reminder_id': str(reminder.id),
                'reminder_type': reminder.reminder_type,
                'type': 'reminder',
            }
        )
        
        # Mark reminder as sent
        reminder.push_sent = True
        reminder.mark_as_sent()
        
        logger.info(
            f"[FCM] Sent reminder {reminder_id} to {result['success_count']} devices"
        )
        
        return result
    except Reminder.DoesNotExist:
        logger.error(f"[FCM] Reminder {reminder_id} not found")
        return "Reminder not found"
    except Exception as e:
        logger.error(f"[FCM] Error sending reminder {reminder_id}: {e}")
        return f"Error: {str(e)}"

def get_random_quote():
    """Get a random motivational quote."""
    quotes = [
        "You are stronger than you think. Keep going! 💪",
        "Every small step forward is progress. Celebrate it! 🌟",
        "Your mental health matters. Take care of yourself today. ❤️",
        "It's okay to not be okay. Reach out if you need support. 🤗",
        "You've survived 100% of your bad days. You've got this! ✨",
        "Self-care isn't selfish. It's necessary. 🌸",
        "Progress, not perfection. Every day is a fresh start. 🌅",
    ]
    return random.choice(quotes)

