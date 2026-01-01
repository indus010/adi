from django.contrib.auth import get_user_model

User = get_user_model()

# Reset counsellor password
u = User.objects.get(username='counsellor')
u.set_password('counsellor123')
u.is_active = True
u.save()

print("✅ Password reset successfully!")
print(f"Username: counsellor")
print(f"Password: counsellor123")
print(f"Is Active: {u.is_active}")
print(f"Is Staff: {u.is_staff}")
