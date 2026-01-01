"""
Doctor-specific models for prescriptions, follow-ups, and related functionality.
"""
# type: ignore
# pyright: reportAttributeAccessIssue=false
# pylint: disable=no-member,broad-except
from django.contrib.auth.models import User
from django.db import models
from django.utils import timezone
import logging

logger = logging.getLogger(__name__)


class Prescription(models.Model):
    """
    Prescription model for doctors to prescribe medications to patients.
    
    Supports pending prescriptions (awaiting doctor signature),
    signed prescriptions, and prescription history.
    """
    TYPE_NEW = "new"
    TYPE_REFILL = "refill"
    TYPE_HISTORICAL = "historical"
    
    TYPE_CHOICES = [
        (TYPE_NEW, "New Prescription"),
        (TYPE_REFILL, "Refill"),
        (TYPE_HISTORICAL, "Historical"),
    ]
    
    STATUS_PENDING = "pending"
    STATUS_SIGNED = "signed"
    STATUS_SENT = "sent"
    STATUS_CANCELLED = "cancelled"
    
    STATUS_CHOICES = [
        (STATUS_PENDING, "Pending"),
        (STATUS_SIGNED, "Signed"),
        (STATUS_SENT, "Sent to Pharmacy"),
        (STATUS_CANCELLED, "Cancelled"),
    ]
    
    patient = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name='prescriptions',
        help_text="Patient who needs this prescription"
    )
    doctor = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name='prescribed_medications',
        limit_choices_to={"doctorprofile__isnull": False},
        help_text="Doctor who prescribed this medication"
    )
    medication = models.CharField(
        max_length=200,
        help_text="Name of the medication"
    )
    strength = models.CharField(
        max_length=100,
        blank=True,
        help_text="Strength/dosage (e.g., '50 mg', '20 mg')"
    )
    frequency = models.CharField(
        max_length=200,
        blank=True,
        help_text="Frequency (e.g., 'Once daily (OD)', 'At bedtime (HS)')"
    )
    duration = models.CharField(
        max_length=100,
        blank=True,
        help_text="Duration (e.g., '30 days', '2 weeks')"
    )
    prescription_type = models.CharField(
        max_length=20,
        choices=TYPE_CHOICES,
        default=TYPE_NEW,
        help_text="Type of prescription"
    )
    instructions = models.TextField(
        blank=True,
        help_text="Instructions for the patient (e.g., 'Take after food')"
    )
    remarks = models.TextField(
        blank=True,
        help_text="Doctor's remarks/notes"
    )
    pharmacy_notes = models.TextField(
        blank=True,
        help_text="Notes for the pharmacy (e.g., 'Dispense generic if branded unavailable')"
    )
    patient_instructions = models.TextField(
        blank=True,
        help_text="Additional instructions for the patient"
    )
    status = models.CharField(
        max_length=20,
        choices=STATUS_CHOICES,
        default=STATUS_PENDING,
        help_text="Current status of the prescription"
    )
    safety_confirmed = models.BooleanField(
        default=False,
        help_text="Whether doctor confirmed review of allergies and interactions"
    )
    signed_at = models.DateTimeField(
        null=True,
        blank=True,
        help_text="When prescription was signed by doctor"
    )
    signature = models.TextField(
        blank=True,
        help_text="Doctor's digital signature (base64 encoded or reference)"
    )
    requested_on = models.DateTimeField(
        default=timezone.now,
        help_text="When prescription was requested (by patient or counsellor)"
    )
    session = models.ForeignKey(
        'UpcomingSession',
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='prescriptions',
        help_text="Optional reference to the consultation session"
    )
    created_at = models.DateTimeField(
        auto_now_add=True,
        help_text="When prescription was created"
    )
    updated_at = models.DateTimeField(
        auto_now=True,
        help_text="When prescription was last updated"
    )
    
    class Meta:
        ordering = ['-created_at', '-id']
        indexes = [
            models.Index(fields=['patient', '-created_at']),
            models.Index(fields=['doctor', '-created_at']),
            models.Index(fields=['doctor', 'status']),
            models.Index(fields=['status', '-created_at']),
            models.Index(fields=['patient', 'status']),
        ]
        verbose_name = "Prescription"
        verbose_name_plural = "Prescriptions"
    
    def __str__(self) -> str:
        patient_name = getattr(self.patient, 'username', 'Unknown') if self.patient else 'Unknown'
        return f"{patient_name} - {self.medication} ({self.status})"
    
    def save(self, *args, **kwargs):
        """Auto-set signed_at when status changes to signed."""
        if self.status == self.STATUS_SIGNED and not self.signed_at:
            self.signed_at = timezone.now()
        super().save(*args, **kwargs)


class DoctorTimeSlot(models.Model):
    """
    Time slots for doctor availability on specific dates.
    Doctors can set availability for specific dates with time ranges.
    """
    doctor = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name='doctor_time_slots',
        limit_choices_to={"doctorprofile__isnull": False},
        help_text="Doctor user"
    )
    date = models.DateField(
        help_text="Date of availability"
    )
    start_time = models.TimeField(
        help_text="Start time of availability"
    )
    end_time = models.TimeField(
        help_text="End time of availability"
    )
    session_duration_minutes = models.IntegerField(
        default=30,
        help_text="Duration of each consultation session in minutes"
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
            models.Index(fields=["doctor", "date"]),
            models.Index(fields=["doctor", "is_available"]),
            models.Index(fields=["doctor", "date", "start_time"]),
        ]
        verbose_name = "Doctor Time Slot"
        verbose_name_plural = "Doctor Time Slots"
        unique_together = [['doctor', 'date', 'start_time', 'end_time']]
        ordering = ['date', 'start_time']
    
    def __str__(self) -> str:
        username = getattr(self.doctor, 'username', 'Unknown') if self.doctor else 'Unknown'
        return f"{username} - {self.date} {self.start_time}-{self.end_time}"


class DoctorBlockedTime(models.Model):
    """
    Blocked time off for doctors (PTO, holidays, unavailable dates).
    """
    doctor = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name='doctor_blocked_times',
        limit_choices_to={"doctorprofile__isnull": False},
        help_text="Doctor user"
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
            models.Index(fields=["doctor", "start_date", "end_date"]),
            models.Index(fields=["doctor", "is_all_day"]),
        ]
        verbose_name = "Doctor Blocked Time"
        verbose_name_plural = "Doctor Blocked Times"
        ordering = ["start_date", "start_time"]
    
    def __str__(self) -> str:
        username = getattr(self.doctor, 'username', 'Unknown') if self.doctor else 'Unknown'
        return f"{username} - {self.start_date} to {self.end_date}"


class FollowUp(models.Model):
    """
    Follow-up appointments scheduled by doctors for patients.
    """
    STATUS_SCHEDULED = "scheduled"
    STATUS_COMPLETED = "completed"
    STATUS_CANCELLED = "cancelled"
    STATUS_NO_SHOW = "no_show"
    
    STATUS_CHOICES = [
        (STATUS_SCHEDULED, "Scheduled"),
        (STATUS_COMPLETED, "Completed"),
        (STATUS_CANCELLED, "Cancelled"),
        (STATUS_NO_SHOW, "No Show"),
    ]
    
    patient = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name='doctor_followups',
        help_text="Patient who needs the follow-up"
    )
    doctor = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name='scheduled_followups',
        limit_choices_to={"doctorprofile__isnull": False},
        help_text="Doctor who scheduled this follow-up"
    )
    scheduled_date = models.DateTimeField(
        help_text="When the follow-up is scheduled"
    )
    reason = models.TextField(
        blank=True,
        help_text="Reason for the follow-up or notes"
    )
    status = models.CharField(
        max_length=20,
        choices=STATUS_CHOICES,
        default=STATUS_SCHEDULED,
        help_text="Current status of the follow-up"
    )
    original_prescription = models.ForeignKey(
        Prescription,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='followups',
        help_text="Optional reference to original prescription that triggered this follow-up"
    )
    notes = models.TextField(
        blank=True,
        help_text="Additional notes about the follow-up"
    )
    created_at = models.DateTimeField(
        auto_now_add=True,
        help_text="When follow-up was created"
    )
    updated_at = models.DateTimeField(
        auto_now=True,
        help_text="When follow-up was last updated"
    )
    
    class Meta:
        ordering = ['scheduled_date', '-id']
        indexes = [
            models.Index(fields=['patient', '-scheduled_date']),
            models.Index(fields=['doctor', '-scheduled_date']),
            models.Index(fields=['doctor', 'status']),
            models.Index(fields=['status', 'scheduled_date']),
        ]
        verbose_name = "Follow-up"
        verbose_name_plural = "Follow-ups"
    
    def __str__(self) -> str:
        patient_name = getattr(self.patient, 'username', 'Unknown') if self.patient else 'Unknown'
        return f"{patient_name} - Follow-up on {self.scheduled_date.strftime('%Y-%m-%d')} ({self.status})"


class UserClinicalNote(models.Model):
    """
    Clinical notes created by doctors for patients during consultations.
    
    These notes document patient consultations, observations, diagnoses,
    and treatment recommendations.
    """
    doctor = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name='clinical_notes',
        limit_choices_to={"doctorprofile__isnull": False},
        help_text="Doctor who created this clinical note"
    )
    patient = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name='patient_clinical_notes',
        help_text="Patient this clinical note is about"
    )
    consult = models.ForeignKey(
        'UpcomingSession',
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='clinical_notes',
        help_text="Optional reference to the consultation session"
    )
    title = models.CharField(
        max_length=200,
        blank=True,
        help_text="Title or summary of the clinical note"
    )
    note_text = models.TextField(
        help_text="Main clinical note content (observations, diagnosis, etc.)"
    )
    suggestions = models.TextField(
        blank=True,
        help_text="Treatment suggestions or recommendations"
    )
    diet_care = models.TextField(
        blank=True,
        help_text="Diet and nutrition recommendations"
    )
    activity_exercise = models.TextField(
        blank=True,
        help_text="Activity and exercise recommendations"
    )
    created_at = models.DateTimeField(
        auto_now_add=True,
        help_text="When clinical note was created"
    )
    updated_at = models.DateTimeField(
        auto_now=True,
        help_text="When clinical note was last updated"
    )
    
    class Meta:
        ordering = ['-created_at', '-id']
        indexes = [
            models.Index(fields=['doctor', '-created_at']),
            models.Index(fields=['patient', '-created_at']),
            models.Index(fields=['consult', '-created_at']),
            models.Index(fields=['doctor', 'patient']),
        ]
        verbose_name = "User Clinical Note"
        verbose_name_plural = "User Clinical Notes"
    
    def __str__(self) -> str:
        patient_name = getattr(self.patient, 'username', 'Unknown') if self.patient else 'Unknown'
        title = self.title if self.title else 'Clinical Note'
        return f"{patient_name} - {title} ({self.created_at.strftime('%Y-%m-%d')})"