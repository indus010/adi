"""Views for user feedback and related models."""
from rest_framework import generics, permissions, status
from rest_framework.request import Request
from rest_framework.response import Response
from rest_framework.views import APIView

from ..models import UserFeedback, DoctorProfile
from ..serializers import UserFeedbackSerializer, DoctorProfileSerializer


class UserFeedbackListView(generics.ListCreateAPIView):
    """List and create user feedback."""
    serializer_class = UserFeedbackSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        """Return feedback based on user role."""
        user = self.request.user
        
        # Check if user is a counsellor
        if hasattr(user, 'counsellorprofile'):
            # Counsellors see feedback they wrote
            queryset = UserFeedback.objects.filter(
                counsellor=user
            ).select_related('user', 'counsellor', 'chat')
        else:
            # Regular users see feedback about them
            queryset = UserFeedback.objects.filter(
                user=user,
                is_private=False  # Only non-private feedback
            ).select_related('user', 'counsellor', 'chat')
        
        # Filter by issue category
        issue_category = self.request.query_params.get('issue_category')
        if issue_category:
            queryset = queryset.filter(issue_category=issue_category)
        
        # Filter by priority
        priority = self.request.query_params.get('priority')
        if priority:
            queryset = queryset.filter(priority=priority)
        
        return queryset

    def perform_create(self, serializer):
        """Create feedback - only counsellors can create."""
        if not hasattr(self.request.user, 'counsellorprofile'):
            from rest_framework.exceptions import PermissionDenied
            raise PermissionDenied("Only counsellors can create feedback")
        serializer.save(counsellor=self.request.user)


class UserFeedbackDetailView(generics.RetrieveUpdateDestroyAPIView):
    """Get, update, or delete a specific feedback."""
    serializer_class = UserFeedbackSerializer
    permission_classes = [permissions.IsAuthenticated]
    lookup_field = 'id'

    def get_queryset(self):
        """Return feedback based on user role."""
        user = self.request.user
        
        if hasattr(user, 'counsellorprofile'):
            # Counsellors see feedback they wrote
            return UserFeedback.objects.filter(counsellor=user).select_related('user', 'counsellor', 'chat')
        else:
            # Regular users see feedback about them (non-private only)
            return UserFeedback.objects.filter(
                user=user,
                is_private=False
            ).select_related('user', 'counsellor', 'chat')


class DoctorProfileListView(generics.ListAPIView):
    """List all doctor profiles. Public access to allow users to browse doctors."""
    serializer_class = DoctorProfileSerializer
    permission_classes = [permissions.AllowAny]  # Allow public access to browse doctors

    def get_queryset(self):
        """Return all doctor profiles."""
        queryset = DoctorProfile.objects.all().select_related('user')
        
        # Only show available doctors by default
        queryset = queryset.filter(is_available=True)
        
        # Filter by specialization
        specialization = self.request.query_params.get('specialization')
        if specialization:
            queryset = queryset.filter(specialization__icontains=specialization)
        
        return queryset


class DoctorProfileDetailView(generics.RetrieveAPIView):
    """Get a specific doctor profile. Public access to allow users to view doctor details."""
    serializer_class = DoctorProfileSerializer
    permission_classes = [permissions.AllowAny]  # Allow public access to view doctor details
    lookup_field = 'id'

    def get_queryset(self):
        """Return all doctor profiles."""
        return DoctorProfile.objects.all().select_related('user')

