"""Authentication and registration views."""
import logging
import secrets
import threading
from typing import Any

from django.contrib.auth.models import User
from django.contrib.auth.password_validation import validate_password
from django.core.exceptions import ValidationError
from django.core.mail import send_mail
from django.db import transaction
from django.utils import timezone

from rest_framework import generics, permissions, serializers, status
from rest_framework.request import Request
from rest_framework.response import Response
from rest_framework.views import APIView

from rest_framework_simplejwt.exceptions import InvalidToken, TokenError
from rest_framework_simplejwt.views import TokenObtainPairView, TokenRefreshView as BaseTokenRefreshView
from rest_framework_simplejwt.serializers import TokenRefreshSerializer

from ..models import EmailOTP
from ..serializers import (
    CounsellorRegisterSerializer,
    DoctorRegisterSerializer,
    EmailOrUsernameTokenObtainPairSerializer,
    EmailOTPSerializer,
    PasswordResetSendOTPSerializer,
    PasswordResetVerifyOTPSerializer,
    RegisterSerializer,
    SendOTPSerializer,
    VerifyOTPSerializer,
)

logger = logging.getLogger(__name__)


class RegisterView(generics.CreateAPIView):
    queryset = User.objects.all()
    serializer_class = RegisterSerializer
    permission_classes = [permissions.AllowAny]


class CounsellorRegisterView(generics.CreateAPIView):
    queryset = User.objects.all()
    serializer_class = CounsellorRegisterSerializer
    permission_classes = [permissions.IsAdminUser]


class DoctorRegisterView(generics.CreateAPIView):
    queryset = User.objects.all()
    serializer_class = DoctorRegisterSerializer
    permission_classes = [permissions.IsAdminUser]


class PasswordResetSendOTPView(APIView):
    permission_classes = [permissions.AllowAny]

    def post(self, request: Request) -> Response:
        serializer = PasswordResetSendOTPSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        email = serializer.validated_data["email"]

        try:
            User.objects.get(email__iexact=email)
        except User.DoesNotExist:
            return Response(
                {"error": "Please enter registered email"},
                status=status.HTTP_400_BAD_REQUEST
            )

        with transaction.atomic():
            EmailOTP.objects.filter(
                email=email,
                purpose=EmailOTP.PURPOSE_PASSWORD_RESET
            ).delete()

            code = f"{secrets.randbelow(1_000_000):06d}"
            token = secrets.token_urlsafe(32)

            otp = EmailOTP.objects.create(
                email=email,
                code=code,
                purpose=EmailOTP.PURPOSE_PASSWORD_RESET,
                token=token,
                expires_at=timezone.now() + timezone.timedelta(minutes=10),
            )

        logger.info("Password reset OTP for %s is %s", email, code)
        print(f"[OTP] Password reset code for {email}: {code}")

        def send_email_async():
            """Thread-safe email sending without modifying Django settings."""
            try:
                from django.conf import settings
                from django.core.mail import get_connection
                from django.core.mail.message import EmailMessage
                from django.db import connections
                connections.close_all()

                from_email = getattr(settings, "DEFAULT_FROM_EMAIL", "no-reply@example.com")
                email_backend = getattr(settings, "EMAIL_BACKEND", "django.core.mail.backends.smtp.EmailBackend")

                try:
                    # Try sending with configured backend
                    send_mail(
                        subject="Password Reset Code",
                        message=f"Your password reset code is {otp.code}. It expires in 10 minutes.",
                        from_email=from_email,
                        recipient_list=[email],
                        fail_silently=False,
                    )
                    logger.info(f"✅ Email sent successfully to {email}")
                except Exception as smtp_error:
                    # If SMTP fails and we're not using console backend, try console as fallback
                    # Use get_connection() to create a connection with specific backend without modifying settings
                    if "console" not in email_backend.lower():
                        logger.warning(f"⚠️ SMTP failed, attempting console backend fallback for email to {email}: {smtp_error}")
                        try:
                            # Create a connection with console backend without modifying settings
                            console_connection = get_connection(
                                backend="django.core.mail.backends.console.EmailBackend"
                            )
                            email_msg = EmailMessage(
                                subject="Password Reset Code",
                                body=f"Your password reset code is {otp.code}. It expires in 10 minutes.",
                                from_email=from_email,
                                to=[email],
                                connection=console_connection,
                            )
                            email_msg.send()
                            logger.info(f"✅ Email sent via console backend fallback to {email}")
                        except Exception as fallback_error:
                            logger.error(f"❌ Console backend fallback also failed: {fallback_error}")
                            # Re-raise the original SMTP error
                            raise smtp_error
                    else:
                        # Already using console backend, just re-raise
                        raise
            except Exception as e:
                logger.error(f"❌ Email sending thread error: {str(e)}", exc_info=True)
            finally:
                from django.db import connections
                connections.close_all()

        threading.Thread(target=send_email_async, daemon=True).start()

        return Response({"status": "sent"})


class PasswordResetVerifyOTPView(APIView):
    permission_classes = [permissions.AllowAny]

    def post(self, request: Request) -> Response:
        serializer = PasswordResetVerifyOTPSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)

        otp: EmailOTP = serializer.validated_data["otp"]
        otp.mark_verified()

        return Response({"status": "verified", "token": otp.token})


# ===========================
# ✅ MODIFIED PASSWORD RESET
# ===========================
class PasswordResetView(APIView):
    """Reset password using verified OTP token."""
    permission_classes = [permissions.AllowAny]

    def post(self, request: Request) -> Response:
        token = request.data.get("token")
        new_password = request.data.get("password")
        email = request.data.get("email")

        if not token or not new_password or not email:
            return Response(
                {"error": "token, password, and email are required"},
                status=status.HTTP_400_BAD_REQUEST
            )

        if len(new_password) < 8:
            return Response(
                {"error": "Password must be at least 8 characters long"},
                status=status.HTTP_400_BAD_REQUEST
            )

        try:
            otp = EmailOTP.objects.get(
                token=token,
                email__iexact=email,
                purpose=EmailOTP.PURPOSE_PASSWORD_RESET,
                is_verified=True
            )
        except EmailOTP.DoesNotExist:
            return Response(
                {"error": "Invalid or expired token"},
                status=status.HTTP_400_BAD_REQUEST
            )

        if otp.is_expired:
            return Response(
                {"error": "Token has expired"},
                status=status.HTTP_400_BAD_REQUEST
            )

        try:
            user = User.objects.get(email__iexact=email)
        except User.DoesNotExist:
            return Response(
                {"error": "User not found"},
                status=status.HTTP_404_NOT_FOUND
            )

        # 🚫 BLOCK SAME OLD PASSWORD
        if user.check_password(new_password):
            return Response(
                {"error": "New password cannot be the same as your current password"},
                status=status.HTTP_400_BAD_REQUEST
            )

        # 🔐 STRONG PASSWORD VALIDATION
        try:
            validate_password(new_password, user)
        except ValidationError as e:
            return Response(
                {"error": e.messages},
                status=status.HTTP_400_BAD_REQUEST
            )

        # ✅ RESET PASSWORD
        user.set_password(new_password)
        user.save(update_fields=["password"])

        otp.delete()

        logger.info("Password reset successful for user %s", user.username)

        return Response(
            {
                "status": "success",
                "message": "Password reset successful. Please login with your new password."
            },
            status=status.HTTP_200_OK
        )


class EmailOTPListView(generics.ListAPIView):
    serializer_class = EmailOTPSerializer
    permission_classes = [permissions.IsAdminUser]

    def get_queryset(self):
        return EmailOTP.objects.all().order_by("-created_at")


class EmailOTPDetailView(generics.RetrieveAPIView):
    serializer_class = EmailOTPSerializer
    permission_classes = [permissions.IsAdminUser]
    queryset = EmailOTP.objects.all()


class RegistrationSendOTPView(APIView):
    permission_classes = [permissions.AllowAny]

    def post(self, request: Request) -> Response:
        serializer = SendOTPSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        email = serializer.validated_data["email"]

        with transaction.atomic():
            EmailOTP.objects.filter(
                email=email,
                purpose=EmailOTP.PURPOSE_REGISTRATION
            ).delete()

            code = f"{secrets.randbelow(1_000_000):06d}"
            token = secrets.token_urlsafe(32)

            otp = EmailOTP.objects.create(
                email=email,
                code=code,
                purpose=EmailOTP.PURPOSE_REGISTRATION,
                token=token,
                expires_at=timezone.now() + timezone.timedelta(minutes=10),
            )

        logger.info("Registration OTP for %s is %s", email, code)
        print(f"[OTP] Registration code for {email}: {code}")

        def send_email_async():
            """Thread-safe email sending without modifying Django settings."""
            try:
                from django.conf import settings
                from django.core.mail import get_connection
                from django.core.mail.message import EmailMessage
                from django.db import connections
                connections.close_all()

                from_email = getattr(settings, "DEFAULT_FROM_EMAIL", "no-reply@example.com")
                email_backend = getattr(settings, "EMAIL_BACKEND", "django.core.mail.backends.smtp.EmailBackend")

                try:
                    # Try sending with configured backend
                    send_mail(
                        subject="Registration Verification Code",
                        message=f"Your registration verification code is {otp.code}. It expires in 10 minutes.",
                        from_email=from_email,
                        recipient_list=[email],
                        fail_silently=False,
                    )
                    logger.info(f"✅ Email sent successfully to {email}")
                except Exception as smtp_error:
                    # If SMTP fails and we're not using console backend, try console as fallback
                    # Use get_connection() to create a connection with specific backend without modifying settings
                    if "console" not in email_backend.lower():
                        logger.warning(f"⚠️ SMTP failed, attempting console backend fallback for email to {email}: {smtp_error}")
                        try:
                            # Create a connection with console backend without modifying settings
                            console_connection = get_connection(
                                backend="django.core.mail.backends.console.EmailBackend"
                            )
                            email_msg = EmailMessage(
                                subject="Registration Verification Code",
                                body=f"Your registration verification code is {otp.code}. It expires in 10 minutes.",
                                from_email=from_email,
                                to=[email],
                                connection=console_connection,
                            )
                            email_msg.send()
                            logger.info(f"✅ Email sent via console backend fallback to {email}")
                        except Exception as fallback_error:
                            logger.error(f"❌ Console backend fallback also failed: {fallback_error}")
                            # Re-raise the original SMTP error
                            raise smtp_error
                    else:
                        # Already using console backend, just re-raise
                        raise
            except Exception as e:
                logger.error(f"❌ Email sending thread error: {str(e)}", exc_info=True)
            finally:
                from django.db import connections
                connections.close_all()

        threading.Thread(target=send_email_async, daemon=True).start()

        return Response({"status": "sent"})


class RegistrationVerifyOTPView(APIView):
    permission_classes = [permissions.AllowAny]

    def post(self, request: Request) -> Response:
        serializer = VerifyOTPSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)

        otp: EmailOTP = serializer.validated_data["otp"]
        otp.mark_verified()

        return Response({"status": "verified", "token": otp.token})


class EmailOrUsernameTokenObtainPairView(TokenObtainPairView):
    """Token obtain view that accepts email or username."""
    serializer_class = EmailOrUsernameTokenObtainPairSerializer


class CustomTokenRefreshSerializer(TokenRefreshSerializer):
    """Custom token refresh serializer that handles deleted users gracefully."""
    
    def validate(self, attrs):
        try:
            return super().validate(attrs)
        except User.DoesNotExist:
            logger.warning("Token refresh failed: User from token does not exist")
            raise InvalidToken("The user associated with this token no longer exists. Please login again.")


class TokenRefreshView(BaseTokenRefreshView):
    """Token refresh view with better error handling."""
    serializer_class = CustomTokenRefreshSerializer