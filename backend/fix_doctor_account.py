"""
Quick script to convert an existing user to a doctor account.
Usage: python fix_doctor_account.py --email ramana@gmail.com
"""
import os
import sys
import django

# Setup Django environment
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'core.settings')
django.setup()

from django.contrib.auth.models import User
from api.models import DoctorProfile

def fix_doctor_account(email):
    """Convert an existing user to a doctor account."""
    try:
        user = User.objects.get(email__iexact=email)
        print(f"✅ Found user: {user.username} ({user.email})")
        
        # Check if doctor profile exists
        if hasattr(user, 'doctorprofile'):
            print(f"✅ Doctor profile already exists!")
            print(f"   Specialization: {user.doctorprofile.specialization}")
            print(f"   License: {user.doctorprofile.license_number}")
            print(f"   Available: {user.doctorprofile.is_available}")
        else:
            print(f"⚠️  Creating doctor profile...")
            DoctorProfile.objects.create(
                user=user,
                specialization='Psychiatry',
                license_number='DOC123456',
                experience_years=5,
                languages=["English"],
                is_available=True,
                bio="Professional doctor available for consultations"
            )
            print(f"✅ Doctor profile created!")
        
        # Ensure user is active
        if not user.is_active:
            user.is_active = True
            user.save()
            print(f"✅ User activated")
        
        # Set as staff (optional)
        if not user.is_staff:
            user.is_staff = True
            user.save()
            print(f"✅ User set as staff")
        
        print(f"\n✅ Account is ready for doctor login!")
        print(f"   Email: {user.email}")
        print(f"   Username: {user.username}")
        print(f"   Has Doctor Profile: {hasattr(user, 'doctorprofile')}")
        
    except User.DoesNotExist:
        print(f"❌ User with email '{email}' not found!")
        print(f"   Run: python create_doctor.py --email {email} --password <password>")
        sys.exit(1)

if __name__ == '__main__':
    import argparse
    parser = argparse.ArgumentParser(description='Fix doctor account')
    parser.add_argument('--email', type=str, required=True, help='Email of the user')
    args = parser.parse_args()
    fix_doctor_account(args.email)

