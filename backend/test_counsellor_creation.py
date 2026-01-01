"""
Test script to verify that new counsellors are NOT creating UserProfile entries.

Run this after creating a new counsellor to verify the fix is working.
"""
import os
import sys
import django

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'core.settings')
django.setup()

from django.contrib.auth.models import User
from api.models import CounsellorProfile, UserProfile


def check_counsellor_userprofiles():
    """Check if any counsellors have UserProfile entries."""
    print("\n" + "="*80)
    print("Checking for UserProfile entries for counsellors...")
    print("="*80 + "\n")

    # Get all counsellors
    counsellor_profiles = CounsellorProfile.objects.all().select_related('user')
    
    if not counsellor_profiles.exists():
        print("❌ No counsellors found in the database.")
        return

    print(f"Found {counsellor_profiles.count()} counsellor(s) in the database.\n")

    issues_found = False
    clean_counsellors = []

    for counsellor_profile in counsellor_profiles:
        user = counsellor_profile.user
        
        # Check if user has a UserProfile entry
        has_userprofile = UserProfile.objects.filter(user=user).exists()
        
        if has_userprofile:
            issues_found = True
            userprofile = UserProfile.objects.get(user=user)
            print(f"❌ ISSUE FOUND:")
            print(f"   User ID: {user.id}")
            print(f"   Username: {user.username}")
            print(f"   Email: {user.email}")
            print(f"   Has UserProfile: YES (ID: {userprofile.id})")
            print(f"   Specialization: {counsellor_profile.specialization}")
            print()
        else:
            clean_counsellors.append({
                'id': user.id,
                'username': user.username,
                'email': user.email,
                'specialization': counsellor_profile.specialization
            })

    if issues_found:
        print("\n" + "="*80)
        print("⚠️  ISSUES FOUND: Some counsellors have UserProfile entries.")
        print("="*80)
        print("\nTo clean up, run:")
        print("  python manage.py cleanup_counsellor_userprofiles")
        print("\nOr with dry-run to see what would be deleted:")
        print("  python manage.py cleanup_counsellor_userprofiles --dry-run")
    else:
        print("✅ ALL CLEAR: No counsellors have UserProfile entries!")
        print("\nCounsellors found (all clean):")
        for counsellor in clean_counsellors:
            print(f"   • {counsellor['username']} ({counsellor['email']}) - {counsellor['specialization']}")

    print("\n" + "="*80)
    print("Test completed!")
    print("="*80 + "\n")


if __name__ == '__main__':
    try:
        check_counsellor_userprofiles()
    except Exception as e:
        print(f"\n❌ Error: {e}")
        import traceback
        traceback.print_exc()
        sys.exit(1)

