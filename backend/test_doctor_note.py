"""
Quick test script to verify doctor note creation works.
Run this to test if notes can be saved to the database.

Usage:
    python test_doctor_note.py
"""

import os
import sys
import django

# Setup Django environment
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'core.settings')
django.setup()

from django.contrib.auth.models import User
from api.models import DoctorProfile, DoctorNote
from django.utils import timezone

def test_doctor_note_creation():
    """Test creating a doctor note directly in the database."""
    
    # Find or create a doctor user
    username = 'doctor'
    try:
        user = User.objects.get(username=username)
        print(f"✅ Found user: {username} (ID: {user.id})")
    except User.DoesNotExist:
        print(f"❌ User '{username}' not found!")
        print("   Run: python create_doctor.py")
        return False
    
    # Check if user has doctor profile
    if not hasattr(user, 'doctorprofile'):
        print(f"❌ User '{username}' does not have a doctor profile!")
        print("   Run: python create_doctor.py")
        return False
    
    print(f"✅ User has doctor profile (ID: {user.doctorprofile.id})")
    
    # Try to create a note
    try:
        note = DoctorNote.objects.create(
            doctor=user,
            note_text="Test note from script - " + timezone.now().isoformat(),
            category="Test",
            is_pinned=False
        )
        print(f"✅✅✅ Successfully created note ID: {note.id}")
        print(f"   Note text: {note.note_text[:50]}...")
        print(f"   Doctor ID: {note.doctor_id}")
        print(f"   Created at: {note.created_at}")
        
        # Verify it exists in database
        saved_note = DoctorNote.objects.get(id=note.id)
        print(f"✅ Verified: Note {saved_note.id} exists in database")
        
        # Count all notes for this doctor
        total_notes = DoctorNote.objects.filter(doctor=user).count()
        print(f"✅ Total notes for doctor '{username}': {total_notes}")
        
        return True
    except Exception as e:
        print(f"❌ Error creating note: {e}")
        import traceback
        traceback.print_exc()
        return False

if __name__ == '__main__':
    print("=" * 60)
    print("Testing Doctor Note Creation")
    print("=" * 60)
    success = test_doctor_note_creation()
    print("=" * 60)
    if success:
        print("✅ Test PASSED - Notes can be saved to database")
    else:
        print("❌ Test FAILED - Check the errors above")
    print("=" * 60)

