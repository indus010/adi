"""
Script to create a counsellor account with active credentials.
Run this script to create a counsellor user that can login to the counsellor app.

Usage:
    python create_counsellor.py
    OR
    python manage.py shell < create_counsellor.py
"""
import os
import sys
import django

# Setup Django
sys.path.append(os.path.dirname(os.path.abspath(__file__)))
os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'core.settings')
django.setup()

from django.contrib.auth.models import User
from api.models import CounsellorProfile

def create_counsellor_account(username=None, email=None, password=None, specialization=None):
    """Create a counsellor account that is always active.
    
    Args:
        username: Username for the account (default: 'counsellor')
        email: Email address (default: 'counsellor@soulsupport.com')
        password: Password (default: 'counsellor123')
        specialization: Counseling specialization (default: 'General Counseling')
    """
    
    # Default credentials (you can change these)
    username = username or 'counsellor'
    email = email or 'counsellor@soulsupport.com'
    password = password or 'counsellor123'  # Change this to a secure password
    specialization = specialization or 'General Counseling'
    
    # Check if user already exists
    if User.objects.filter(username=username).exists():
        print(f"❌ User '{username}' already exists!")
        user = User.objects.get(username=username)
        print(f"   User ID: {user.id}")
        print(f"   Is Active: {user.is_active}")
        print(f"   Is Staff: {user.is_staff}")
        
        # Check if counsellor profile exists
        if hasattr(user, 'counsellorprofile'):
            print(f"   ✅ Counsellor Profile exists")
            print(f"   Specialization: {user.counsellorprofile.specialization}")
            print(f"   Is Available: {user.counsellorprofile.is_available}")
        else:
            print(f"   ⚠️  Counsellor Profile does NOT exist. Creating it...")
            CounsellorProfile.objects.create(
                user=user,
                specialization="General Counseling",
                experience_years=5,
                languages=["English"],
                is_available=True,
                bio="Professional counselor"
            )
            print(f"   ✅ Counsellor Profile created!")
        
        # Ensure user is active
        user.is_active = True
        user.is_staff = True  # Optional: gives admin access
        user.save()
        print(f"   ✅ User is now active and staff")
        
        return user
    
    # Create new user
    print(f"Creating new counsellor account...")
    user = User.objects.create_user(
        username=username,
        email=email,
        password=password,
        is_active=True,  # Always active
        is_staff=True,   # Staff access (optional)
        is_superuser=False
    )
    
    # Create counsellor profile
    profile = CounsellorProfile.objects.create(
        user=user,
        specialization=specialization,
        experience_years=5,
        languages=["English"],
        rating=0.0,
        is_available=True,
        bio="Professional counselor available for sessions"
    )
    
    print(f"\n✅ Counsellor account created successfully!")
    print(f"\n📋 Login Credentials:")
    print(f"   Username: {username}")
    print(f"   Password: {password}")
    print(f"   Email: {email}")
    print(f"\n📊 Account Details:")
    print(f"   User ID: {user.id}")
    print(f"   Is Active: {user.is_active} ✅")
    print(f"   Is Staff: {user.is_staff}")
    print(f"   Specialization: {profile.specialization}")
    print(f"   Is Available: {profile.is_available} ✅")
    print(f"\n💡 You can now login to the counsellor app with these credentials!")
    print(f"   The account will remain active at all times.")
    
    return user

if __name__ == '__main__':
    import argparse
    
    parser = argparse.ArgumentParser(description='Create a counsellor account')
    parser.add_argument('--username', type=str, help='Username for the account')
    parser.add_argument('--email', type=str, help='Email address')
    parser.add_argument('--password', type=str, help='Password')
    parser.add_argument('--specialization', type=str, help='Counseling specialization')
    
    args = parser.parse_args()
    
    try:
        create_counsellor_account(
            username=args.username,
            email=args.email,
            password=args.password,
            specialization=args.specialization
        )
    except Exception as e:
        print(f"\n❌ Error creating counsellor account: {e}")
        import traceback
        traceback.print_exc()
        sys.exit(1)

