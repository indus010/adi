"""
Script to create an admin user with default credentials.
Run this script to create an admin user that can login to the admin app.

Usage:
    python create_admin.py
    OR
    python manage.py shell < create_admin.py
"""
import os
import sys
import django

# Setup Django
sys.path.append(os.path.dirname(os.path.abspath(__file__)))
os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'core.settings')
django.setup()

from django.contrib.auth.models import User


def create_admin_account(username=None, email=None, password=None):
    """Create an admin account that is always active.
    
    Args:
        username: Username for the account (default: 'admin')
        email: Email address (default: 'admin@soulsupport.com')
        password: Password (default: 'admin')
    """
    
    # Default credentials
    username = username or 'admin'
    email = email or 'admin@soulsupport.com'
    password = password or 'admin'  # Change this to a secure password in production
    
    # Check if user already exists
    if User.objects.filter(username=username).exists():
        print(f"User '{username}' already exists!")
        user = User.objects.get(username=username)
        print(f"   User ID: {user.id}")
        print(f"   Is Active: {user.is_active}")
        print(f"   Is Staff: {user.is_staff}")
        print(f"   Is Superuser: {user.is_superuser}")
        
        # Always ensure user is admin (update if needed)
        updated = False
        if not user.is_staff:
            user.is_staff = True
            updated = True
        if not user.is_superuser:
            user.is_superuser = True
            updated = True
        if not user.is_active:
            user.is_active = True
            updated = True
        
        if updated:
            user.save()
            print(f"   ✅ User is now admin/staff/superuser")
        else:
            print(f"   ✅ User is already admin/staff/superuser")
        
        # Update password if provided
        if password:
            user.set_password(password)
            user.save()
            print(f"   ✅ Password updated")
        
        return user
    
    # Create new admin user
    print(f"Creating new admin account...")
    user = User.objects.create_superuser(
        username=username,
        email=email,
        password=password,
    )
    
    # Ensure user is active
    user.is_active = True
    user.is_staff = True
    user.is_superuser = True
    user.save()
    
    print(f"\n✅ Admin account created successfully!")
    print(f"   Username: {username}")
    print(f"   Email: {email}")
    print(f"   Password: {password}")
    print(f"   Is Active: {user.is_active}")
    print(f"   Is Staff: {user.is_staff}")
    print(f"   Is Superuser: {user.is_superuser}")
    print(f"\nYou can now login to the admin app with these credentials.")
    
    return user


if __name__ == '__main__':
    import argparse
    
    parser = argparse.ArgumentParser(description='Create an admin user account')
    parser.add_argument('--username', type=str, help='Username (default: admin)')
    parser.add_argument('--email', type=str, help='Email (default: admin@soulsupport.com)')
    parser.add_argument('--password', type=str, help='Password (default: admin)')
    
    args = parser.parse_args()
    
    create_admin_account(
        username=args.username,
        email=args.email,
        password=args.password,
    )

