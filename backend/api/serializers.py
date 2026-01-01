from django.contrib.auth import get_user_model
from django.contrib.auth.models import User
from django.utils import timezone
from rest_framework import serializers

from .models import (
    Affirmation,
    Assessment,
    AssessmentQuestion,
    AssessmentResult,
    BreathingSession,
    Call,
    Chat,
    ChatMessage,
    CounsellorProfile,
    CounsellorSignup,
    CounsellorTimeSlot,
    CounsellorBlockedTime,
    DeviceToken,
    DoctorProfile,
    DoctorNote,
    UserClinicalNote,
    DoctorTimeSlot,
    DoctorBlockedTime,
    Prescription,
    FollowUp,
    EmailOTP,
    GuidanceResource,
    MeditationSession,
    MindCareBooster,
    MindCareBoosterGameAttempt,
    MusicTrack,
    MyJournal,
    Reminder,
    SessionRating,
    DoctorRating,
    SupportGroup,
    SupportGroupMembership,
    UpcomingSession,
    UserActivity,
    ContentInteraction,
    SupportGroupActivity,
    UserFeedback,
    UserProfile,
    WellnessTask,
)
from rest_framework_simplejwt.serializers import TokenObtainPairSerializer


class RegisterSerializer(serializers.ModelSerializer):
    password = serializers.CharField(write_only=True, min_length=6)
    full_name = serializers.CharField(required=False, allow_blank=True)
    nickname = serializers.CharField(required=False, allow_blank=True)
    phone = serializers.CharField(required=False, allow_blank=True)
    age = serializers.IntegerField(required=False, allow_null=True, min_value=0)
    gender = serializers.CharField(required=False, allow_blank=True)
    otp_token = serializers.CharField(write_only=True)

    class Meta:
        model = User
        fields = (
            "username",
            "email",
            "password",
            "full_name",
            "nickname",
            "phone",
            "age",
            "gender",
            "otp_token",
        )

    def validate_username(self, value: str) -> str:
        normalized = value.strip()
        if not normalized:
            raise serializers.ValidationError("Username cannot be blank")
        if not normalized.isalnum():
            raise serializers.ValidationError("Username must be letters and numbers only")
        normalized = normalized.lower()
        if User.objects.filter(username=normalized).exists():
            raise serializers.ValidationError("Username already exists")
        return normalized

    def validate_email(self, value: str) -> str:
        normalized = value.strip().lower()
        if User.objects.filter(email__iexact=normalized).exists():
            raise serializers.ValidationError("Email already in use")
        return normalized

    def validate(self, attrs):
        attrs = super().validate(attrs)
        email = attrs.get("email")
        token = attrs.get("otp_token")
        if not email:
            raise serializers.ValidationError({"email": "Email is required for registration."})

        otp = (
            EmailOTP.objects.filter(token=token, purpose=EmailOTP.PURPOSE_REGISTRATION, email__iexact=email)
            .order_by("-created_at")
            .first()
        )
        if not otp or not otp.is_verified or otp.is_expired:
            raise serializers.ValidationError({"otp_token": "The provided OTP token is invalid or expired."})

        self.context["otp_instance"] = otp
        return attrs

    def create(self, validated_data):
        otp_instance: EmailOTP = self.context["otp_instance"]

        profile_fields = {
            "full_name": validated_data.pop("full_name", ""),
            "nickname": validated_data.pop("nickname", ""),
            "phone": validated_data.pop("phone", ""),
            "age": validated_data.pop("age", None),
            "gender": validated_data.pop("gender", ""),
        }
        validated_data.pop("otp_token", None)
        normalized_email = validated_data.get("email")
        if normalized_email:
            normalized_email = normalized_email.strip().lower()

        # Parse full_name into first_name and last_name
        full_name = profile_fields.get("full_name", "").strip()
        first_name = ""
        last_name = ""
        
        if full_name:
            name_parts = full_name.split(maxsplit=1)
            if len(name_parts) >= 1:
                first_name = name_parts[0]
            if len(name_parts) >= 2:
                last_name = name_parts[1]

        user = User.objects.create_user(
            username=validated_data["username"],
            email=normalized_email,
            password=validated_data["password"],
            first_name=first_name,
            last_name=last_name,
        )
        profile, _ = UserProfile.objects.get_or_create(user=user)
        for attr, value in profile_fields.items():
            if value not in (None, "", []):
                setattr(profile, attr, value)
        profile.save()

        # Instead of deleting the OTP record, mark it as used so we keep an audit trail.
        # This helps debugging and analytics (when OTPs were used) while preventing reuse.
        try:
            otp_instance. mark_used()
        except Exception:
            # Fallback to delete if mark_used fails for any reason
            otp_instance.delete()
        return user


class CounsellorRegisterSerializer(serializers.ModelSerializer):
    """Serializer for counsellor registration without OTP verification."""
    password = serializers.CharField(write_only=True, min_length=6)
    full_name = serializers.CharField(required=False, allow_blank=True, max_length=200)
    phone = serializers.CharField(required=False, allow_blank=True, max_length=30)
    specialization = serializers.CharField(required=False, allow_blank=True, max_length=200)
    experience_years = serializers.IntegerField(required=False, allow_null=True, min_value=0, max_value=99, default=0)
    languages = serializers.ListField(
        child=serializers.CharField(max_length=50),
        required=False,
        allow_empty=True,
        default=list
    )
    bio = serializers.CharField(required=False, allow_blank=True, max_length=2000)

    class Meta:
        model = User
        fields = (
            "username",
            "email",
            "password",
            "full_name",
            "phone",
            "specialization",
            "experience_years",
            "languages",
            "bio",
        )

    def validate_username(self, value: str) -> str:
        normalized = value.strip()
        if not normalized:
            raise serializers.ValidationError("Username cannot be blank")
        if not normalized.replace('_', '').isalnum():
            raise serializers.ValidationError("Username must be letters, numbers, and underscores only")
        normalized = normalized.lower()
        if User.objects.filter(username=normalized).exists():
            raise serializers.ValidationError("Username already exists")
        return normalized

    def validate_email(self, value: str) -> str:
        if not value:
            raise serializers.ValidationError("Email is required")
        normalized = value.strip().lower()
        if not normalized:
            raise serializers.ValidationError("Email cannot be blank")
        # Basic email format validation
        if '@' not in normalized or '.' not in normalized.split('@')[1]:
            raise serializers.ValidationError("Please enter a valid email address (e.g., user@example.com)")
        if User.objects.filter(email__iexact=normalized).exists():
            raise serializers.ValidationError("This email is already registered. Please use a different email.")
        return normalized
    
    def validate_phone(self, value: str) -> str:
        """Validate phone number - only digits allowed, exactly 10 digits."""
        if not value or value.strip() == "":
            return ""  # Phone is optional
        
        cleaned = value.strip()
        
        # Check if all characters are digits
        if not cleaned.isdigit():
            raise serializers.ValidationError(
                "Phone number can only contain numbers. "
                f"Invalid characters found in: {value}"
            )
        
        # Check exact length (must be exactly 10 digits)
        if len(cleaned) != 10:
            raise serializers.ValidationError(
                f"Phone number must be exactly 10 digits. You entered {len(cleaned)} digit(s)."
            )
        
        return cleaned
    
    def validate_full_name(self, value: str) -> str:
        """Validate full name - only letters and spaces allowed."""
        if not value or value.strip() == "":
            return ""  # Full name is optional
        
        cleaned = value.strip()
        
        # Check length
        if len(cleaned) < 2:
            raise serializers.ValidationError("Full name must be at least 2 characters long.")
        
        if len(cleaned) > 200:
            raise serializers.ValidationError(f"Full name is too long. Maximum 200 characters allowed. You entered {len(cleaned)} characters.")
        
        # Check for valid characters (only letters and spaces)
        import re
        if not re.match(r"^[a-zA-Z\s]+$", cleaned):
            raise serializers.ValidationError(
                "Full name can only contain letters and spaces. "
                f"Invalid characters found in: {value}"
            )
        
        return cleaned
    
    def validate_specialization(self, value: str) -> str:
        """Validate specialization field - only alphabets (letters) allowed."""
        if not value or value.strip() == "":
            return ""  # Specialization is optional
        
        cleaned = value.strip()
        
        if len(cleaned) > 200:
            raise serializers.ValidationError(
                f"Specialization is too long. Maximum 200 characters allowed. You entered {len(cleaned)} characters."
            )
        
        # Check for valid characters (only letters)
        import re
        if not re.match(r"^[a-zA-Z]+$", cleaned):
            raise serializers.ValidationError(
                "Specialization can only contain letters (alphabets). "
                f"Invalid characters found in: {value}"
            )
        
        return cleaned
    
    def validate_bio(self, value: str) -> str:
        """Validate bio field."""
        if not value or value.strip() == "":
            return ""  # Bio is optional
        
        cleaned = value.strip()
        
        if len(cleaned) > 2000:
            raise serializers.ValidationError(
                f"Bio is too long. Maximum 2000 characters allowed. You entered {len(cleaned)} characters."
            )
        
        return cleaned
    
    def validate_experience_years(self, value: int) -> int:
        """Validate experience years - only two digits (0-99) allowed."""
        if value is None:
            return 0
        
        if value < 0:
            raise serializers.ValidationError("Experience years cannot be negative.")
        
        if value > 99:
            raise serializers.ValidationError("Experience years cannot exceed 99. Please enter a value between 0-99.")
        
        return value

    def validate(self, attrs):
        attrs = super().validate(attrs)
        email = attrs.get("email")
        
        if not email:
            raise serializers.ValidationError({"email": "Email is required for registration."})
        
        return attrs

    def create(self, validated_data):
        # Extract counsellor-specific fields
        counsellor_fields = {
            "specialization": validated_data.pop("specialization", ""),
            "experience_years": validated_data.pop("experience_years", 0),
            "languages": validated_data.pop("languages", []),
            "bio": validated_data.pop("bio", ""),
        }
        
        # Extract user profile fields
        full_name = validated_data.pop("full_name", "").strip()
        phone = validated_data.pop("phone", "")
        
        normalized_email = validated_data.get("email")
        if normalized_email:
            normalized_email = normalized_email.strip().lower()

        # Parse full_name into first_name and last_name
        first_name = ""
        last_name = ""
        if full_name:
            name_parts = full_name.split(maxsplit=1)
            if len(name_parts) >= 1:
                first_name = name_parts[0]
            if len(name_parts) >= 2:
                last_name = name_parts[1]

        # Create user with active status - new counsellors can login immediately
        # Password is automatically hashed by create_user()
        user = User.objects.create_user(
            username=validated_data["username"],
            email=normalized_email,
            password=validated_data["password"],
            first_name=first_name,
            last_name=last_name,
            is_active=True,  # Counsellors are active by default - can login immediately after creation
        )

        # Create counsellor profile - required for counsellor app access
        # The counsellor app verifies access by checking for CounsellorProfile existence
        counsellor_profile = CounsellorProfile.objects.create(
            user=user,
            specialization=counsellor_fields.get("specialization", ""),
            experience_years=counsellor_fields.get("experience_years", 0),
            languages=counsellor_fields.get("languages", []),
            bio=counsellor_fields.get("bio", ""),
            phone=phone,  # Store phone in profile
            rating=0.0,
            is_available=True,  # Available by default - ready to accept sessions
        )

        # Note: Counsellors are employees and do NOT get UserProfile entries
        # Only regular users (clients) have UserProfile entries

        # Create CounsellorSignup record to track the signup (non-critical, optimized for speed)
        # For admin-created counsellors, this is optional and won't block the response
        try:
            request = self.context.get('request')
            # Fast IP extraction - avoid any potential delays
            ip_address = None
            user_agent = ''
            if request:
                # Direct access to avoid any processing delays
                ip_address = request.META.get('REMOTE_ADDR')
                if not ip_address:
                    forwarded = request.META.get('HTTP_X_FORWARDED_FOR', '')
                    if forwarded:
                        ip_address = forwarded.split(',')[0].strip() or None
                user_agent = request.META.get('HTTP_USER_AGENT', '')[:500]  # Limit length
            
            # Create signup record - this is fast and won't significantly impact response time
            CounsellorSignup.objects.create(
                email=normalized_email,
                username=validated_data["username"],
                full_name=full_name,
                phone=phone,
                specialization=counsellor_fields.get("specialization", ""),
                experience_years=counsellor_fields.get("experience_years", 0),
                languages=counsellor_fields.get("languages", []),
                bio=counsellor_fields.get("bio", ""),
                user=user,
                is_completed=True,
                completed_at=timezone.now(),
                ip_address=ip_address,
                user_agent=user_agent,
            )
        except Exception as signup_error:
            # Log but don't fail registration if signup tracking fails
            # This is non-critical and should not block counsellor creation
            import logging
            logger = logging.getLogger(__name__)
            logger.warning("Failed to create CounsellorSignup record (non-critical): %s", str(signup_error))

        return user


class DoctorRegisterSerializer(serializers.ModelSerializer):
    """Serializer for doctor registration without OTP verification. Admin only."""
    password = serializers.CharField(write_only=True, min_length=6)
    full_name = serializers.CharField(required=False, allow_blank=True, max_length=200)
    phone = serializers.CharField(required=False, allow_blank=True, max_length=30)
    specialization = serializers.CharField(required=False, allow_blank=True, max_length=200)
    experience_years = serializers.IntegerField(required=False, allow_null=True, min_value=0, max_value=100, default=0)
    license_number = serializers.CharField(required=False, allow_blank=True, max_length=100)
    languages = serializers.ListField(
        child=serializers.CharField(max_length=50),
        required=False,
        allow_empty=True,
        default=list
    )
    bio = serializers.CharField(required=False, allow_blank=True, max_length=2000)

    class Meta:
        model = User
        fields = (
            "username",
            "email",
            "password",
            "full_name",
            "phone",
            "specialization",
            "experience_years",
            "license_number",
            "languages",
            "bio",
        )

    def validate_username(self, value: str) -> str:
        normalized = value.strip()
        if not normalized:
            raise serializers.ValidationError("Username cannot be blank")
        if not normalized.replace('_', '').isalnum():
            raise serializers.ValidationError("Username must be letters, numbers, and underscores only")
        normalized = normalized.lower()
        if User.objects.filter(username=normalized).exists():
            raise serializers.ValidationError("Username already exists")
        return normalized

    def validate_email(self, value: str) -> str:
        if not value:
            raise serializers.ValidationError("Email is required")
        normalized = value.strip().lower()
        if not normalized:
            raise serializers.ValidationError("Email cannot be blank")
        if '@' not in normalized or '.' not in normalized.split('@')[1]:
            raise serializers.ValidationError("Please enter a valid email address (e.g., user@example.com)")
        if User.objects.filter(email__iexact=normalized).exists():
            raise serializers.ValidationError("This email is already registered. Please use a different email.")
        return normalized
    
    def validate_phone(self, value: str) -> str:
        """Validate phone number - only digits allowed, optional + at start."""
        if not value or value.strip() == "":
            return ""
        cleaned = value.strip().replace('-', '').replace(' ', '').replace('(', '').replace(')', '').replace('.', '')
        if cleaned.startswith('+'):
            cleaned = cleaned[1:]
        if not cleaned.isdigit():
            raise serializers.ValidationError(
                "Phone number can only contain numbers and optional '+' at the start. "
                f"Invalid characters found in: {value}"
            )
        if len(cleaned) < 6:
            raise serializers.ValidationError(
                f"Phone number must contain at least 6 digits. You entered {len(cleaned)} digit(s)."
            )
        if len(value) > 30:
            raise serializers.ValidationError(
                f"Phone number is too long. Maximum 30 characters allowed."
            )
        return value.strip()
    
    def validate_full_name(self, value: str) -> str:
        """Validate full name - letters, spaces, hyphens, and apostrophes only."""
        if not value or value.strip() == "":
            return ""
        cleaned = value.strip()
        if len(cleaned) < 2:
            raise serializers.ValidationError("Full name must be at least 2 characters long.")
        if len(cleaned) > 200:
            raise serializers.ValidationError(f"Full name is too long. Maximum 200 characters allowed.")
        import re
        if not re.match(r"^[a-zA-Z\s\-'\.]+$", cleaned):
            raise serializers.ValidationError(
                "Full name can only contain letters, spaces, hyphens (-), apostrophes ('), and periods (.). "
                f"Invalid characters found in: {value}"
            )
        return cleaned
    
    def validate_specialization(self, value: str) -> str:
        """Validate specialization field."""
        if not value or value.strip() == "":
            return ""
        cleaned = value.strip()
        if len(cleaned) > 200:
            raise serializers.ValidationError(
                f"Specialization is too long. Maximum 200 characters allowed."
            )
        return cleaned
    
    def validate_license_number(self, value: str) -> str:
        """Validate license number field."""
        if not value or value.strip() == "":
            return ""
        cleaned = value.strip()
        if len(cleaned) > 100:
            raise serializers.ValidationError(
                f"License number is too long. Maximum 100 characters allowed."
            )
        return cleaned
    
    def validate_bio(self, value: str) -> str:
        """Validate bio field."""
        if not value or value.strip() == "":
            return ""
        cleaned = value.strip()
        if len(cleaned) > 2000:
            raise serializers.ValidationError(
                f"Bio is too long. Maximum 2000 characters allowed."
            )
        return cleaned
    
    def validate_experience_years(self, value: int) -> int:
        """Validate experience years."""
        if value is None:
            return 0
        if value < 0:
            raise serializers.ValidationError("Experience years cannot be negative.")
        if value > 100:
            raise serializers.ValidationError("Experience years cannot exceed 100.")
        return value

    def validate(self, attrs):
        attrs = super().validate(attrs)
        email = attrs.get("email")
        if not email:
            raise serializers.ValidationError({"email": "Email is required for registration."})
        return attrs

    def to_representation(self, instance):
        """Convert DoctorProfile instance to serialized representation."""
        # If instance is a DoctorProfile, extract user data
        if hasattr(instance, 'user'):
            # Instance is a DoctorProfile
            user = instance.user
            return {
                "id": instance.id,
                "username": user.username,
                "email": user.email,
                "full_name": user.get_full_name() or "",
                "phone": "",  # Phone is not stored in DoctorProfile
                "specialization": instance.specialization,
                "experience_years": instance.experience_years,
                "license_number": instance.license_number,
                "languages": instance.languages,
                "bio": instance.bio,
            }
        else:
            # Instance is a User (shouldn't happen, but handle it)
            return {
                "id": instance.id,
                "username": instance.username,
                "email": instance.email,
                "full_name": instance.get_full_name() or "",
                "phone": "",
                "specialization": "",
                "experience_years": 0,
                "license_number": "",
                "languages": [],
                "bio": "",
            }

    def create(self, validated_data):
        # Extract doctor-specific fields
        doctor_fields = {
            "specialization": validated_data.pop("specialization", ""),
            "experience_years": validated_data.pop("experience_years", 0),
            "license_number": validated_data.pop("license_number", ""),
            "languages": validated_data.pop("languages", []),
            "bio": validated_data.pop("bio", ""),
        }
        
        # Extract user profile fields
        full_name = validated_data.pop("full_name", "").strip()
        phone = validated_data.pop("phone", "")
        
        normalized_email = validated_data.get("email")
        if normalized_email:
            normalized_email = normalized_email.strip().lower()

        # Parse full_name into first_name and last_name
        first_name = ""
        last_name = ""
        if full_name:
            name_parts = full_name.split(maxsplit=1)
            if len(name_parts) >= 1:
                first_name = name_parts[0]
            if len(name_parts) >= 2:
                last_name = name_parts[1]

        # Create user with active status - new doctors can login immediately
        user = User.objects.create_user(
            username=validated_data["username"],
            email=normalized_email,
            password=validated_data["password"],
            first_name=first_name,
            last_name=last_name,
            is_active=True,  # Doctors are active by default - can login immediately after creation
        )

        # Create doctor profile - required for doctor app access
        doctor_profile = DoctorProfile.objects.create(
            user=user,
            specialization=doctor_fields.get("specialization", ""),
            experience_years=doctor_fields.get("experience_years", 0),
            license_number=doctor_fields.get("license_number", ""),
            languages=doctor_fields.get("languages", []),
            bio=doctor_fields.get("bio", ""),
            rating=0.0,
            is_available=True,  # Available by default - ready to accept consultations
        )

        # Note: Doctors are employees and do NOT get UserProfile entries
        # Only regular users (clients) have UserProfile entries

        return doctor_profile


class UserProfileSerializer(serializers.ModelSerializer):
    username = serializers.CharField(source="user.username", read_only=True)
    email = serializers.CharField(source="user.email", read_only=True)
    first_name = serializers.CharField(source="user.first_name", read_only=True)
    last_name = serializers.CharField(source="user.last_name", read_only=True)
    last_login = serializers.DateTimeField(source="user.last_login", read_only=True)

    class Meta:
        model = UserProfile
        fields = (
            "id",
            "username",
            "email",
            "first_name",
            "last_name",
            "full_name",
            "nickname",
            "phone",
            "age",
            "gender",
            "profile_photo",
            "wallet_minutes",
            "last_mood",
            "last_mood_updated",
            "mood_updates_count",
            "mood_updates_date",
            "timezone",
            "notifications_enabled",
            "prefers_dark_mode",
            "language",
            "last_login",
            "created_at",
            "updated_at",
        )
        read_only_fields = (
            "id",
            "wallet_minutes",
            "last_mood",
            "last_mood_updated",
            "mood_updates_count",
            "mood_updates_date",
            "last_login",
            "created_at",
            "updated_at",
        )


class UserSettingsSerializer(serializers.ModelSerializer):
    email = serializers.EmailField(source="user.email", read_only=True, allow_blank=True, required=False)
    
    class Meta:
        model = UserProfile
        fields = (
            "full_name",
            "nickname",
            "phone",
            "age",
            "gender",
            "email",
            "timezone",
            "notifications_enabled",
            "prefers_dark_mode",
            "language",
        )


class MoodUpdateSerializer(serializers.Serializer):
    value = serializers.DecimalField(
        max_digits=3,
        decimal_places=1,
        min_value=1,
        max_value=5,
        help_text="Mood value from 1.0 to 5.0 with half-point precision (e.g., 1.5, 2.5, 3.5)"
    )
    timezone = serializers.CharField(required=False, allow_blank=True, allow_null=True)


class WalletRechargeSerializer(serializers.Serializer):
    minutes = serializers.IntegerField(min_value=1, max_value=600)


class WalletUsageSerializer(serializers.Serializer):
    SERVICE_CHOICES = (
        ("call", "Call"),
        ("chat", "Chat"),
    )

    service = serializers.ChoiceField(choices=SERVICE_CHOICES)
    minutes = serializers.IntegerField(min_value=1, max_value=240)

class WellnessTaskSerializer(serializers.ModelSerializer):
    class Meta:
        model = WellnessTask
        fields = (
            "id",
            "title",
            "category",
            "is_completed",
            "order",
            "created_at",
            "updated_at",
        )
        read_only_fields = ("id", "created_at", "updated_at")


class MyJournalSerializer(serializers.ModelSerializer):
    formatted_date = serializers.SerializerMethodField()

    class Meta:
        model = MyJournal
        fields = (
            "id",
            "username",
            "entry",
            "emoji",
            "date",
            "write_something",
            "created_at",
            "updated_at",
            "formatted_date",
        )
        read_only_fields = ("id", "username", "created_at", "updated_at", "formatted_date")

    def get_formatted_date(self, obj: MyJournal) -> str:
        local_dt = timezone.localtime(obj.created_at)
        return local_dt.strftime("%d %b %Y • %I:%M %p")


class SupportGroupSerializer(serializers.ModelSerializer):
    is_joined = serializers.SerializerMethodField()

    class Meta:
        model = SupportGroup
        fields = ("slug", "name", "description", "icon", "is_joined", "discord_link", "telegram_link", "whatsapp_link", "instagram_link")

    def get_is_joined(self, obj: SupportGroup) -> bool:
        request = self.context.get("request")
        if request is None or not request.user.is_authenticated:
            return False
        return SupportGroupMembership.objects.filter(user=request.user, group=obj).exists()


class AdminSupportGroupSerializer(serializers.ModelSerializer):
    """Serializer for admin support group management with membership count."""
    membership_count = serializers.SerializerMethodField()
    id = serializers.IntegerField(read_only=True)
    created_at = serializers.DateTimeField(read_only=True)

    class Meta:
        model = SupportGroup
        fields = (
            "id",
            "slug",
            "name",
            "description",
            "icon",
            "discord_link",
            "telegram_link",
            "whatsapp_link",
            "instagram_link",
            "membership_count",
            "created_at",
        )

    def get_membership_count(self, obj: SupportGroup) -> int:
        """Return the number of users who joined this group."""
        return SupportGroupMembership.objects.filter(group=obj).count()


class SupportGroupJoinSerializer(serializers.Serializer):
    slug = serializers.SlugField(max_length=80)
    action = serializers.ChoiceField(choices=("join", "leave"))


class UpcomingSessionSerializer(serializers.ModelSerializer):
    duration_seconds = serializers.IntegerField(read_only=True)
    duration_minutes = serializers.IntegerField(read_only=True)
    user_id = serializers.IntegerField(source="user.id", read_only=True)
    user_username = serializers.CharField(source="user.username", read_only=True)
    counsellor_id = serializers.IntegerField(source="counsellor.id", read_only=True, allow_null=True)
    counsellor_username = serializers.CharField(source="counsellor.username", read_only=True, allow_null=True)
    doctor_id = serializers.IntegerField(source="doctor.id", read_only=True, allow_null=True)
    doctor_username = serializers.CharField(source="doctor.username", read_only=True, allow_null=True)
    counsellor_name = serializers.CharField(max_length=160, required=False, allow_blank=True)
    
    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        # Set doctor queryset to only include users with DoctorProfile
        from django.contrib.auth.models import User
        if 'doctor' in self.fields and hasattr(self.fields['doctor'], 'queryset'):
            self.fields['doctor'].queryset = User.objects.filter(doctorprofile__isnull=False)
        # Make doctor field optional
        if 'doctor' in self.fields:
            self.fields['doctor'].required = False
            self.fields['doctor'].allow_null = True
    
    def validate_start_time(self, value):
        """Ensure start_time is timezone-aware."""
        from django.utils import timezone
        if value and not timezone.is_aware(value):
            # If naive datetime is provided, assume it's in the server's timezone
            value = timezone.make_aware(value, timezone.get_current_timezone())
        return value
    
    def validate_doctor(self, value):
        """Validate that doctor has a DoctorProfile."""
        if value is None:
            return value
        # If value is an integer (ID), fetch the User object
        if isinstance(value, int):
            from django.contrib.auth.models import User
            try:
                value = User.objects.select_related('doctorprofile').get(id=value)
            except User.DoesNotExist:
                from rest_framework.exceptions import ValidationError
                raise ValidationError("Doctor not found.")
        # Now validate that it has a DoctorProfile
        if not hasattr(value, 'doctorprofile') or not value.doctorprofile:
            from rest_framework.exceptions import ValidationError
            raise ValidationError("Selected user is not a doctor.")
        return value
    
    def validate(self, attrs):
        """Validate that counsellor_name is provided or set default based on doctor/counsellor."""
        from django.contrib.auth.models import User
        
        # Get counsellor_name from attrs or use empty string
        counsellor_name = attrs.get('counsellor_name', '').strip() if attrs.get('counsellor_name') else ''
        
        # If doctor is provided but counsellor_name is empty, use doctor's name
        if not counsellor_name and 'doctor' in attrs and attrs.get('doctor'):
            doctor = attrs['doctor']
            # Doctor should already be a User object at this point (after validate_doctor)
            if doctor and isinstance(doctor, User):
                if hasattr(doctor, 'doctorprofile') and doctor.doctorprofile:
                    counsellor_name = doctor.doctorprofile.full_name or doctor.username
                else:
                    counsellor_name = doctor.username
        # If counsellor is provided but counsellor_name is empty, use counsellor's name
        elif not counsellor_name and 'counsellor' in attrs and attrs.get('counsellor'):
            counsellor = attrs['counsellor']
            # Counsellor should already be a User object
            if counsellor and isinstance(counsellor, User):
                if hasattr(counsellor, 'counsellorprofile') and counsellor.counsellorprofile:
                    counsellor_name = counsellor.counsellorprofile.full_name or counsellor.username
                else:
                    counsellor_name = counsellor.username
        # Ensure counsellor_name is never empty
        if not counsellor_name:
            counsellor_name = 'Doctor'  # Default fallback
        
        attrs['counsellor_name'] = counsellor_name
        return attrs
    
    class Meta:
        model = UpcomingSession
        fields = (
            "id",
            "user",
            "user_id",
            "user_username",
            "title",
            "session_type",
            "start_time",
            "counsellor",
            "counsellor_id",
            "counsellor_username",
            "counsellor_name",
            "doctor",
            "doctor_id",
            "doctor_username",
            "notes",
            "is_confirmed",
            "actual_start_time",
            "actual_end_time",
            "session_status",
            "is_attended",
            "risk_level",
            "manual_flag",
            "duration_seconds",
            "duration_minutes",
            "created_at",
            "updated_at",
        )
        read_only_fields = ("id", "user", "created_at", "updated_at", "duration_seconds", "duration_minutes", "is_attended")


class ChatSerializer(serializers.ModelSerializer):
    user_username = serializers.CharField(source="user.username", read_only=True)
    user_name = serializers.SerializerMethodField()
    counsellor_username = serializers.CharField(source="counsellor.username", read_only=True, allow_null=True)
    counsellor_name = serializers.SerializerMethodField()
    doctor_username = serializers.CharField(source="doctor.username", read_only=True, allow_null=True)
    doctor_name = serializers.SerializerMethodField()
    current_duration_minutes = serializers.IntegerField(read_only=True)
    current_estimated_cost = serializers.FloatField(read_only=True)

    class Meta:
        model = Chat
        fields = (
            "id",
            "user",
            "user_username",
            "user_name",
            "counsellor",
            "counsellor_username",
            "counsellor_name",
            "doctor",
            "doctor_username",
            "doctor_name",
            "status",
            "initial_message",
            "created_at",
            "started_at",
            "ended_at",
            "updated_at",
            "billed_amount",
            "duration_minutes",
            "is_billed",
            "billing_processed_at",
            "current_duration_minutes",
            "current_estimated_cost",
        )
        read_only_fields = (
            "id", "user", "counsellor", "doctor", "started_at", "ended_at", "created_at", "updated_at",
            "billed_amount", "duration_minutes", "is_billed", "billing_processed_at",
            "current_duration_minutes", "current_estimated_cost"
        )

    def get_user_name(self, obj):
        try:
            if hasattr(obj.user, "profile") and obj.user.profile:
                return obj.user.profile.full_name or obj.user.username
        except Exception:
            # UserProfile doesn't exist, fall back to username
            pass
        return obj.user.username

    def get_counsellor_name(self, obj):
        if obj.counsellor:
            try:
                if hasattr(obj.counsellor, "counsellorprofile") and obj.counsellor.counsellorprofile:
                    return obj.counsellor.get_full_name() or obj.counsellor.username
            except Exception:
                # CounsellorProfile doesn't exist, fall back to username
                pass
            return obj.counsellor.username
        return None

    def get_doctor_name(self, obj):
        if obj.doctor:
            try:
                if hasattr(obj.doctor, "doctorprofile") and obj.doctor.doctorprofile:
                    return obj.doctor.get_full_name() or obj.doctor.username
            except Exception:
                # DoctorProfile doesn't exist, fall back to username
                pass
            return obj.doctor.username
        return None


class ChatCreateSerializer(serializers.Serializer):
    initial_message = serializers.CharField(required=False, allow_blank=True)


class ChatMessageSerializer(serializers.ModelSerializer):
    sender_username = serializers.CharField(source="sender.username", read_only=True)
    sender_name = serializers.SerializerMethodField()
    is_user = serializers.SerializerMethodField()

    class Meta:
        model = ChatMessage
        fields = (
            "id",
            "chat",
            "sender",
            "sender_username",
            "sender_name",
            "text",
            "is_user",
            "created_at",
        )
        read_only_fields = ("id", "sender", "created_at")

    def get_sender_name(self, obj):
        try:
            if hasattr(obj.sender, "profile") and obj.sender.profile:
                return obj.sender.profile.full_name or obj.sender.username
        except Exception:
            # UserProfile doesn't exist, fall back to username
            pass
        return obj.sender.username

    def get_is_user(self, obj):
        # Message is from user if sender is the chat's user (not the counsellor)
        return obj.sender == obj.chat.user


class ChatMessageCreateSerializer(serializers.Serializer):
    text = serializers.CharField(required=True, allow_blank=False)


class SendOTPSerializer(serializers.Serializer):
    """Serializer for sending registration OTP."""
    email = serializers.EmailField()

    def validate_email(self, value):
        normalized = value.strip().lower()
        if User.objects.filter(email__iexact=normalized).exists():
            raise serializers.ValidationError("Email is already associated with an account.")
        return normalized


class VerifyOTPSerializer(serializers.Serializer):
    """Serializer for verifying registration OTP."""
    email = serializers.EmailField()
    code = serializers.CharField(min_length=6, max_length=6)

    def validate(self, attrs):
        email = attrs["email"].strip().lower()
        code = attrs["code"].strip()
        qs = EmailOTP.objects.filter(email__iexact=email, purpose=EmailOTP.PURPOSE_REGISTRATION).order_by("-created_at")
        otp = qs.first()
        if not otp:
            raise serializers.ValidationError({"email": "No OTP request found for this email."})
        if otp.is_expired:
            raise serializers.ValidationError({"code": "OTP has expired. Please request a new one."})
        if otp.attempts >= 5:
            raise serializers.ValidationError({"code": "Too many attempts. Please request a new OTP."})
        if otp.code != code:
            otp.attempts += 1
            otp.save(update_fields=["attempts"])
            raise serializers.ValidationError({"code": "Incorrect OTP code."})

        attrs["otp"] = otp
        return attrs


class PasswordResetSendOTPSerializer(serializers.Serializer):
    """Serializer for sending password reset OTP."""
    email = serializers.EmailField()

    def validate_email(self, value):
        return value.strip().lower()


class PasswordResetVerifyOTPSerializer(serializers.Serializer):
    """Serializer for verifying password reset OTP."""
    email = serializers.EmailField()
    code = serializers.CharField(min_length=6, max_length=6)

    def validate(self, attrs):
        email = attrs["email"].strip().lower()
        code = attrs["code"].strip()
        qs = EmailOTP.objects.filter(
            email__iexact=email, 
            purpose=EmailOTP.PURPOSE_PASSWORD_RESET
        ).order_by("-created_at")
        otp = qs.first()
        if not otp:
            raise serializers.ValidationError({"email": "No password reset OTP request found for this email."})
        if otp.is_expired:
            raise serializers.ValidationError({"code": "OTP has expired. Please request a new one."})
        if otp.attempts >= 5:
            raise serializers.ValidationError({"code": "Too many attempts. Please request a new OTP."})
        if otp.code != code:
            otp.attempts += 1
            otp.save(update_fields=["attempts"])
            raise serializers.ValidationError({"code": "Incorrect OTP code."})

        attrs["otp"] = otp
        return attrs


class EmailOTPSerializer(serializers.ModelSerializer):
    """Serializer for EmailOTP model."""
    is_expired = serializers.SerializerMethodField()
    formatted_created_at = serializers.SerializerMethodField()
    formatted_expires_at = serializers.SerializerMethodField()
    formatted_verified_at = serializers.SerializerMethodField()
    formatted_used_at = serializers.SerializerMethodField()

    class Meta:
        model = EmailOTP
        fields = (
            "id",
            "email",
            "code",
            "purpose",
            "token",
            "is_verified",
            "is_expired",
            "attempts",
            "expires_at",
            "created_at",
            "verified_at",
            "is_used",
            "used_at",
            "formatted_created_at",
            "formatted_expires_at",
            "formatted_verified_at",
            "formatted_used_at",
        )
        read_only_fields = (
            "id",
            "created_at",
            "verified_at",
            "used_at",
            "is_expired",
            "formatted_created_at",
            "formatted_expires_at",
            "formatted_verified_at",
            "formatted_used_at",
        )

    def get_is_expired(self, obj: EmailOTP) -> bool:
        """Check if OTP is expired."""
        return obj.is_expired

    def get_formatted_created_at(self, obj: EmailOTP) -> str:
        """Format created_at timestamp."""
        if obj.created_at:
            local_dt = timezone.localtime(obj.created_at)
            return local_dt.strftime("%d %b %Y • %I:%M %p")
        return ""

    def get_formatted_expires_at(self, obj: EmailOTP) -> str:
        """Format expires_at timestamp."""
        if obj.expires_at:
            local_dt = timezone.localtime(obj.expires_at)
            return local_dt.strftime("%d %b %Y • %I:%M %p")
        return ""

    def get_formatted_verified_at(self, obj: EmailOTP) -> str:
        """Format verified_at timestamp."""
        if obj.verified_at:
            local_dt = timezone.localtime(obj.verified_at)
            return local_dt.strftime("%d %b %Y • %I:%M %p")
        return ""

    def get_formatted_used_at(self, obj: EmailOTP) -> str:
        """Format used_at timestamp."""
        if obj.used_at:
            local_dt = timezone.localtime(obj.used_at)
            return local_dt.strftime("%d %b %Y • %I:%M %p")
        return ""


class EmailOrUsernameTokenObtainPairSerializer(TokenObtainPairSerializer):
    """
    Allow users to authenticate with either their username, email address, or phone number.
    """
    
    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        self._authenticated_user = None

    def validate(self, attrs):
        username = attrs.get(self.username_field)
        user_found = False
        found_user = None
        
        if username:
            candidate = username.strip()
            user_model = get_user_model()
            
            # Check if it's an email (contains @)
            if "@" in candidate:
                try:
                    found_user = user_model.objects.get(email__iexact=candidate)
                    attrs[self.username_field] = found_user.username
                    user_found = True
                except user_model.DoesNotExist:
                    pass  # User not found
            # Check if it's a phone number (contains digits and no @)
            elif "@" not in candidate and any(char.isdigit() for char in candidate):
                # Normalize phone number: remove spaces, dashes, parentheses, dots, keep + and digits
                normalized_input = candidate.replace(' ', '').replace('-', '').replace('(', '').replace(')', '').replace('.', '').replace('_', '').strip()
                
                # Normalize input to just digits (remove + for comparison)
                input_digits = normalized_input.lstrip('+')
                
                # Try phone number matching if input has digits
                phone_matched = False
                if input_digits and input_digits.isdigit():
                    try:
                        # Get all profiles with phone numbers and check if any phone number matches (normalized)
                        # This handles cases where:
                        # - User enters with/without + prefix
                        # - Stored phone has with/without + prefix
                        # - User enters with/without country code
                        # - Different formatting (spaces, dashes, etc.)
                        # Use Q objects to properly filter non-empty phone numbers
                        from django.db.models import Q
                        profiles = UserProfile.objects.select_related('user').filter(
                            Q(phone__isnull=False) & ~Q(phone='')
                        )
                        
                        for profile in profiles:
                            if not profile.phone or not str(profile.phone).strip():
                                continue
                            
                            # Normalize stored phone: remove spaces, dashes, parentheses, dots, underscores
                            stored_phone = str(profile.phone).replace(' ', '').replace('-', '').replace('(', '').replace(')', '').replace('.', '').replace('_', '').strip()
                            stored_digits = stored_phone.lstrip('+')
                            
                            # Skip if stored phone has no digits after normalization
                            if not stored_digits or not stored_digits.isdigit():
                                continue
                            
                            # Check if input matches stored phone (exact match on digits)
                            if input_digits == stored_digits:
                                found_user = profile.user
                                attrs[self.username_field] = profile.user.username
                                phone_matched = True
                                user_found = True
                                break
                            
                            # Also check if stored phone ends with input digits (for cases where user enters without country code)
                            # Only do this if input is at least 10 digits to avoid false matches
                            if len(input_digits) >= 10 and len(stored_digits) >= len(input_digits) and stored_digits.endswith(input_digits):
                                found_user = profile.user
                                attrs[self.username_field] = profile.user.username
                                phone_matched = True
                                user_found = True
                                break
                            
                            # Also check if input ends with stored phone digits (for cases where user enters with extra country code)
                            # Only do this if stored phone is at least 10 digits to avoid false matches
                            if len(stored_digits) >= 10 and len(input_digits) >= len(stored_digits) and input_digits.endswith(stored_digits):
                                found_user = profile.user
                                attrs[self.username_field] = profile.user.username
                                phone_matched = True
                                user_found = True
                                break
                    except Exception as e:
                        # Log the exception for debugging but continue to try username fallback
                        import logging
                        logger = logging.getLogger(__name__)
                        logger.debug(f"Error matching phone number during login: {e}")
                
                # If phone matching didn't work, try username as fallback (in case user entered their username)
                if not phone_matched:
                    try:
                        found_user = user_model.objects.get(username__iexact=candidate)
                        attrs[self.username_field] = found_user.username
                        user_found = True
                    except user_model.DoesNotExist:
                        pass  # User not found
            else:
                # Plain username (no @, no digits) - try username lookup directly
                try:
                    found_user = user_model.objects.get(username__iexact=candidate)
                    attrs[self.username_field] = found_user.username
                    user_found = True
                except user_model.DoesNotExist:
                    pass  # User not found
        
        # If user not found, raise error before password validation
        if not user_found:
            from rest_framework_simplejwt.exceptions import AuthenticationFailed
            raise AuthenticationFailed(
                "No active account found with the given credentials",
                code="no_active_account"
            )
        
        # User found, check password before calling parent validate
        password = attrs.get('password')
        if found_user and password:
            if not found_user.check_password(password):
                # Password is wrong
                from rest_framework_simplejwt.exceptions import AuthenticationFailed
                raise AuthenticationFailed(
                    "Please enter valid password",
                    code="invalid_password"
                )
        
        # Store the authenticated user for role determination
        self._authenticated_user = found_user
        
        # Password is correct, proceed with parent validation for token generation
        data = super().validate(attrs)
        
        # Add role to response based on user profile
        # After super().validate(), self.user should be set, but use found_user as fallback
        user = getattr(self, 'user', None) or self._authenticated_user
        
        if user:
            role = 'user'  # Default role
            
            # Check for doctor profile
            try:
                if hasattr(user, 'doctorprofile'):
                    role = 'doctor'
                elif hasattr(user, 'counsellorprofile'):
                    role = 'counsellor'
                elif user.is_superuser:
                    role = 'admin'
                elif user.is_staff:
                    role = 'admin'
            except Exception:
                # If profile check fails, default to 'user'
                pass
            
            data['role'] = role
        
        return data


class QuickSessionSerializer(serializers.Serializer):
    date = serializers.DateField()
    time = serializers.TimeField()
    title = serializers.CharField(max_length=160, required=False, allow_blank=True)
    notes = serializers.CharField(required=False, allow_blank=True)


class SessionRatingSerializer(serializers.ModelSerializer):
    session_title = serializers.CharField(source="session.title", read_only=True)
    counsellor_name = serializers.SerializerMethodField()
    
    class Meta:
        model = SessionRating
        fields = (
            "id",
            "session",
            "session_title",
            "user",
            "counsellor",
            "counsellor_name",
            "rating",
            "feedback",
            "created_at",
        )
        read_only_fields = ("id", "user", "counsellor", "created_at")
    
    def get_counsellor_name(self, obj):
        if obj.counsellor and hasattr(obj.counsellor, "counsellorprofile"):
            return obj.counsellor.get_full_name() or obj.counsellor.username
        return obj.counsellor.username if obj.counsellor else None


class SessionRatingCreateSerializer(serializers.Serializer):
    session_id = serializers.IntegerField()
    rating = serializers.IntegerField(min_value=1, max_value=5)
    feedback = serializers.CharField(required=False, allow_blank=True)


class DoctorRatingSerializer(serializers.ModelSerializer):
    session_title = serializers.CharField(source="session.title", read_only=True)
    doctor_name = serializers.SerializerMethodField()

    class Meta:
        model = DoctorRating
        fields = (
            "id",
            "session",
            "session_title",
            "user",
            "doctor",
            "doctor_name",
            "rating",
            "feedback",
            "created_at",
        )
        read_only_fields = ("id", "user", "doctor", "created_at")

    def get_doctor_name(self, obj):
        if obj.doctor and hasattr(obj.doctor, "doctorprofile"):
            return obj.doctor.get_full_name() or obj.doctor.username
        return obj.doctor.username if obj.doctor else None


class DoctorRatingCreateSerializer(serializers.Serializer):
    session_id = serializers.IntegerField(required=False)
    rating = serializers.IntegerField(min_value=1, max_value=5)
    feedback = serializers.CharField(required=False, allow_blank=True)


class GuidanceResourceSerializer(serializers.ModelSerializer):
    class Meta:
        model = GuidanceResource
        fields = (
            "id",
            "resource_type",
            "title",
            "subtitle",
            "summary",
            "category",
            "duration",
            "media_url",
            "thumbnail",
            "is_featured",
        )


class MusicTrackSerializer(serializers.ModelSerializer):
    duration = serializers.SerializerMethodField()

    class Meta:
        model = MusicTrack
        fields = (
            "id",
            "username",
            "userid",
            "user",
            "title",
            "description",
            "duration_seconds",
            "duration",
            "audio_url",
            "mood",
            "thumbnail",
        )
        read_only_fields = (
            "id",
            "user",
            "userid",
            "username",
        )

    def get_duration(self, obj: MusicTrack) -> str:
        minutes, seconds = divmod(obj.duration_seconds, 60)
        return f"{minutes:02d}:{seconds:02d}"


class MindCareBoosterSerializer(serializers.ModelSerializer):
    class Meta:
        model = MindCareBooster
        fields = (
            "id",
            "title",
            "subtitle",
            "description",
            "category",
            "icon",
            "action_label",
            "prompt",
            "estimated_seconds",
            "resource_url",
        )


class MindCareBoosterGameAttemptSerializer(serializers.ModelSerializer):
    """Serializer for reading game attempts."""
    class Meta:
        model = MindCareBoosterGameAttempt
        fields = (
            "id",
            "game_type",
            "word",
            "user_answer",
            "is_correct",
            "created_at",
        )
        read_only_fields = ("id", "is_correct", "created_at")


class MindCareBoosterGameAttemptCreateSerializer(serializers.ModelSerializer):
    """Serializer for creating game attempts."""
    class Meta:
        model = MindCareBoosterGameAttempt
        fields = (
            "game_type",
            "word",
            "user_answer",
        )

    def validate_game_type(self, value):
        """Validate game type."""
        valid_types = [
            MindCareBoosterGameAttempt.GAME_TYPE_MISSING_LETTERS,
            MindCareBoosterGameAttempt.GAME_TYPE_UNSCRAMBLE,
        ]
        if value not in valid_types:
            raise serializers.ValidationError(
                f"Game type must be one of: {', '.join(valid_types)}"
            )
        return value


class MeditationSessionSerializer(serializers.ModelSerializer):
    class Meta:
        model = MeditationSession
        fields = (
            "id",
            "title",
            "subtitle",
            "description",
            "category",
            "duration_minutes",
            "difficulty",
            "audio_url",
            "video_url",
            "is_featured",
            "thumbnail",
        )


class BreathingSessionSerializer(serializers.ModelSerializer):
    """Serializer for BreathingSession model."""
    
    class Meta:
        model = BreathingSession
        fields = (
            "id",
            "username",
            "userid",
            "user",
            "inhale_seconds",
            "exhale_seconds",
            "inhale_count",
            "exhale_count",
            "total_duration_seconds",
            "created_at",
            "updated_at",
        )
        read_only_fields = (
            "id",
            "username",
            "userid",
            "user",
            "created_at",
            "updated_at",
        )


class AffirmationSerializer(serializers.ModelSerializer):
    """Serializer for Affirmation model."""
    
    class Meta:
        model = Affirmation
        fields = (
            "id",
            "text",
            "category",
            "is_active",
            "order",
            "created_at",
            "updated_at",
        )
        read_only_fields = (
            "id",
            "created_at",
            "updated_at",
        )


class CounsellorSignupSerializer(serializers.ModelSerializer):
    """Serializer for CounsellorSignup model."""
    user_username = serializers.CharField(source='user.username', read_only=True)
    user_email = serializers.CharField(source='user.email', read_only=True)
    
    class Meta:
        model = CounsellorSignup
        fields = (
            'id',
            'email',
            'username',
            'full_name',
            'phone',
            'specialization',
            'experience_years',
            'languages',
            'bio',
            'user',
            'user_username',
            'user_email',
            'is_completed',
            'created_at',
            'completed_at',
            'ip_address',
            'user_agent',
        )
        read_only_fields = (
            'id',
            'user',
            'is_completed',
            'created_at',
            'completed_at',
            'ip_address',
            'user_agent',
        )


class CounsellorProfileSerializer(serializers.ModelSerializer):
    username = serializers.CharField(source='user.username', read_only=True)
    email = serializers.EmailField(source='user.email', read_only=True)
    full_name = serializers.SerializerMethodField()
    
    class Meta:
        model = CounsellorProfile
        fields = (
            "id",
            "username",
            "email",
            "full_name",
            "specialization",
            "experience_years",
            "languages",
            "rating",
            "is_available",
            "account_status",
            "bio",
            "phone",
            "created_at",
            "updated_at",
        )
        read_only_fields = ("id", "rating", "created_at", "updated_at")
    
    def get_full_name(self, obj):
        # Get full name from user's first_name and last_name
        full_name = f"{obj.user.first_name} {obj.user.last_name}".strip()
        return full_name if full_name else obj.user.username


class CounsellorAppointmentSerializer(serializers.ModelSerializer):
    client_username = serializers.CharField(source='user.username', read_only=True)
    client_name = serializers.SerializerMethodField()
    
    class Meta:
        model = UpcomingSession
        fields = (
            "id",
            "title",
            "session_type",
            "start_time",
            "client_username",
            "client_name",
            "notes",
            "is_confirmed",
            "created_at",
            "updated_at",
        )
    
    def get_client_name(self, obj):
        try:
            if hasattr(obj.user, 'profile') and obj.user.profile:
                full_name = obj.user.profile.full_name
                if full_name:
                    return full_name
        except Exception:
            # UserProfile doesn't exist, fall back to username
            pass
        return obj.user.username


class AssessmentSerializer(serializers.ModelSerializer):
    """Serializer for Assessment model."""
    
    class Meta:
        model = Assessment
        fields = (
            "id",
            "title",
            "description",
            "category",
            "is_active",
            "created_at",
            "updated_at",
        )
        read_only_fields = ("id", "created_at", "updated_at")


class AssessmentSubmissionSerializer(serializers.Serializer):
    """Serializer for assessment submission."""
    
    answers = serializers.JSONField(
        help_text="Dictionary mapping question_id to answer"
    )
    
    def validate_answers(self, value):
        if not isinstance(value, dict):
            raise serializers.ValidationError("Answers must be a dictionary")
        return value


class AssessmentResultSerializer(serializers.ModelSerializer):
    """Serializer for AssessmentResult model."""
    
    assessment_title = serializers.CharField(source='assessment.title', read_only=True)
    
    class Meta:
        model = AssessmentResult
        fields = (
            "id",
            "user",
            "user_name",
            "assessment",
            "assessment_title",
            "answers",
            "total_score",
            "result_category",
            "recommendations",
            "created_at",
        )
        read_only_fields = (
            "id",
            "user",
            "user_name",
            "total_score",
            "result_category",
            "recommendations",
            "created_at",
        )


class CallSerializer(serializers.ModelSerializer):
    """Serializer for Call model."""
    user_username = serializers.CharField(source='user.username', read_only=True)
    counsellor_username = serializers.CharField(source='counsellor.username', read_only=True, allow_null=True)
    doctor_username = serializers.CharField(source='doctor.username', read_only=True, allow_null=True)
    duration_formatted = serializers.CharField(read_only=True)
    
    class Meta:
        model = Call
        fields = (
            'id',
            'user',
            'user_username',
            'counsellor',
            'counsellor_username',
            'doctor',
            'doctor_username',
            'session',
            'call_type',
            'status',
            'scheduled_at',
            'started_at',
            'ended_at',
            'duration_seconds',
            'duration_formatted',
            'notes',
            'created_at',
            'updated_at',
        )
        read_only_fields = (
            'id',
            'started_at',
            'ended_at',
            'duration_seconds',
            'created_at',
            'updated_at',
        )


class CallAcceptSerializer(serializers.Serializer):
    """Serializer for accepting a call."""
    pass  # No fields needed, just updates the call


class CallUpdateSerializer(serializers.ModelSerializer):
    """Serializer for updating call notes."""
    
    class Meta:
        model = Call
        fields = ('notes',)


class CounsellorStatsSerializer(serializers.Serializer):
    total_sessions = serializers.IntegerField()
    today_sessions = serializers.IntegerField()
    upcoming_sessions = serializers.IntegerField()
    completed_sessions = serializers.IntegerField()
    average_rating = serializers.DecimalField(max_digits=3, decimal_places=2)
    total_clients = serializers.IntegerField()
    monthly_earnings = serializers.DecimalField(max_digits=10, decimal_places=2)
    total_earnings = serializers.DecimalField(max_digits=10, decimal_places=2)
    queued_chats = serializers.IntegerField(default=0)


# Activity tracking serializers
class UserActivitySerializer(serializers.ModelSerializer):
    """Serializer for logging user activities."""
    
    class Meta:
        model = UserActivity
        fields = (
            'id',
            'activity_type',
            'screen_name',
            'feature_name',
            'metadata',
            'duration_seconds',
            'created_at',
        )
        read_only_fields = ('id', 'created_at')


class UserActivityCreateSerializer(serializers.Serializer):
    """Serializer for creating user activities."""
    activity_type = serializers.ChoiceField(choices=UserActivity.ACTIVITY_TYPE_CHOICES)
    screen_name = serializers.CharField(max_length=100, required=False, allow_blank=True)
    feature_name = serializers.CharField(max_length=100, required=False, allow_blank=True)
    metadata = serializers.JSONField(required=False, default=dict)
    duration_seconds = serializers.IntegerField(required=False, allow_null=True, min_value=0)


class ContentInteractionSerializer(serializers.ModelSerializer):
    """Serializer for content interactions."""
    
    class Meta:
        model = ContentInteraction
        fields = (
            'id',
            'content_type',
            'content_id',
            'interaction_type',
            'progress_percentage',
            'duration_seconds',
            'metadata',
            'created_at',
        )
        read_only_fields = ('id', 'created_at')


class ContentInteractionCreateSerializer(serializers.Serializer):
    """Serializer for creating content interactions."""
    content_type = serializers.ChoiceField(choices=ContentInteraction.CONTENT_TYPE_CHOICES)
    content_id = serializers.IntegerField(min_value=1)
    interaction_type = serializers.ChoiceField(choices=ContentInteraction.INTERACTION_TYPE_CHOICES)
    progress_percentage = serializers.IntegerField(required=False, default=0, min_value=0, max_value=100)
    duration_seconds = serializers.IntegerField(required=False, allow_null=True, min_value=0)
    metadata = serializers.JSONField(required=False, default=dict)


class SupportGroupActivitySerializer(serializers.ModelSerializer):
    """Serializer for support group activities."""
    
    class Meta:
        model = SupportGroupActivity
        fields = (
            'id',
            'group',
            'activity_type',
            'metadata',
            'created_at',
        )
        read_only_fields = ('id', 'created_at')


class SupportGroupActivityCreateSerializer(serializers.Serializer):
    """Serializer for creating support group activities."""
    group_id = serializers.IntegerField(min_value=1)
    activity_type = serializers.ChoiceField(choices=SupportGroupActivity.ACTIVITY_TYPE_CHOICES)
    metadata = serializers.JSONField(required=False, default=dict)


# Additional model serializers for data fetching
class CounsellorTimeSlotSerializer(serializers.ModelSerializer):
    """Serializer for counsellor time slots."""
    counsellor_username = serializers.CharField(source='counsellor.username', read_only=True)
    
    class Meta:
        model = CounsellorTimeSlot
        fields = (
            'id',
            'counsellor',
            'counsellor_username',
            'day_of_week',
            'start_time',
            'end_time',
            'is_available',
            'created_at',
            'updated_at',
        )
        read_only_fields = ('id', 'counsellor', 'created_at', 'updated_at')
    
    def validate(self, attrs):
        """Validate that counsellor is not in attrs (it's set by the view)."""
        # Remove counsellor from attrs if present - it's set by perform_create
        attrs.pop('counsellor', None)
        return attrs


class DoctorTimeSlotSerializer(serializers.ModelSerializer):
    """Serializer for doctor time slots."""
    doctor_username = serializers.CharField(source='doctor.username', read_only=True)
    
    class Meta:
        model = DoctorTimeSlot
        fields = (
            'id',
            'doctor',
            'doctor_username',
            'date',
            'start_time',
            'end_time',
            'session_duration_minutes',
            'is_available',
            'created_at',
            'updated_at',
        )
        read_only_fields = ('id', 'doctor', 'created_at', 'updated_at')
    
    def validate(self, attrs):
        """Validate that doctor is not in attrs (it's set by the view)."""
        attrs.pop('doctor', None)
        # Ensure is_available defaults to True if not provided
        if 'is_available' not in attrs:
            attrs['is_available'] = True
        # Validate date is not in the past
        if 'date' in attrs:
            from django.utils import timezone
            if attrs['date'] < timezone.now().date():
                raise serializers.ValidationError({'date': 'Cannot set availability for past dates.'})
        # Validate end_time is after start_time
        if 'start_time' in attrs and 'end_time' in attrs:
            if attrs['end_time'] <= attrs['start_time']:
                raise serializers.ValidationError({'end_time': 'End time must be after start time.'})
        return attrs


class DoctorBlockedTimeSerializer(serializers.ModelSerializer):
    """Serializer for doctor blocked times."""
    doctor_username = serializers.CharField(source='doctor.username', read_only=True)
    
    class Meta:
        model = DoctorBlockedTime
        fields = (
            'id',
            'doctor',
            'doctor_username',
            'start_date',
            'end_date',
            'start_time',
            'end_time',
            'reason',
            'is_all_day',
            'created_at',
            'updated_at',
        )
        read_only_fields = ('id', 'doctor', 'created_at', 'updated_at')
    
    def validate(self, attrs):
        """Validate that doctor is not in attrs (it's set by the view)."""
        attrs.pop('doctor', None)
        return attrs


class DoctorProfileSerializer(serializers.ModelSerializer):
    """Serializer for doctor profiles."""
    username = serializers.CharField(source='user.username', read_only=True)
    email = serializers.EmailField(source='user.email', read_only=True)
    full_name = serializers.SerializerMethodField()
    
    class Meta:
        model = DoctorProfile
        fields = (
            'id',
            'user',
            'username',
            'email',
            'full_name',
            'specialization',
            'license_number',
            'experience_years',
            'languages',
            'rating',
            'is_available',
            'bio',
            'created_at',
            'updated_at',
        )
        read_only_fields = ('id', 'created_at', 'updated_at', 'rating')
    
    def get_full_name(self, obj):
        """Get user's full name."""
        if obj.user:
            return obj.user.get_full_name() or obj.user.username
        return ''


class DoctorAppointmentSerializer(serializers.ModelSerializer):
    """Serializer for doctor appointments (using UpcomingSession)."""
    patient_username = serializers.CharField(source='user.username', read_only=True)
    patient_name = serializers.SerializerMethodField()
    patient = serializers.IntegerField(source='user.id', read_only=True)  # Patient ID for prescriptions
    patient_id = serializers.IntegerField(source='user.id', read_only=True)  # Alias for compatibility
    
    class Meta:
        model = UpcomingSession
        fields = (
            "id",
            "title",
            "session_type",
            "start_time",
            "patient",
            "patient_id",
            "patient_username",
            "patient_name",
            "notes",
            "is_confirmed",
            "session_status",
            "risk_level",
            "manual_flag",
            "actual_start_time",
            "actual_end_time",
            "created_at",
            "updated_at",
        )
    
    def get_patient_name(self, obj):
        try:
            if hasattr(obj.user, 'profile') and obj.user.profile:
                full_name = obj.user.profile.full_name
                if full_name:
                    return full_name
        except Exception:
            pass
        return obj.user.username


class DoctorStatsSerializer(serializers.Serializer):
    """Serializer for doctor statistics."""
    total_consultations = serializers.IntegerField()
    today_consultations = serializers.IntegerField()
    upcoming_consultations = serializers.IntegerField()
    completed_consultations = serializers.IntegerField()
    average_rating = serializers.DecimalField(max_digits=3, decimal_places=2)
    total_reviews = serializers.IntegerField()
    total_patients = serializers.IntegerField()
    monthly_earnings = serializers.DecimalField(max_digits=10, decimal_places=2)
    total_earnings = serializers.DecimalField(max_digits=10, decimal_places=2)
    pending_prescriptions = serializers.IntegerField(default=0)


class DoctorNoteSerializer(serializers.ModelSerializer):
    """Serializer for doctor notes."""
    note_text = serializers.CharField(required=True, allow_blank=False)
    category = serializers.CharField(required=False, allow_blank=True, max_length=50)
    is_pinned = serializers.BooleanField(required=False, default=False)
    
    class Meta:
        model = DoctorNote
        fields = (
            'id',
            'doctor',
            'note_text',
            'category',
            'is_pinned',
            'created_at',
            'updated_at',
        )
        read_only_fields = ('id', 'doctor', 'created_at', 'updated_at')
    
    def validate_note_text(self, value):
        """Validate that note_text is not empty."""
        if not value or not value.strip():
            raise serializers.ValidationError("Note text cannot be empty.")
        return value.strip()


class UserClinicalNoteSerializer(serializers.ModelSerializer):
    """Serializer for user clinical notes."""
    patient_name = serializers.SerializerMethodField()
    patient_username = serializers.CharField(source='patient.username', read_only=True)
    doctor_username = serializers.CharField(source='doctor.username', read_only=True)
    consult_id = serializers.IntegerField(source='consult.id', read_only=True, allow_null=True)
    
    class Meta:
        model = UserClinicalNote
        fields = (
            'id',
            'doctor',
            'doctor_username',
            'patient',
            'patient_name',
            'patient_username',
            'consult',
            'consult_id',
            'title',
            'note_text',
            'suggestions',
            'diet_care',
            'activity_exercise',
            'created_at',
            'updated_at',
        )
        read_only_fields = ('id', 'doctor', 'created_at', 'updated_at')
    
    def get_patient_name(self, obj):
        """Get patient's full name or username."""
        if obj.patient:
            if hasattr(obj.patient, 'profile') and obj.patient.profile:
                full_name = obj.patient.profile.full_name
                if full_name:
                    return full_name
            return obj.patient.username
        return 'Unknown'
    
    def validate_note_text(self, value):
        """Validate that note_text is not empty."""
        if not value or not value.strip():
            raise serializers.ValidationError("Note text cannot be empty.")
        return value.strip()


class UserClinicalNoteCreateSerializer(serializers.ModelSerializer):
    """Serializer for creating user clinical notes."""
    patient_id = serializers.IntegerField(write_only=True)
    consult_id = serializers.IntegerField(required=False, allow_null=True, write_only=True)
    
    class Meta:
        model = UserClinicalNote
        fields = (
            'patient_id',
            'consult_id',
            'title',
            'note_text',
            'suggestions',
            'diet_care',
            'activity_exercise',
        )
    
    def validate_note_text(self, value):
        """Validate that note_text is not empty."""
        if not value or not value.strip():
            raise serializers.ValidationError("Note text cannot be empty.")
        return value.strip()
    
    def create(self, validated_data):
        """Create clinical note with doctor from request."""
        patient_id = validated_data.pop('patient_id')
        consult_id = validated_data.pop('consult_id', None)
        
        # User and UpcomingSession are already imported at the top of the file
        patient = User.objects.get(id=patient_id)
        consult = None
        if consult_id:
            try:
                consult = UpcomingSession.objects.get(id=consult_id)
            except UpcomingSession.DoesNotExist:
                pass
        
        validated_data['patient'] = patient
        validated_data['consult'] = consult
        validated_data['doctor'] = self.context['request'].user
        
        return super().create(validated_data)


class PrescriptionSerializer(serializers.ModelSerializer):
    """Serializer for prescriptions."""
    patient_username = serializers.CharField(source='patient.username', read_only=True)
    patient_name = serializers.SerializerMethodField()
    doctor_username = serializers.CharField(source='doctor.username', read_only=True)
    
    class Meta:
        model = Prescription
        fields = (
            'id',
            'patient',
            'patient_username',
            'patient_name',
            'doctor',
            'doctor_username',
            'medication',
            'strength',
            'frequency',
            'duration',
            'prescription_type',
            'instructions',
            'remarks',
            'pharmacy_notes',
            'patient_instructions',
            'status',
            'safety_confirmed',
            'signed_at',
            'signature',
            'requested_on',
            'session',
            'created_at',
            'updated_at',
        )
        read_only_fields = ('id', 'doctor', 'created_at', 'updated_at', 'signed_at')
    
    def get_patient_name(self, obj):
        try:
            if hasattr(obj.patient, 'profile') and obj.patient.profile:
                full_name = obj.patient.profile.full_name
                if full_name:
                    return full_name
        except Exception:
            pass
        return obj.patient.username


class PrescriptionCreateSerializer(serializers.ModelSerializer):
    """Serializer for creating prescriptions."""
    
    class Meta:
        model = Prescription
        fields = (
            'patient',
            'medication',
            'strength',
            'frequency',
            'duration',
            'prescription_type',
            'instructions',
            'remarks',
            'pharmacy_notes',
            'patient_instructions',
            'session',
        )


# PrescriptionSignSerializer removed - prescriptions are now automatically signed when created





class FollowUpSerializer(serializers.ModelSerializer):
    """Serializer for follow-ups."""
    patient_username = serializers.CharField(source='patient.username', read_only=True)
    patient_name = serializers.SerializerMethodField()
    doctor_username = serializers.CharField(source='doctor.username', read_only=True)
    
    class Meta:
        model = FollowUp
        fields = (
            'id',
            'patient',
            'patient_username',
            'patient_name',
            'doctor',
            'doctor_username',
            'scheduled_date',
            'reason',
            'status',
            'original_prescription',
            'notes',
            'created_at',
            'updated_at',
        )
        read_only_fields = ('id', 'doctor', 'created_at', 'updated_at')
    
    def get_patient_name(self, obj):
        try:
            if hasattr(obj.patient, 'profile') and obj.patient.profile:
                full_name = obj.patient.profile.full_name
                if full_name:
                    return full_name
        except Exception:
            pass
        return obj.patient.username


class SupportGroupMembershipSerializer(serializers.ModelSerializer):
    """Serializer for support group memberships."""
    user_username = serializers.CharField(source='user.username', read_only=True)
    group_name = serializers.CharField(source='group.name', read_only=True)
    group_slug = serializers.SlugField(source='group.slug', read_only=True)
    
    class Meta:
        model = SupportGroupMembership
        fields = (
            'id',
            'user',
            'user_username',
            'group',
            'group_name',
            'group_slug',
            'joined_at',
        )
        read_only_fields = ('id', 'joined_at')


class UserFeedbackSerializer(serializers.ModelSerializer):
    """Serializer for user feedback."""
    user_username = serializers.CharField(source='user.username', read_only=True)
    counsellor_username = serializers.CharField(source='counsellor.username', read_only=True)
    chat_id = serializers.IntegerField(source='chat.id', read_only=True, allow_null=True)
    
    class Meta:
        model = UserFeedback
        fields = (
            'id',
            'user',
            'user_username',
            'counsellor',
            'counsellor_username',
            'chat',
            'chat_id',
            'issue_category',
            'feedback_text',
            'priority',
            'is_private',
            'created_at',
            'updated_at',
        )
        read_only_fields = ('id', 'counsellor', 'created_at', 'updated_at')


class CounsellorBlockedTimeSerializer(serializers.ModelSerializer):
    """Serializer for counsellor blocked time off."""
    counsellor_username = serializers.CharField(source='counsellor.username', read_only=True)
    
    class Meta:
        model = CounsellorBlockedTime
        fields = (
            'id',
            'counsellor',
            'counsellor_username',
            'start_date',
            'end_date',
            'start_time',
            'end_time',
            'reason',
            'is_all_day',
            'created_at',
            'updated_at',
        )
        read_only_fields = ('id', 'counsellor', 'created_at', 'updated_at')


class DeviceTokenSerializer(serializers.ModelSerializer):
    """Serializer for device tokens."""
    
    class Meta:
        model = DeviceToken
        fields = (
            'id',
            'token',
            'platform',
            'app_type',
            'is_active',
            'created_at',
        )
        read_only_fields = ('id', 'created_at')


class ReminderSerializer(serializers.ModelSerializer):
    """Serializer for reminders."""
    
    class Meta:
        model = Reminder
        fields = (
            'id',
            'reminder_type',
            'title',
            'message',
            'scheduled_for',
            'is_sent',
            'sent_at',
            'push_sent',
            'created_at',
        )
        read_only_fields = ('id', 'is_sent', 'sent_at', 'push_sent', 'created_at')
