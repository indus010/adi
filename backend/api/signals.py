"""
Signals for automatic updates when models change.
"""
from django.db.models.signals import post_save
from django.dispatch import receiver
from django.db.models import Avg
from .models import SessionRating
from .models import DoctorRating
import logging

logger = logging.getLogger(__name__)

@receiver(post_save, sender=SessionRating)
def update_counselor_rating(sender, instance, created, **kwargs):
    """
    Automatically update counselor's average rating when new rating is submitted.
    This ensures the CounsellorProfile.rating field stays current.
    """
    if created:
        counselor = instance.counsellor
        if counselor is None:
            logger.warning(
                "SessionRating %d created without counsellor - cannot update rating",
                instance.id
            )
            return
        
        if hasattr(counselor, 'counsellorprofile'):
            try:
                # Calculate new average rating from all ratings
                avg_rating = SessionRating.objects.filter(
                    counsellor=counselor
                ).aggregate(Avg('rating'))['rating__avg']
                
                if avg_rating is not None:
                    profile = counselor.counsellorprofile
                    old_rating = profile.rating
                    profile.rating = round(avg_rating, 2)
                    profile.save()
                    
                    logger.info(
                        "Updated counselor %s rating: %.2f -> %.2f (based on %d ratings)",
                        counselor.username,
                        old_rating,
                        profile.rating,
                        SessionRating.objects.filter(counsellor=counselor).count()
                    )
                else:
                    logger.warning(
                        "No ratings found for counselor %s after creating rating %d",
                        counselor.username,
                        instance.id
                    )
            except Exception as e:
                logger.error(
                    "Error updating counselor rating for %s: %s",
                    counselor.username if counselor else 'Unknown',
                    e,
                    exc_info=True
                )
        else:
            logger.warning(
                "Counselor %s does not have a CounsellorProfile - cannot update rating",
                counselor.username if counselor else 'Unknown'
            )


@receiver(post_save, sender=DoctorRating)
def update_doctor_rating(sender, instance, created, **kwargs):
    """
    Update the DoctorProfile.average rating when a new DoctorRating is created.
    """
    if created:
        doctor = instance.doctor
        if doctor is None:
            logger.warning("DoctorRating %d created without doctor - cannot update rating", instance.id)
            return

        if hasattr(doctor, 'doctorprofile'):
            try:
                avg_rating = DoctorRating.objects.filter(doctor=doctor).aggregate(Avg('rating'))['rating__avg']
                if avg_rating is not None:
                    profile = doctor.doctorprofile
                    old_rating = profile.rating
                    profile.rating = round(avg_rating, 2)
                    profile.save()
                    logger.info(
                        "Updated doctor %s rating: %.2f -> %.2f (based on %d ratings)",
                        doctor.username,
                        old_rating,
                        profile.rating,
                        DoctorRating.objects.filter(doctor=doctor).count()
                    )
                else:
                    logger.warning("No doctor ratings found for %s after creating rating %d", doctor.username, instance.id)
            except Exception as e:
                logger.error("Error updating doctor rating for %s: %s", doctor.username if doctor else 'Unknown', e, exc_info=True)
        else:
            logger.warning("Doctor %s does not have a DoctorProfile - cannot update rating", doctor.username if doctor else 'Unknown')
