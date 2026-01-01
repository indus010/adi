"""Quick test script to check if backend is accessible."""
import urllib.request
import json

def test_backend(url):
    """Test if backend is accessible at given URL."""
    try:
        response = urllib.request.urlopen(url, timeout=3)
        data = response.read().decode()
        print(f"✅ {url} - Status: {response.status} - Response: {data}")
        return True
    except Exception as e:
        print(f"ERROR {url} - Error: {e}")
        return False

print("Testing backend connectivity...\n")

# Test common ports
test_backend("http://localhost:8000/api/health/")
test_backend("http://localhost:8001/api/health/")
test_backend("http://127.0.0.1:8000/api/health/")
test_backend("http://127.0.0.1:8001/api/health/")

print("\nFor Android emulator, test:")
print("http://10.0.2.2:8000/api/health/")
print("http://10.0.2.2:8001/api/health/")

