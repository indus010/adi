"""
Reminder/Notification models for Soul Support with FCM support.
"""
from django.contrib.auth.models import User
from django.db import models
from django.utils import timezone

class DeviceToken(models.Model):
    """Store FCM device tokens for push notifications."""
    user = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name='device_tokens',
        help_text="User who owns this device"
    )
    token = models.CharField(
        max_length=255,
        unique=True,
        help_text="FCM device token"
    )
    platform = models.CharField(
        max_length=10,
        choices=[('android', 'Android'), ('ios', 'iOS'), ('web', 'Web')],
        default='android',
        help_text="Device platform"
    )
    app_type = models.CharField(
        max_length=20,
        choices=[('user', 'User App'), ('counsellor', 'Counsellor App')],
        default='user',
        help_text="Which app this token belongs to"
    )
    is_active = models.BooleanField(
        default=True,
        help_text="Whether token is active"
    )
    created_at = models.DateTimeField(
        auto_now_add=True,
        help_text="When token was registered"
    )
    updated_at = models.DateTimeField(
        auto_now=True,
        help_text="When token was last updated"
    )
    
    class Meta:
        unique_together = ('user', 'token')
        indexes = [
            models.Index(fields=['user', 'is_active']),
            models.Index(fields=['token']),
        ]
        verbose_name = "Device Token"
        verbose_name_plural = "Device Tokens"
    
    def __str__(self):
        return f"{self.user.username} - {self.platform} - {self.token[:20]}..."

class Reminder(models.Model):
    """Reminder messages scheduled for users."""
    
    REMINDER_TYPE_MORNING = "morning"
    REMINDER_TYPE_MEAL = "meal"
    REMINDER_TYPE_EXERCISE = "exercise"
    REMINDER_TYPE_QUOTE = "healthy_quote"
    REMINDER_TYPE_MOTIVATIONAL = "motivational"
    
    REMINDER_TYPE_CHOICES = [
        (REMINDER_TYPE_MORNING, "Morning Reminder"),
        (REMINDER_TYPE_MEAL, "Meal Reminder"),
        (REMINDER_TYPE_EXERCISE, "Exercise Reminder"),
        (REMINDER_TYPE_QUOTE, "Healthy Quote"),
        (REMINDER_TYPE_MOTIVATIONAL, "Motivational Reminder"),
    ]
    
    user = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name='reminders',
        help_text="User who should receive this reminder"
    )
    reminder_type = models.CharField(
        max_length=32,
        choices=REMINDER_TYPE_CHOICES,
        help_text="Type of reminder"
    )
    title = models.CharField(
        max_length=200,
        help_text="Reminder title"
    )
    message = models.TextField(
        help_text="Reminder message content"
    )
    scheduled_for = models.DateTimeField(
        help_text="When this reminder should be delivered"
    )
    is_sent = models.BooleanField(
        default=False,
        help_text="Whether reminder has been sent/delivered"
    )
    sent_at = models.DateTimeField(
        null=True,
        blank=True,
        help_text="When reminder was actually sent"
    )
    push_sent = models.BooleanField(
        default=False,
        help_text="Whether push notification was sent"
    )
    created_at = models.DateTimeField(
        auto_now_add=True,
        help_text="When reminder was created"
    )
    
    class Meta:
        ordering = ['-scheduled_for']
        indexes = [
            models.Index(fields=['user', 'is_sent', 'scheduled_for']),
            models.Index(fields=['scheduled_for', 'is_sent']),
        ]
        verbose_name = "Reminder"
        verbose_name_plural = "Reminders"
    
    def __str__(self):
        return f"{self.user.username} - {self.reminder_type} - {self.scheduled_for}"
    
    def mark_as_sent(self):
        """Mark reminder as sent."""
        self.is_sent = True
        self.sent_at = timezone.now()
        self.save(update_fields=['is_sent', 'sent_at'])

