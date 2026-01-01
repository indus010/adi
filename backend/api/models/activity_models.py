"""
Django models for tracking user activities and interactions.

All user actions in the app should be logged to these models for analytics,
personalization, and understanding user behavior.
"""
# type: ignore
# pyright: reportAttributeAccessIssue=false
# pylint: disable=no-member,broad-except
from django.contrib.auth.models import User
from django.db import models
from django.utils import timezone
import logging

logger = logging.getLogger(__name__)


class UserActivityQuerySet(models.QuerySet):
    """Custom queryset for UserActivity with useful filters."""
    
    def for_user(self, user):
        """Filter activities for a specific user."""
        return self.filter(user=user)
    
    def by_type(self, activity_type):
        """Filter by activity type."""
        return self.filter(activity_type=activity_type)
    
    def by_screen(self, screen_name):
        """Filter by screen name."""
        return self.filter(screen_name=screen_name)
    
    def recent(self, days=7):
        """Get recent activities within specified days."""
        from django.utils import timezone
        from datetime import timedelta
        cutoff = timezone.now() - timedelta(days=days)
        return self.filter(created_at__gte=cutoff)


class UserActivityManager(models.Manager):
    """Custom manager for UserActivity."""
    
    def get_queryset(self):
        """Return custom queryset."""
        return UserActivityQuerySet(self.model, using=self._db)
    
    def for_user(self, user):
        """Get activities for a user."""
        return self.get_queryset().for_user(user)
    
    def by_type(self, activity_type):
        """Get activities by type."""
        return self.get_queryset().by_type(activity_type)
    
    def recent(self, days=7):
        """Get recent activities."""
        return self.get_queryset().recent(days)


class UserActivity(models.Model):
    """Track general user activities like screen views, feature usage, etc."""
    ACTIVITY_SCREEN_VIEW = "screen_view"
    ACTIVITY_FEATURE_OPEN = "feature_open"
    ACTIVITY_BUTTON_CLICK = "button_click"
    ACTIVITY_SEARCH = "search"
    ACTIVITY_FILTER = "filter"
    
    ACTIVITY_TYPE_CHOICES = [
        (ACTIVITY_SCREEN_VIEW, "Screen View"),
        (ACTIVITY_FEATURE_OPEN, "Feature Open"),
        (ACTIVITY_BUTTON_CLICK, "Button Click"),
        (ACTIVITY_SEARCH, "Search"),
        (ACTIVITY_FILTER, "Filter"),
    ]
    
    user = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name="activities",
        help_text="User who performed the activity"
    )
    activity_type = models.CharField(
        max_length=50,
        choices=ACTIVITY_TYPE_CHOICES,
        help_text="Type of activity"
    )
    screen_name = models.CharField(
        max_length=100,
        blank=True,
        help_text="Screen or page name"
    )
    feature_name = models.CharField(
        max_length=100,
        blank=True,
        help_text="Feature or button name"
    )
    metadata = models.JSONField(
        default=dict,
        blank=True,
        help_text="Additional metadata about the activity"
    )
    duration_seconds = models.PositiveIntegerField(
        null=True,
        blank=True,
        help_text="Time spent (if applicable)"
    )
    created_at = models.DateTimeField(
        auto_now_add=True,
        help_text="When activity occurred"
    )
    
    objects = UserActivityManager()
    
    class Meta:
        ordering = ("-created_at",)
        indexes = [
            models.Index(fields=["user", "-created_at"]),
            models.Index(fields=["user", "activity_type", "-created_at"]),
            models.Index(fields=["screen_name", "-created_at"]),
        ]
        verbose_name = "User Activity"
        verbose_name_plural = "User Activities"
    
    def __str__(self) -> str:
        username = getattr(self.user, 'username', 'Unknown') if self.user else 'Unknown'
        return f"{username} • {self.get_activity_type_display()} • {self.screen_name}"


class ContentInteractionQuerySet(models.QuerySet):
    """Custom queryset for ContentInteraction with useful filters."""
    
    def for_user(self, user):
        """Filter interactions for a specific user."""
        return self.filter(user=user)
    
    def by_content_type(self, content_type):
        """Filter by content type."""
        return self.filter(content_type=content_type)
    
    def by_content_id(self, content_id):
        """Filter by content ID."""
        return self.filter(content_id=content_id)
    
    def by_interaction_type(self, interaction_type):
        """Filter by interaction type."""
        return self.filter(interaction_type=interaction_type)
    
    def completed(self):
        """Get completed interactions."""
        return self.filter(interaction_type=ContentInteraction.INTERACTION_COMPLETE)
    
    def recent(self, days=7):
        """Get recent interactions within specified days."""
        from django.utils import timezone
        from datetime import timedelta
        cutoff = timezone.now() - timedelta(days=days)
        return self.filter(created_at__gte=cutoff)


class ContentInteractionManager(models.Manager):
    """Custom manager for ContentInteraction."""
    
    def get_queryset(self):
        """Return custom queryset."""
        return ContentInteractionQuerySet(self.model, using=self._db)
    
    def for_user(self, user):
        """Get interactions for a user."""
        return self.get_queryset().for_user(user)
    
    def by_content_type(self, content_type):
        """Get interactions by content type."""
        return self.get_queryset().by_content_type(content_type)
    
    def completed(self):
        """Get completed interactions."""
        return self.get_queryset().completed()
    
    def recent(self, days=7):
        """Get recent interactions."""
        return self.get_queryset().recent(days)


class ContentInteraction(models.Model):
    """Track user interactions with content (music, meditation, boosters, resources)."""
    CONTENT_TYPE_MUSIC = "music"
    CONTENT_TYPE_MEDITATION = "meditation"
    CONTENT_TYPE_BOOSTER = "booster"
    CONTENT_TYPE_RESOURCE = "resource"
    CONTENT_TYPE_ASSESSMENT = "assessment"
    
    CONTENT_TYPE_CHOICES = [
        (CONTENT_TYPE_MUSIC, "Music Track"),
        (CONTENT_TYPE_MEDITATION, "Meditation Session"),
        (CONTENT_TYPE_BOOSTER, "MindCare Booster"),
        (CONTENT_TYPE_RESOURCE, "Guidance Resource"),
        (CONTENT_TYPE_ASSESSMENT, "Assessment"),
    ]
    
    INTERACTION_VIEW = "view"
    INTERACTION_START = "start"
    INTERACTION_PAUSE = "pause"
    INTERACTION_RESUME = "resume"
    INTERACTION_COMPLETE = "complete"
    INTERACTION_LIKE = "like"
    INTERACTION_BOOKMARK = "bookmark"
    INTERACTION_SHARE = "share"
    
    INTERACTION_TYPE_CHOICES = [
        (INTERACTION_VIEW, "View"),
        (INTERACTION_START, "Start"),
        (INTERACTION_PAUSE, "Pause"),
        (INTERACTION_RESUME, "Resume"),
        (INTERACTION_COMPLETE, "Complete"),
        (INTERACTION_LIKE, "Like"),
        (INTERACTION_BOOKMARK, "Bookmark"),
        (INTERACTION_SHARE, "Share"),
    ]
    
    user = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name="content_interactions",
        help_text="User who interacted with content"
    )
    content_type = models.CharField(
        max_length=50,
        choices=CONTENT_TYPE_CHOICES,
        help_text="Type of content"
    )
    content_id = models.PositiveIntegerField(
        help_text="ID of the content item"
    )
    interaction_type = models.CharField(
        max_length=50,
        choices=INTERACTION_TYPE_CHOICES,
        help_text="Type of interaction"
    )
    progress_percentage = models.PositiveIntegerField(
        default=0,
        help_text="Progress percentage (0-100)"
    )
    duration_seconds = models.PositiveIntegerField(
        null=True,
        blank=True,
        help_text="Duration of interaction in seconds"
    )
    metadata = models.JSONField(
        default=dict,
        blank=True,
        help_text="Additional metadata (e.g., track position, mood filter)"
    )
    created_at = models.DateTimeField(
        auto_now_add=True,
        help_text="When interaction occurred"
    )
    
    objects = ContentInteractionManager()
    
    class Meta:
        ordering = ("-created_at",)
        indexes = [
            models.Index(fields=["user", "-created_at"]),
            models.Index(fields=["user", "content_type", "-created_at"]),
            models.Index(fields=["content_type", "content_id", "-created_at"]),
            models.Index(fields=["user", "content_type", "content_id", "interaction_type"]),
        ]
        verbose_name = "Content Interaction"
        verbose_name_plural = "Content Interactions"
    
    def __str__(self) -> str:
        username = getattr(self.user, 'username', 'Unknown') if self.user else 'Unknown'
        return f"{username} • {self.get_content_type_display()} #{self.content_id} • {self.get_interaction_type_display()}"


class SupportGroupActivityQuerySet(models.QuerySet):
    """Custom queryset for SupportGroupActivity with useful filters."""
    
    def for_user(self, user):
        """Filter activities for a specific user."""
        return self.filter(user=user)
    
    def for_group(self, group):
        """Filter activities for a specific group."""
        return self.filter(group=group)
    
    def by_type(self, activity_type):
        """Filter by activity type."""
        return self.filter(activity_type=activity_type)
    
    def joins(self):
        """Get join activities."""
        return self.filter(activity_type=SupportGroupActivity.ACTIVITY_JOIN)
    
    def recent(self, days=7):
        """Get recent activities within specified days."""
        from django.utils import timezone
        from datetime import timedelta
        cutoff = timezone.now() - timedelta(days=days)
        return self.filter(created_at__gte=cutoff)


class SupportGroupActivityManager(models.Manager):
    """Custom manager for SupportGroupActivity."""
    
    def get_queryset(self):
        """Return custom queryset."""
        return SupportGroupActivityQuerySet(self.model, using=self._db)
    
    def for_user(self, user):
        """Get activities for a user."""
        return self.get_queryset().for_user(user)
    
    def for_group(self, group):
        """Get activities for a group."""
        return self.get_queryset().for_group(group)
    
    def joins(self):
        """Get join activities."""
        return self.get_queryset().joins()
    
    def recent(self, days=7):
        """Get recent activities."""
        return self.get_queryset().recent(days)


class SupportGroupActivity(models.Model):
    """Track user activities within support groups."""
    ACTIVITY_JOIN = "join"
    ACTIVITY_LEAVE = "leave"
    ACTIVITY_VIEW = "view"
    ACTIVITY_POST = "post"
    ACTIVITY_COMMENT = "comment"
    
    ACTIVITY_TYPE_CHOICES = [
        (ACTIVITY_JOIN, "Join"),
        (ACTIVITY_LEAVE, "Leave"),
        (ACTIVITY_VIEW, "View"),
        (ACTIVITY_POST, "Post"),
        (ACTIVITY_COMMENT, "Comment"),
    ]
    
    user = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name="support_group_activities",
        help_text="User who performed the activity"
    )
    group = models.ForeignKey(
        'SupportGroup',
        on_delete=models.CASCADE,
        related_name="activities",
        help_text="Support group"
    )
    activity_type = models.CharField(
        max_length=50,
        choices=ACTIVITY_TYPE_CHOICES,
        help_text="Type of activity"
    )
    metadata = models.JSONField(
        default=dict,
        blank=True,
        help_text="Additional metadata"
    )
    created_at = models.DateTimeField(
        auto_now_add=True,
        help_text="When activity occurred"
    )
    
    objects = SupportGroupActivityManager()
    
    class Meta:
        ordering = ("-created_at",)
        indexes = [
            models.Index(fields=["user", "-created_at"]),
            models.Index(fields=["group", "-created_at"]),
            models.Index(fields=["user", "group", "-created_at"]),
        ]
        verbose_name = "Support Group Activity"
        verbose_name_plural = "Support Group Activities"
    
    def __str__(self) -> str:
        username = getattr(self.user, 'username', 'Unknown') if self.user else 'Unknown'
        group_name = getattr(self.group, 'name', 'Unknown') if self.group else 'Unknown'
        return f"{username} • {group_name} • {self.get_activity_type_display()}"

