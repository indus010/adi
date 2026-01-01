"""
Django models for the mental health counseling platform.

All models are designed to ensure data persistence, proper relationships,
and automatic timestamp management. Chat and message data is saved to
the database for history and counselor access.

Note: Django ORM dynamically adds attributes (.objects, .id, .user_id, etc.)
Type checker warnings about these are false positives.
"""
# type: ignore
# pyright: reportAttributeAccessIssue=false
# pylint: disable=no-member,broad-except
from django.contrib.auth.models import User
from django.db import models
from django.db.models import Q
from django.utils import timezone
import logging

logger = logging.getLogger(__name__)

class GuidanceResource(models.Model):
    """Guidance resources (articles, videos, podcasts)."""
    RESOURCE_TYPE_ARTICLE = "article"
    RESOURCE_TYPE_VIDEO = "video"
    RESOURCE_TYPE_PODCAST = "podcast"
    
    RESOURCE_TYPE_CHOICES = [
        (RESOURCE_TYPE_ARTICLE, "Article"),
        (RESOURCE_TYPE_VIDEO, "Video"),
        (RESOURCE_TYPE_PODCAST, "Podcast"),
    ]

    resource_type = models.CharField(
        max_length=40,
        choices=RESOURCE_TYPE_CHOICES,
        default=RESOURCE_TYPE_ARTICLE,
        help_text="Resource type"
    )
    title = models.CharField(
        max_length=200,
        help_text="Resource title"
    )
    subtitle = models.CharField(
        max_length=200,
        blank=True,
        help_text="Resource subtitle"
    )
    summary = models.TextField(
        blank=True,
        help_text="Resource summary"
    )
    category = models.CharField(
        max_length=100,
        blank=True,
        help_text="Resource category"
    )
    duration = models.CharField(
        max_length=20,
        blank=True,
        help_text="Resource duration (e.g., '5 min', '10:30')"
    )
    media_url = models.URLField(
        blank=True,
        help_text="Media file URL"
    )
    thumbnail = models.URLField(
        blank=True,
        help_text="Thumbnail image URL"
    )
    is_featured = models.BooleanField(
        default=False,
        help_text="Whether resource is featured"
    )
    order = models.PositiveIntegerField(
        default=0,
        help_text="Display order"
    )
    created_at = models.DateTimeField(
        auto_now_add=True,
        help_text="When resource was created"
    )
    updated_at = models.DateTimeField(
        auto_now=True,
        help_text="When resource was last updated"
    )

    class Meta:
        ordering = ["order", "title"]
        verbose_name = "Guidance Resource"
        verbose_name_plural = "Guidance Resources"

    def __str__(self) -> str:
        return f"{self.resource_type} • {self.title}"


class MusicTrack(models.Model):
    """Music tracks for mood-based listening."""
    MOOD_CALM = "calm"
    MOOD_FOCUS = "focus"
    MOOD_SLEEP = "sleep"
    MOOD_UPLIFT = "uplift"
    
    MOOD_CHOICES = [
        (MOOD_CALM, "Calm"),
        (MOOD_FOCUS, "Focus"),
        (MOOD_SLEEP, "Sleep"),
        (MOOD_UPLIFT, "Uplift"),
    ]

    username = models.CharField(
        max_length=255,
        default="",
        help_text="User's full name at time of track registration"
    )
    userid = models.IntegerField(
        null=True,
        blank=True,
        help_text="User ID at time of track registration"
    )
    user = models.ForeignKey(
        User,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="music_tracks",
        help_text="User who played the track"
    )
    title = models.CharField(
        max_length=160,
        unique=True,
        help_text="Track title"
    )
    description = models.TextField(
        blank=True,
        help_text="Track description"
    )
    duration_seconds = models.PositiveIntegerField(
        default=180,
        help_text="Track duration in seconds"
    )
    audio_url = models.URLField(
        blank=True,
        help_text="Audio file URL"
    )
    mood = models.CharField(
        max_length=20,
        choices=MOOD_CHOICES,
        default=MOOD_CALM,
        help_text="Mood category"
    )
    thumbnail = models.URLField(
        blank=True,
        help_text="Thumbnail URL"
    )
    order = models.PositiveIntegerField(
        default=0,
        help_text="Display order"
    )
    created_at = models.DateTimeField(
        auto_now_add=True,
        help_text="When track was created"
    )
    updated_at = models.DateTimeField(
        auto_now=True,
        help_text="When track was last updated"
    )

    class Meta:
        ordering = ["order", "title"]
        verbose_name = "Music Track"
        verbose_name_plural = "Music Tracks"

    def __str__(self) -> str:
        return str(self.title) if self.title else "Untitled Track"


class MindCareBooster(models.Model):
    """Mind care boosters (breathing, audio, movement, reflection)."""
    CATEGORY_BREATHING = "breathing"
    CATEGORY_AUDIO = "audio"
    CATEGORY_MOVEMENT = "movement"
    CATEGORY_REFLECTION = "reflection"
    
    CATEGORY_CHOICES = [
        (CATEGORY_BREATHING, "Breathing"),
        (CATEGORY_AUDIO, "Audio"),
        (CATEGORY_MOVEMENT, "Movement"),
        (CATEGORY_REFLECTION, "Reflection"),
    ]

    title = models.CharField(
        max_length=160,
        unique=True,
        help_text="Booster title"
    )
    subtitle = models.CharField(
        max_length=160,
        blank=True,
        help_text="Booster subtitle"
    )
    description = models.TextField(
        blank=True,
        help_text="Booster description"
    )
    category = models.CharField(
        max_length=32,
        choices=CATEGORY_CHOICES,
        default=CATEGORY_BREATHING,
        help_text="Booster category"
    )
    icon = models.CharField(
        max_length=40,
        blank=True,
        help_text="Icon identifier"
    )
    action_label = models.CharField(
        max_length=60,
        default="Start",
        help_text="Action button label"
    )
    prompt = models.TextField(
        blank=True,
        help_text="Booster prompt text"
    )
    order = models.PositiveIntegerField(
        default=0,
        help_text="Display order"
    )
    estimated_seconds = models.PositiveIntegerField(
        default=120,
        help_text="Estimated duration in seconds"
    )
    resource_url = models.URLField(
        blank=True,
        help_text="Resource URL"
    )
    created_at = models.DateTimeField(
        auto_now_add=True,
        help_text="When booster was created"
    )
    updated_at = models.DateTimeField(
        auto_now=True,
        help_text="When booster was last updated"
    )

    class Meta:
        ordering = ["order", "title"]
        verbose_name = "Mind Care Booster"
        verbose_name_plural = "Mind Care Boosters"


    def __str__(self) -> str:
        return str(self.title) if self.title else "Untitled Track"


class MindCareBoosterGameAttempt(models.Model):
    """Track user attempts at mindcare booster games (missing letters, unscramble)."""
    GAME_TYPE_MISSING_LETTERS = "missing_letters"
    GAME_TYPE_UNSCRAMBLE = "unscramble"
    
    GAME_TYPE_CHOICES = [
        (GAME_TYPE_MISSING_LETTERS, "Missing Letters"),
        (GAME_TYPE_UNSCRAMBLE, "Unscramble"),
    ]

    user = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name="booster_game_attempts",
        help_text="User who played the game"
    )
    game_type = models.CharField(
        max_length=32,
        choices=GAME_TYPE_CHOICES,
        help_text="Type of game played"
    )
    word = models.CharField(
        max_length=100,
        help_text="The word used in the game"
    )
    user_answer = models.CharField(
        max_length=100,
        help_text="User's answer/attempt"
    )
    is_correct = models.BooleanField(
        default=False,
        help_text="Whether the answer was correct"
    )
    created_at = models.DateTimeField(
        auto_now_add=True,
        help_text="When the game attempt was made"
    )

    class Meta:
        ordering = ["-created_at"]
        indexes = [
            models.Index(fields=["user", "-created_at"]),
            models.Index(fields=["user", "game_type", "-created_at"]),
            models.Index(fields=["game_type", "-created_at"]),
        ]
        verbose_name = "MindCare Booster Game Attempt"
        verbose_name_plural = "MindCare Booster Game Attempts"

    def __str__(self) -> str:
        username = getattr(self.user, 'username', 'Unknown') if self.user else 'Unknown'
        status = "✓" if self.is_correct else "✗"
        return f"{username} • {self.get_game_type_display()} • {self.word} {status}"


class MeditationSession(models.Model):
    """Meditation sessions with different difficulty levels."""
    DIFFICULTY_BEGINNER = "beginner"
    DIFFICULTY_INTERMEDIATE = "intermediate"
    DIFFICULTY_ADVANCED = "advanced"
    
    DIFFICULTY_CHOICES = [
        (DIFFICULTY_BEGINNER, "Beginner"),
        (DIFFICULTY_INTERMEDIATE, "Intermediate"),
        (DIFFICULTY_ADVANCED, "Advanced"),
    ]

    title = models.CharField(
        max_length=160,
        unique=True,
        help_text="Session title"
    )
    subtitle = models.CharField(
        max_length=160,
        blank=True,
        help_text="Session subtitle"
    )
    description = models.TextField(
        blank=True,
        help_text="Session description"
    )
    category = models.CharField(
        max_length=60,
        help_text="Session category"
    )
    duration_minutes = models.PositiveIntegerField(
        default=5,
        help_text="Session duration in minutes"
    )
    difficulty = models.CharField(
        max_length=20,
        choices=DIFFICULTY_CHOICES,
        default=DIFFICULTY_BEGINNER,
        help_text="Difficulty level"
    )
    audio_url = models.URLField(
        blank=True,
        help_text="Audio file URL"
    )
    video_url = models.URLField(
        blank=True,
        help_text="Video file URL"
    )
    is_featured = models.BooleanField(
        default=False,
        help_text="Whether session is featured"
    )
    thumbnail = models.URLField(
        blank=True,
        help_text="Thumbnail URL"
    )
    order = models.PositiveIntegerField(
        default=0,
        help_text="Display order"
    )
    created_at = models.DateTimeField(
        auto_now_add=True,
        help_text="When session was created"
    )
    updated_at = models.DateTimeField(
        auto_now=True,
        help_text="When session was last updated"
    )

    class Meta:
        ordering = ["order", "title"]
        verbose_name = "Meditation Session"
        verbose_name_plural = "Meditation Sessions"

    def __str__(self) -> str:
        return str(self.title) if self.title else "Untitled Track"


class BreathingSession(models.Model):
    """User breathing exercise sessions with inhale and exhale tracking."""
    
    username = models.CharField(
        max_length=255,
        default="",
        help_text="User's full name at time of session"
    )
    userid = models.IntegerField(
        null=True,
        blank=True,
        help_text="User ID at time of session"
    )
    user = models.ForeignKey(
        User,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="breathing_sessions",
        help_text="User who performed the breathing exercise"
    )
    inhale_seconds = models.PositiveIntegerField(
        default=4,
        help_text="Inhale duration in seconds"
    )
    exhale_seconds = models.PositiveIntegerField(
        default=4,
        help_text="Exhale duration in seconds"
    )
    inhale_count = models.PositiveIntegerField(
        default=0,
        help_text="Number of inhale cycles completed"
    )
    exhale_count = models.PositiveIntegerField(
        default=0,
        help_text="Number of exhale cycles completed"
    )
    total_duration_seconds = models.PositiveIntegerField(
        default=0,
        help_text="Total session duration in seconds"
    )
    created_at = models.DateTimeField(
        auto_now_add=True,
        help_text="When session was created"
    )
    updated_at = models.DateTimeField(
        auto_now=True,
        help_text="When session was last updated"
    )

    class Meta:
        ordering = ["-created_at"]
        verbose_name = "Breathing Session"
        verbose_name_plural = "Breathing Sessions"

    def __str__(self) -> str:
        return f"{self.username or 'Anonymous'} - {self.inhale_seconds}/{self.exhale_seconds} ({self.created_at})"


class Affirmation(models.Model):
    """Daily affirmations for mental wellness and self-care."""
    
    text = models.TextField(
        help_text="Affirmation text"
    )
    category = models.CharField(
        max_length=100,
        blank=True,
        help_text="Affirmation category (e.g., self-love, strength, calm, growth)"
    )
    is_active = models.BooleanField(
        default=True,
        help_text="Whether affirmation is active and visible"
    )
    order = models.PositiveIntegerField(
        default=0,
        help_text="Display order"
    )
    created_at = models.DateTimeField(
        auto_now_add=True,
        help_text="When affirmation was created"
    )
    updated_at = models.DateTimeField(
        auto_now=True,
        help_text="When affirmation was last updated"
    )

    class Meta:
        ordering = ["order", "created_at"]
        verbose_name = "Affirmation"
        verbose_name_plural = "Affirmations"

    def __str__(self) -> str:
        return self.text[:50] + "..." if len(self.text) > 50 else self.text

