"""
Professional profile models (counsellors and doctors).
"""
# type: ignore
# pyright: reportAttributeAccessIssue=false
# pylint: disable=no-member,broad-except
from django.contrib.auth.models import User
from django.db import models
import logging
from datetime import datetime

logger = logging.getLogger(__name__)


def counsellor_profile_photo_path(instance, filename):
    """Organize profile photos by user type: counsellors/"""
    ext = filename.split('.')[-1]
    timestamp = datetime.now().strftime('%Y%m%d_%H%M%S')
    user_id = instance.user_id if instance.user else 'unknown'
    return f'counsellors/{user_id}_{timestamp}.{ext}'


def doctor_profile_photo_path(instance, filename):
    """Organize profile photos by user type: doctors/"""
    ext = filename.split('.')[-1]
    timestamp = datetime.now().strftime('%Y%m%d_%H%M%S')
    user_id = instance.user_id if instance.user else 'unknown'
    return f'doctors/{user_id}_{timestamp}.{ext}'


class CounsellorProfile(models.Model):
    """
    Profile for counselors with specialization and availability.
    Used to identify counselors in Chat and UpcomingSession models.
    """
    ACCOUNT_STATUS_ACTIVE = "active"
    ACCOUNT_STATUS_BLOCKED = "blocked"
    ACCOUNT_STATUS_SUSPENDED = "suspended"
    
    ACCOUNT_STATUS_CHOICES = [
        (ACCOUNT_STATUS_ACTIVE, "Active"),
        (ACCOUNT_STATUS_BLOCKED, "Blocked"),
        (ACCOUNT_STATUS_SUSPENDED, "Suspended"),
    ]
    
    user = models.OneToOneField(
        User,
        on_delete=models.CASCADE,
        related_name="counsellorprofile",
        help_text="Associated Django User (must be a counselor)"
    )
    specialization = models.CharField(
        max_length=200,
        blank=True,
        help_text="Counselor's area of specialization"
    )
    experience_years = models.PositiveIntegerField(
        default=0,
        help_text="Years of experience"
    )
    languages = models.JSONField(
        default=list,
        blank=True,
        help_text="List of languages spoken"
    )
    rating = models.DecimalField(
        max_digits=3,
        decimal_places=2,
        default=0.0,
        help_text="Average rating (0.00 to 5.00)"
    )
    is_available = models.BooleanField(
        default=True,
        help_text="Whether counselor is currently available"
    )
    account_status = models.CharField(
        max_length=20,
        choices=ACCOUNT_STATUS_CHOICES,
        default=ACCOUNT_STATUS_ACTIVE,
        help_text="Account status: active, blocked, or suspended"
    )
    bio = models.TextField(
        blank=True,
        help_text="Counselor's biography"
    )
    phone = models.CharField(
        max_length=30,
        blank=True,
        help_text="Phone number"
    )
    profile_photo = models.ImageField(
        upload_to=counsellor_profile_photo_path,
        null=True,
        blank=True,
        help_text="Counsellor's profile photo (max 5MB, JPG/PNG only)"
    )
    created_at = models.DateTimeField(
        auto_now_add=True,
        help_text="When profile was created"
    )
    updated_at = models.DateTimeField(
        auto_now=True,
        help_text="When profile was last updated"
    )

    class Meta:
        ordering = ["-created_at"]
        verbose_name = "Counselor Profile"
        verbose_name_plural = "Counselor Profiles"

    def __str__(self) -> str:
        username = getattr(self.user, 'username', 'Unknown') if self.user else 'Unknown'
        return f"{username} - Counselor"


class CounsellorTimeSlot(models.Model):
    """
    Time slots for counsellor availability throughout the week.
    """
    DAY_MONDAY = "Monday"
    DAY_TUESDAY = "Tuesday"
    DAY_WEDNESDAY = "Wednesday"
    DAY_THURSDAY = "Thursday"
    DAY_FRIDAY = "Friday"
    DAY_SATURDAY = "Saturday"
    DAY_SUNDAY = "Sunday"
    
    DAY_CHOICES = [
        (DAY_MONDAY, "Monday"),
        (DAY_TUESDAY, "Tuesday"),
        (DAY_WEDNESDAY, "Wednesday"),
        (DAY_THURSDAY, "Thursday"),
        (DAY_FRIDAY, "Friday"),
        (DAY_SATURDAY, "Saturday"),
        (DAY_SUNDAY, "Sunday"),
    ]
    
    counsellor = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name='time_slots',
        limit_choices_to={"counsellorprofile__isnull": False},
        help_text="Counselor user"
    )
    day_of_week = models.CharField(
        max_length=10,
        choices=DAY_CHOICES,
        help_text="Day of the week"
    )
    start_time = models.TimeField(
        help_text="Start time of availability"
    )
    end_time = models.TimeField(
        help_text="End time of availability"
    )
    is_available = models.BooleanField(
        default=True,
        help_text="Whether slot is available"
    )
    created_at = models.DateTimeField(
        auto_now_add=True,
        help_text="When slot was created"
    )
    updated_at = models.DateTimeField(
        auto_now=True,
        help_text="When slot was last updated"
    )
    
    class Meta:
        indexes = [
            models.Index(fields=["counsellor", "day_of_week"]),
            models.Index(fields=["counsellor", "is_available"]),
        ]
        verbose_name = "Counselor Time Slot"
        verbose_name_plural = "Counselor Time Slots"
    
    def __str__(self) -> str:
        username = getattr(self.counsellor, 'username', 'Unknown') if self.counsellor else 'Unknown'
        return f"{username} - {self.day_of_week} {self.start_time}-{self.end_time}"


class CounsellorBlockedTime(models.Model):
    """
    Blocked time off for counsellors (PTO, holidays, unavailable dates).
    """
    counsellor = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name='blocked_times',
        limit_choices_to={"counsellorprofile__isnull": False},
        help_text="Counselor user"
    )
    start_date = models.DateField(
        help_text="Start date of blocked period"
    )
    end_date = models.DateField(
        help_text="End date of blocked period (same as start_date for single day)"
    )
    start_time = models.TimeField(
        null=True,
        blank=True,
        help_text="Start time (optional, for partial day blocks)"
    )
    end_time = models.TimeField(
        null=True,
        blank=True,
        help_text="End time (optional, for partial day blocks)"
    )
    reason = models.CharField(
        max_length=200,
        blank=True,
        help_text="Reason for blocking (e.g., 'PTO', 'Holiday', 'Personal')"
    )
    is_all_day = models.BooleanField(
        default=True,
        help_text="Whether the entire day(s) is blocked"
    )
    created_at = models.DateTimeField(
        auto_now_add=True,
        help_text="When blocked time was created"
    )
    updated_at = models.DateTimeField(
        auto_now=True,
        help_text="When blocked time was last updated"
    )
    
    class Meta:
        indexes = [
            models.Index(fields=["counsellor", "start_date", "end_date"]),
            models.Index(fields=["counsellor", "is_all_day"]),
        ]
        verbose_name = "Counselor Blocked Time"
        verbose_name_plural = "Counselor Blocked Times"
        ordering = ["start_date", "start_time"]
    
    def __str__(self) -> str:
        username = getattr(self.counsellor, 'username', 'Unknown') if self.counsellor else 'Unknown'
        if self.start_date == self.end_date:
            date_str = self.start_date.strftime('%Y-%m-%d')
        else:
            date_str = f"{self.start_date} to {self.end_date}"
        return f"{username} - Blocked {date_str}"


class DoctorProfile(models.Model):
    """
    Profile for doctors with specialization and license information.
    """
    ACCOUNT_STATUS_ACTIVE = "active"
    ACCOUNT_STATUS_BLOCKED = "blocked"
    ACCOUNT_STATUS_SUSPENDED = "suspended"
    
    ACCOUNT_STATUS_CHOICES = [
        (ACCOUNT_STATUS_ACTIVE, "Active"),
        (ACCOUNT_STATUS_BLOCKED, "Blocked"),
        (ACCOUNT_STATUS_SUSPENDED, "Suspended"),
    ]
    
    user = models.OneToOneField(
        User,
        on_delete=models.CASCADE,
        related_name="doctorprofile",
        help_text="Associated Django User (must be a doctor)"
    )
    specialization = models.CharField(
        max_length=200,
        blank=True,
        help_text="Doctor's area of specialization"
    )
    experience_years = models.PositiveIntegerField(
        default=0,
        help_text="Years of experience"
    )
    license_number = models.CharField(
        max_length=100,
        blank=True,
        help_text="Medical license number"
    )
    languages = models.JSONField(
        default=list,
        blank=True,
        help_text="List of languages spoken"
    )
    rating = models.DecimalField(
        max_digits=3,
        decimal_places=2,
        default=0.0,
        help_text="Average rating (0.00 to 5.00)"
    )
    is_available = models.BooleanField(
        default=True,
        help_text="Whether doctor is currently available"
    )
    account_status = models.CharField(
        max_length=20,
        choices=ACCOUNT_STATUS_CHOICES,
        default=ACCOUNT_STATUS_ACTIVE,
        help_text="Account status: active, blocked, or suspended"
    )
    bio = models.TextField(
        blank=True,
        help_text="Doctor's biography"
    )
    profile_photo = models.ImageField(
        upload_to=doctor_profile_photo_path,
        null=True,
        blank=True,
        help_text="Doctor's profile photo (max 5MB, JPG/PNG only)"
    )
    created_at = models.DateTimeField(
        auto_now_add=True,
        help_text="When profile was created"
    )
    updated_at = models.DateTimeField(
        auto_now=True,
        help_text="When profile was last updated"
    )

    class Meta:
        ordering = ["-created_at"]
        verbose_name = "Doctor Profile"
        verbose_name_plural = "Doctor Profiles"

    def __str__(self) -> str:
        username = getattr(self.user, 'username', 'Unknown') if self.user else 'Unknown'
        return f"{username} - Doctor"


class DoctorNote(models.Model):
    """
    Personal notes for doctors (clinic reminders, patterns, general notes).
    
    These are private notes that doctors can create for themselves,
    not tied to any specific patient or session.
    """
    doctor = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name='doctor_notes',
        limit_choices_to={"doctorprofile__isnull": False},
        help_text="Doctor who owns this note"
    )
    note_text = models.TextField(
        help_text="The note content"
    )
    category = models.CharField(
        max_length=50,
        blank=True,
        help_text="Optional category/tag for organizing notes"
    )
    is_pinned = models.BooleanField(
        default=False,
        help_text="Whether this note is pinned (shown at top)"
    )
    created_at = models.DateTimeField(
        auto_now_add=True,
        help_text="When note was created"
    )
    updated_at = models.DateTimeField(
        auto_now=True,
        help_text="When note was last updated"
    )
    
    class Meta:
        ordering = ['-is_pinned', '-created_at']
        indexes = [
            models.Index(fields=['doctor', '-created_at']),
            models.Index(fields=['doctor', 'category']),
            models.Index(fields=['doctor', 'is_pinned']),
        ]
        verbose_name = "Doctor Note"
        verbose_name_plural = "Doctor Notes"
    
    def __str__(self) -> str:
        username = getattr(self.doctor, 'username', 'Unknown') if self.doctor else 'Unknown'
        preview = self.note_text[:50] + '...' if len(self.note_text) > 50 else self.note_text
        return f"{username} - {preview}"


class CounsellorSignup(models.Model):
    """
    Track counsellor signup/registration attempts and information.
    This model stores signup data for analytics and tracking purposes.
    """
    email = models.EmailField(
        help_text="Email address used for signup"
    )
    username = models.CharField(
        max_length=150,
        help_text="Username chosen during signup"
    )
    full_name = models.CharField(
        max_length=200,
        blank=True,
        help_text="Full name provided during signup"
    )
    phone = models.CharField(
        max_length=30,
        blank=True,
        help_text="Phone number provided during signup"
    )
    specialization = models.CharField(
        max_length=200,
        blank=True,
        help_text="Specialization provided during signup"
    )
    experience_years = models.PositiveIntegerField(
        default=0,
        help_text="Years of experience provided"
    )
    languages = models.JSONField(
        default=list,
        blank=True,
        help_text="Languages spoken"
    )
    bio = models.TextField(
        blank=True,
        help_text="Bio provided during signup"
    )
    user = models.OneToOneField(
        User,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="counsellor_signup",
        help_text="Associated User account (if registration was successful)"
    )
    is_completed = models.BooleanField(
        default=False,
        help_text="Whether signup was successfully completed"
    )
    created_at = models.DateTimeField(
        auto_now_add=True,
        help_text="When signup attempt was created"
    )
    completed_at = models.DateTimeField(
        null=True,
        blank=True,
        help_text="When signup was successfully completed"
    )
    ip_address = models.GenericIPAddressField(
        null=True,
        blank=True,
        help_text="IP address of signup attempt"
    )
    user_agent = models.TextField(
        blank=True,
        help_text="User agent string from signup request"
    )

    class Meta:
        ordering = ["-created_at"]
        verbose_name = "Counsellor Signup"
        verbose_name_plural = "Counsellor Signups"
        indexes = [
            models.Index(fields=["email"]),
            models.Index(fields=["username"]),
            models.Index(fields=["is_completed", "created_at"]),
        ]

    def __str__(self) -> str:
        status = "Completed" if self.is_completed else "Pending"
        return f"{self.email} - {status} - {self.created_at.strftime('%Y-%m-%d')}"
