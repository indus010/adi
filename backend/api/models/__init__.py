"""
Django models package for the mental health counseling platform.

All models are organized into separate files by functionality for better
maintainability and understanding.
"""

# User models
from .user_models import UserProfile

# Professional profiles
from .professional_models import CounsellorProfile, CounsellorSignup, CounsellorTimeSlot, CounsellorBlockedTime, DoctorProfile, DoctorNote

# Doctor-specific models
from .doctor_models import Prescription, FollowUp, DoctorTimeSlot, DoctorBlockedTime, UserClinicalNote

# Communication models
from .chat_models import Chat, ChatMessage
from .call_models import Call

# Session models
from .session_models import UpcomingSession, SessionRating, DoctorRating

# Wellness models
from .wellness_models import WellnessTask, MyJournal
from .mood_models import MoodLog

# Community models
from .support_group_models import SupportGroup, SupportGroupMembership

# Content models
from .content_models import (
    Affirmation,
    GuidanceResource,
    MusicTrack,
    MindCareBooster,
    MindCareBoosterGameAttempt,
    MeditationSession,
    BreathingSession,
)

# Assessment models
from .assessment_models import Assessment, AssessmentQuestion, AssessmentResult

# Authentication models
from .auth_models import EmailOTP

# Feedback models
from .feedback_models import UserFeedback

# Activity models
from .activity_models import UserActivity, ContentInteraction, SupportGroupActivity

# Notification models
from .notification_models import DeviceToken, Reminder

# Export all models for backward compatibility
__all__ = [
    # User models
    'UserProfile',
    # Professional profiles
    'CounsellorProfile',
    'CounsellorSignup',
    'CounsellorTimeSlot',
    'CounsellorBlockedTime',
    'DoctorProfile',
    'DoctorNote',
    'Prescription',
    'FollowUp',
    'DoctorTimeSlot',
    'DoctorBlockedTime',
    'UserClinicalNote',
    # Communication models
    'Chat',
    'ChatMessage',
    'Call',
    # Session models
    'UpcomingSession',
    'SessionRating',
    'DoctorRating',
    # Wellness models
    'WellnessTask',
    'MyJournal',
    'MoodLog',
    # Community models
    'SupportGroup',
    'SupportGroupMembership',
    # Content models
    'Affirmation',
    'GuidanceResource',
    'MusicTrack',
    'MindCareBooster',
    'MindCareBoosterGameAttempt',
    'MeditationSession',
    'BreathingSession',
    # Assessment models
    'Assessment',
    'AssessmentQuestion',
    'AssessmentResult',
    # Authentication models
    'EmailOTP',
    # Feedback models
    'UserFeedback',
    # Activity models
    'UserActivity',
    'ContentInteraction',
    'SupportGroupActivity',
    # Notification models
    'DeviceToken',
    'Reminder',
]

