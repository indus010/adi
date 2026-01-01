"""
Script to ensure a doctor account exists and is active.
This will create the account if it doesn't exist, or activate it if it does.

Usage:
    python ensure_doctor_account.py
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


def ensure_doctor_account():
    """Ensure doctor account exists and is active."""
    username = 'doctor'
    email = 'doctor@example.com'
    password = 'doctor123'
    
    print("=" * 60)
    print("Ensuring Doctor Account is Active")
    print("=" * 60)
    
    # Check if user exists
    if User.objects.filter(username=username).exists():
        print(f"\n✅ User '{username}' already exists")
        user = User.objects.get(username=username)
        
        # Ensure user is active
        if not user.is_active:
            print("   ⚠️  User is not active. Activating...")
            user.is_active = True
            user.save()
            print("   ✅ User is now active")
        else:
            print("   ✅ User is already active")
        
        # Ensure user has email
        if not user.email or user.email != email:
            print(f"   ⚠️  Setting email to {email}")
            user.email = email
            user.save()
        
        # Reset password to ensure it's correct
        print("   🔄 Resetting password to 'doctor123'...")
        user.set_password(password)
        user.save()
        print("   ✅ Password reset")
        
        # Check if doctor profile exists
        if hasattr(user, 'doctorprofile'):
            print("   ✅ Doctor Profile exists")
            profile = user.doctorprofile
            print(f"      Specialization: {profile.specialization}")
            print(f"      License Number: {profile.license_number}")
            print(f"      Is Available: {profile.is_available}")
        else:
            print("   ⚠️  Doctor Profile does NOT exist. Creating it...")
            profile = DoctorProfile.objects.create(
                user=user,
                specialization='Psychiatry',
                license_number='DOC123456',
                experience_years=5,
                languages=["English", "Hindi"],
                rating=0.0,
                is_available=True,
                bio="Professional doctor available for consultations"
            )
            print("   ✅ Doctor Profile created!")
        
        # Ensure user is staff (optional, for admin access)
        if not user.is_staff:
            user.is_staff = True
            user.save()
            print("   ✅ User is now staff")
        
    else:
        print(f"\n📝 Creating new doctor account...")
        user = User.objects.create_user(
            username=username,
            email=email,
            password=password,
            is_active=True,
            is_staff=True,
            is_superuser=False
        )
        
        profile = DoctorProfile.objects.create(
            user=user,
            specialization='Psychiatry',
            license_number='DOC123456',
            experience_years=5,
            languages=["English", "Hindi"],
            rating=0.0,
            is_available=True,
            bio="Professional doctor available for consultations"
        )
        
        print("   ✅ Doctor account created!")
    
    print("\n" + "=" * 60)
    print("✅ DOCTOR ACCOUNT IS READY!")
    print("=" * 60)
    print(f"\n📋 LOGIN CREDENTIALS:")
    print(f"   Username: {username}")
    print(f"   Email: {email}")
    print(f"   Password: {password}")
    print(f"\n   User ID: {user.id}")
    print(f"   Is Active: {user.is_active}")
    print(f"   Has Doctor Profile: {hasattr(user, 'doctorprofile')}")
    print("\n" + "=" * 60)
    print("You can now login to the doctor app with these credentials!")
    print("=" * 60)
    
    return user


if __name__ == '__main__':
    ensure_doctor_account()

