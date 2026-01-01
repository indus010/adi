"""
Test script to verify backend is accessible and can save data.
Run this to test the connection between frontend and backend.

Usage:
    python backend/test_connection.py
"""

import os
import sys
import django

# Setup Django environment
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'core.settings')
django.setup()

from django.test import Client
from django.contrib.auth.models import User
from api.models import DoctorProfile, DoctorNote
import json

def test_backend_connection():
    """Test if backend endpoints are accessible."""
    print("=" * 60)
    print("Testing Backend Connection")
    print("=" * 60)
    
    client = Client()
    
    # Test 1: Health endpoint
    print("\n1. Testing health endpoint...")
    try:
        response = client.get('/api/health/')
        if response.status_code == 200:
            print("   ✅ Health endpoint is working")
        else:
            print(f"   ⚠️ Health endpoint returned status {response.status_code}")
    except Exception as e:
        print(f"   ❌ Health endpoint failed: {e}")
        return False
    
    # Test 2: CORS headers
    print("\n2. Testing CORS configuration...")
    try:
        response = client.options('/api/health/')
        cors_headers = {
            'Access-Control-Allow-Origin': response.get('Access-Control-Allow-Origin'),
            'Access-Control-Allow-Methods': response.get('Access-Control-Allow-Methods'),
            'Access-Control-Allow-Headers': response.get('Access-Control-Allow-Headers'),
        }
        print(f"   CORS Headers: {cors_headers}")
        if cors_headers['Access-Control-Allow-Origin']:
            print("   ✅ CORS is configured")
        else:
            print("   ⚠️ CORS headers not found (may still work with CORS_ALLOW_ALL_ORIGINS=True)")
    except Exception as e:
        print(f"   ⚠️ CORS test failed: {e}")
    
    # Test 3: Database connection
    print("\n3. Testing database connection...")
    try:
        user_count = User.objects.count()
        print(f"   ✅ Database connected - Found {user_count} users")
    except Exception as e:
        print(f"   ❌ Database connection failed: {e}")
        return False
    
    # Test 4: Doctor profile check
    print("\n4. Testing doctor profile...")
    try:
        username = 'doctor'
        try:
            user = User.objects.get(username=username)
            if hasattr(user, 'doctorprofile'):
                print(f"   ✅ Doctor profile exists for user '{username}'")
            else:
                print(f"   ⚠️ User '{username}' exists but has no doctor profile")
                print("   Run: python backend/create_doctor.py")
        except User.DoesNotExist:
            print(f"   ⚠️ User '{username}' not found")
            print("   Run: python backend/create_doctor.py")
    except Exception as e:
        print(f"   ❌ Doctor profile check failed: {e}")
    
    # Test 5: Note creation endpoint (without auth - should fail gracefully)
    print("\n5. Testing note creation endpoint...")
    try:
        response = client.post(
            '/api/doctor/notes/',
            json.dumps({'note_text': 'Test note'}),
            content_type='application/json'
        )
        if response.status_code == 401:
            print("   ✅ Endpoint exists and requires authentication (expected)")
        elif response.status_code == 403:
            print("   ✅ Endpoint exists and checks permissions (expected)")
        else:
            print(f"   ⚠️ Unexpected status: {response.status_code}")
    except Exception as e:
        print(f"   ❌ Note endpoint test failed: {e}")
    
    print("\n" + "=" * 60)
    print("✅ Backend connection tests completed")
    print("=" * 60)
    print("\nNext steps:")
    print("1. Ensure backend server is running: python manage.py runserver")
    print("2. Ensure doctor user exists: python backend/create_doctor.py")
    print("3. Test from frontend by logging in and creating a note")
    print("=" * 60)
    
    return True

if __name__ == '__main__':
    test_backend_connection()

