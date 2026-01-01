"""
Script to create a doctor account with DoctorProfile.

Usage:
    python create_doctor.py
    python create_doctor.py --username doctor1 --email doctor@example.com --password doctor123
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


def create_doctor_account(username=None, email=None, password=None, specialization=None, license_number=None):
    """
    Create a doctor account with DoctorProfile.
    
    Args:
        username: Username for the doctor (default: 'doctor')
        email: Email for the doctor (default: 'doctor@example.com')
        password: Password for the doctor (default: 'doctor123')
        specialization: Doctor's specialization (default: 'Psychiatry')
        license_number: Medical license number (default: 'DOC123456')
    """
    username = username or 'doctor'
    email = email or 'doctor@example.com'
    password = password or 'doctor123'
    specialization = specialization or 'Psychiatry'
    license_number = license_number or 'DOC123456'
    
    # Check if user already exists (by username or email)
    user = None
    if username and User.objects.filter(username=username).exists():
        user = User.objects.get(username=username)
        print(f"✅ Found user by username: '{username}'")
    elif email and User.objects.filter(email=email).exists():
        user = User.objects.get(email=email)
        print(f"✅ Found user by email: '{email}'")
        # Update username if provided and different
        if username and user.username != username:
            print(f"   ⚠️  Updating username from '{user.username}' to '{username}'")
            user.username = username
            user.save()
    
    if user:
        print(f"   User ID: {user.id}")
        print(f"   Username: {user.username}")
        print(f"   Email: {user.email}")
        print(f"   Is Active: {user.is_active}")
        print(f"   Is Staff: {user.is_staff}")
        
        # Update email if provided and different
        if email and user.email != email:
            print(f"   ⚠️  Updating email to '{email}'")
            user.email = email
            user.save()
        
        # Update password if provided
        if password:
            print(f"   🔄 Updating password...")
            user.set_password(password)
            user.save()
            print(f"   ✅ Password updated")
        
        # Check if doctor profile exists
        if hasattr(user, 'doctorprofile'):
            print(f"   ✅ Doctor Profile exists")
            print(f"   Specialization: {user.doctorprofile.specialization}")
            print(f"   License Number: {user.doctorprofile.license_number}")
            print(f"   Is Available: {user.doctorprofile.is_available}")
        else:
            print(f"   ⚠️  Doctor Profile does NOT exist. Creating it...")
            DoctorProfile.objects.create(
                user=user,
                specialization=specialization,
                license_number=license_number,
                experience_years=5,
                languages=["English"],
                is_available=True,
                bio="Professional doctor available for consultations"
            )
            print(f"   ✅ Doctor Profile created!")
        
        # Ensure user is active
        user.is_active = True
        user.is_staff = True  # Optional: gives admin access
        user.save()
        print(f"   ✅ User is now active and staff")
        
        return user
    
    # Create new user
    print(f"Creating new doctor account...")
    user = User.objects.create_user(
        username=username,
        email=email,
        password=password,
        is_active=True,  # Always active
        is_staff=True,   # Staff access (optional)
        is_superuser=False
    )
    
    # Create doctor profile
    profile = DoctorProfile.objects.create(
        user=user,
        specialization=specialization,
        license_number=license_number,
        experience_years=5,
        languages=["English", "Hindi"],
        rating=0.0,
        is_available=True,
        bio="Professional doctor available for consultations"
    )
    
    print(f"\n✅ Doctor account created successfully!")
    print(f"   Username: {username}")
    print(f"   Email: {email}")
    print(f"   Password: {password}")
    print(f"   Specialization: {specialization}")
    print(f"   License Number: {license_number}")
    print(f"   Profile ID: {profile.id}")
    
    return user


if __name__ == '__main__':
    import argparse
    
    parser = argparse.ArgumentParser(description='Create a doctor account')
    parser.add_argument('--username', type=str, help='Username for the doctor')
    parser.add_argument('--email', type=str, help='Email for the doctor')
    parser.add_argument('--password', type=str, help='Password for the doctor')
    parser.add_argument('--specialization', type=str, help='Doctor specialization')
    parser.add_argument('--license', type=str, help='Medical license number')
    
    args = parser.parse_args()
    
    create_doctor_account(
        username=args.username,
        email=args.email,
        password=args.password,
        specialization=args.specialization,
        license_number=args.license
    )

