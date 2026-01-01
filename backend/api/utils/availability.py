"""
Utility functions for checking counsellor availability based on time slots and blocked dates.
"""
from django.utils import timezone
from django.contrib.auth import get_user_model
from datetime import datetime, time, date
from typing import Optional
import logging

from api.models.professional_models import CounsellorTimeSlot, CounsellorBlockedTime

logger = logging.getLogger(__name__)

User = get_user_model()

# Day name mapping
DAY_NAMES = {
    0: 'Monday',
    1: 'Tuesday',
    2: 'Wednesday',
    3: 'Thursday',
    4: 'Friday',
    5: 'Saturday',
    6: 'Sunday',
}


def is_counsellor_available(counsellor: User, check_time: Optional[datetime] = None) -> bool:
    """
    Check if a counsellor is available at a given time.
    
    Args:
        counsellor: User instance with CounsellorProfile
        check_time: Optional datetime to check. If None, uses current time.
        
    Returns:
        True if counsellor is available, False otherwise
    """
    if not hasattr(counsellor, 'counsellorprofile'):
        logger.debug(f"User {counsellor.username} is not a counsellor")
        return False
    
    # Check if profile is marked as available
    if not counsellor.counsellorprofile.is_available:
        logger.debug(f"Counsellor {counsellor.username} profile is marked as unavailable")
        return False
    
    # Use current time if not specified
    if check_time is None:
        check_time = timezone.now()
    
    # Ensure timezone-aware
    if not timezone.is_aware(check_time):
        check_time = timezone.make_aware(check_time)
    
    # Convert to local time for day/time extraction
    local_time = timezone.localtime(check_time)
    check_date = local_time.date()
    check_time_only = local_time.time()
    day_of_week = DAY_NAMES[local_time.weekday()]
    
    # Check if date is blocked
    blocked_times = CounsellorBlockedTime.objects.filter(
        counsellor=counsellor,
        start_date__lte=check_date,
        end_date__gte=check_date
    )
    
    for blocked in blocked_times:
        # If it's an all-day block, counsellor is not available
        if blocked.is_all_day:
            logger.debug(f"Counsellor {counsellor.username} has all-day block on {check_date}")
            return False
        
        # If it's a partial day block, check if current time falls within blocked time
        if blocked.start_time and blocked.end_time:
            # Handle time ranges that span midnight
            if blocked.start_time <= blocked.end_time:
                # Normal time range (e.g., 09:00-17:00)
                if blocked.start_time <= check_time_only <= blocked.end_time:
                    logger.debug(
                        f"Counsellor {counsellor.username} has blocked time "
                        f"{blocked.start_time}-{blocked.end_time} on {check_date}"
                    )
                    return False
            else:
                # Time range spans midnight (e.g., 22:00-02:00)
                if check_time_only >= blocked.start_time or check_time_only <= blocked.end_time:
                    logger.debug(
                        f"Counsellor {counsellor.username} has blocked time "
                        f"{blocked.start_time}-{blocked.end_time} on {check_date} (spans midnight)"
                    )
                    return False
    
    # Check if there's an available time slot for this day and time
    time_slots = CounsellorTimeSlot.objects.filter(
        counsellor=counsellor,
        day_of_week=day_of_week,
        is_available=True
    )
    
    if not time_slots.exists():
        logger.debug(
            f"Counsellor {counsellor.username} has no available time slots for {day_of_week}"
        )
        return False
    
    # Check if current time falls within any available time slot
    for slot in time_slots:
        if slot.start_time <= check_time_only <= slot.end_time:
            logger.debug(
                f"Counsellor {counsellor.username} is available at {check_time} "
                f"(matches slot {slot.start_time}-{slot.end_time} on {day_of_week})"
            )
            return True
    
    logger.debug(
        f"Counsellor {counsellor.username} has time slots for {day_of_week} "
        f"but current time {check_time_only} doesn't match any slot"
    )
    return False


def get_available_counsellors(check_time: Optional[datetime] = None) -> list[User]:
    """
    Get all counsellors who are currently available.
    
    Args:
        check_time: Optional datetime to check. If None, uses current time.
        
    Returns:
        List of User instances that are available counsellors
    """
    # Get all users with counsellor profiles that are marked as available
    counsellors = User.objects.filter(
        counsellorprofile__isnull=False,
        counsellorprofile__is_available=True,
        is_active=True
    ).select_related('counsellorprofile')
    
    # Filter by availability
    available = []
    for counsellor in counsellors:
        if is_counsellor_available(counsellor, check_time):
            available.append(counsellor)
    
    logger.info(f"Found {len(available)} available counsellors out of {counsellors.count()} total")
    return available


def get_first_available_counsellor(check_time: Optional[datetime] = None) -> Optional[User]:
    """
    Get the first available counsellor.
    
    Args:
        check_time: Optional datetime to check. If None, uses current time.
        
    Returns:
        First available User instance, or None if no counsellors are available
    """
    available = get_available_counsellors(check_time)
    if available:
        return available[0]
    return None

