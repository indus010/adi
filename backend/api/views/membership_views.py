"""Views for support group memberships."""
from rest_framework import generics, permissions
from rest_framework.request import Request
from rest_framework.response import Response

from ..models import SupportGroupMembership
from ..serializers import SupportGroupMembershipSerializer


class SupportGroupMembershipListView(generics.ListAPIView):
    """List support group memberships."""
    serializer_class = SupportGroupMembershipSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        """Return memberships based on query parameters."""
        user_id = self.request.query_params.get('user_id')
        group_id = self.request.query_params.get('group_id')
        
        queryset = SupportGroupMembership.objects.all().select_related('user', 'group')
        
        # Filter by user if provided
        if user_id:
            queryset = queryset.filter(user_id=user_id)
        elif not self.request.user.is_staff:
            # Non-staff users can only see their own memberships
            queryset = queryset.filter(user=self.request.user)
        
        # Filter by group if provided
        if group_id:
            queryset = queryset.filter(group_id=group_id)
        
        return queryset


class SupportGroupMembershipDetailView(generics.RetrieveDestroyAPIView):
    """Get or delete a specific membership."""
    serializer_class = SupportGroupMembershipSerializer
    permission_classes = [permissions.IsAuthenticated]
    lookup_field = 'id'

    def get_queryset(self):
        """Return memberships - users can only see their own."""
        if self.request.user.is_staff:
            return SupportGroupMembership.objects.all().select_related('user', 'group')
        return SupportGroupMembership.objects.filter(user=self.request.user).select_related('user', 'group')

