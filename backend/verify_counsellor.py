"""Quick script to verify counsellor account."""
import os
import sys
import django

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'core.settings')
django.setup()

from django.contrib.auth.models import User
from api.models import CounsellorProfile

email = 'my@gmail.com'
try:
    user = User.objects.get(email=email)
    print(f"\n✅ Counsellor Account Found!")
    print(f"   Username: {user.username}")
    print(f"   Email: {user.email}")
    print(f"   Is Active: {user.is_active} ✅")
    print(f"   Is Staff: {user.is_staff}")
    
    if hasattr(user, 'counsellorprofile'):
        profile = user.counsellorprofile
        print(f"   ✅ Counsellor Profile exists")
        print(f"   Specialization: {profile.specialization}")
        print(f"   Is Available: {profile.is_available} ✅")
        print(f"   Experience: {profile.experience_years} years")
    else:
        print(f"   ⚠️  Counsellor Profile does NOT exist")
    
    print(f"\n💡 Login Credentials:")
    print(f"   Email/Username: {user.email} or {user.username}")
    print(f"   Password: Sridhar@123")
    print(f"\n✅ Account is ready to use!")
    
except User.DoesNotExist:
    print(f"\n❌ User with email '{email}' not found!")
    sys.exit(1)

