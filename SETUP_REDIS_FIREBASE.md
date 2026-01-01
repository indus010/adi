# Setup Guide: Redis & Firebase Connection

This guide will help you connect Redis and Firebase to your SoulSupport backend.

## 🔴 Redis Setup

Redis is used for:
- Django Channels (WebSocket support)
- Celery task queue (background jobs)
- Caching (TURN credentials, etc.)

### Option 1: Local Development (Windows)

#### Step 1: Install Redis

**Using WSL (Recommended):**
```powershell
# Install Redis in WSL
wsl sudo apt-get update
wsl sudo apt-get install redis-server
wsl sudo service redis-server start
```

**Using Docker (Easier):**
```powershell
# Start Redis in Docker
docker run -d -p 6379:6379 --name redis redis:6-alpine
```

**Using Windows Native (Alternative):**
1. Download Redis for Windows from: https://github.com/microsoftarchive/redis/releases
2. Or use Memurai (Redis-compatible): https://www.memurai.com/

#### Step 2: Configure Environment Variables

Create a `.env` file in the project root (or update existing one):

```env
# Redis Configuration (for local development)
REDIS_HOST=localhost
REDIS_PORT=6379
REDIS_DB=0

# Or use REDIS_URL format:
REDIS_URL=redis://localhost:6379/0
```

#### Step 3: Verify Redis Connection

```powershell
# Test Redis connection
cd backend
python manage.py shell
```

In the Python shell:
```python
import redis
r = redis.Redis(host='localhost', port=6379, db=0)
r.ping()  # Should return True
```

### Option 2: Using Docker Compose (Recommended for Development)

If you're using Docker Compose, Redis is already configured:

```powershell
# Start all services including Redis
docker-compose up -d

# Check Redis is running
docker-compose ps redis
docker-compose logs redis
```

The Redis service will be available at `redis:6379` from within Docker containers.

### Verify Redis is Connected

After starting your Django server, you should see:
```
[CHANNELS] Redis connection successful: localhost:6379/0
[CHANNELS] Using RedisChannelLayer with localhost:6379
```

Instead of:
```
[CHANNELS] WARNING: Using InMemoryChannelLayer - messages only work within single process!
```

---

## 🔥 Firebase Setup

Firebase is used for:
- Push notifications (FCM)
- Sending notifications to mobile apps

### Step 1: Get Firebase Service Account Key

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Select your project (e.g., **comsoulsupportuser**)
3. Click the **⚙️ Settings** icon → **Project settings**
4. Go to the **Service accounts** tab
5. Click **Generate new private key**
6. A JSON file will download (e.g., `comsoulsupportuser-firebase-adminsdk-xxxxx.json`)

### Step 2: Place the Service Account File

1. Rename the downloaded file to: `firebase-service-account.json`
2. Place it in: `backend/firebase-service-account.json`

**File structure:**
```
Soul-support/
  backend/
    firebase-service-account.json  ← Place it here
    manage.py
    ...
```

### Step 3: Verify File is Ignored by Git

The `.gitignore` already includes this file, but verify:
```gitignore
# Firebase (sensitive credentials)
backend/firebase-service-account.json
```

### Step 4: Alternative - Use Environment Variable

If you prefer using environment variables (for Docker/production):

1. Set the path in `.env`:
```env
FIREBASE_SERVICE_ACCOUNT_PATH=/path/to/firebase-service-account.json
```

2. Or use Firebase environment variables:
```env
FIREBASE_PROJECT_ID=your-project-id
FIREBASE_PRIVATE_KEY=your-private-key
FIREBASE_CLIENT_EMAIL=your-client-email
```

### Verify Firebase is Connected

After starting your Django server, you should see:
```
[FIREBASE] Initialized with default service account file
[FIREBASE] Firebase Admin SDK initialized successfully
```

Instead of:
```
[FIREBASE] No service account found - push notifications disabled
```

---

## 🧪 Testing the Setup

### Test Redis Connection

```powershell
cd backend
python manage.py shell
```

```python
from django.core.cache import cache
cache.set('test_key', 'test_value', 30)
cache.get('test_key')  # Should return 'test_value'
```

### Test Firebase Connection

```powershell
cd backend
python manage.py shell
```

```python
from api.utils.firebase_config import is_firebase_available
is_firebase_available()  # Should return True
```

### Test Push Notification

```python
from api.utils.push_notifications import send_general_notification
from django.contrib.auth.models import User

user = User.objects.first()  # Get a user with FCM token
send_general_notification(
    user=user,
    title="Test Notification",
    body="This is a test",
    notification_type="test"
)
```

---

## 🐳 Docker Setup (Complete)

If you're using Docker, update your `.env` file:

```env
# Redis Configuration (for Docker)
REDIS_URL=redis://redis:6379/0

# Firebase Configuration
FIREBASE_SERVICE_ACCOUNT_PATH=/app/firebase-service-account.json
```

Then mount the Firebase file in `docker-compose.yml`:
```yaml
web:
  volumes:
    - ./backend:/app
    - ./backend/firebase-service-account.json:/app/firebase-service-account.json:ro
```

---

## ❌ Troubleshooting

### Redis Connection Failed

**Problem:** `Redis connection failed - using InMemoryChannelLayer`

**Solutions:**
1. Check Redis is running:
   ```powershell
   # Docker
   docker ps | findstr redis
   
   # WSL
   wsl sudo service redis-server status
   ```

2. Check Redis port is accessible:
   ```powershell
   telnet localhost 6379
   # Or
   Test-NetConnection -ComputerName localhost -Port 6379
   ```

3. Verify environment variables:
   ```powershell
   echo $env:REDIS_HOST
   echo $env:REDIS_PORT
   ```

4. Check firewall isn't blocking port 6379

### Firebase Service Account Not Found

**Problem:** `Firebase service account not found - push notifications disabled`

**Solutions:**
1. Verify file exists:
   ```powershell
   Test-Path backend\firebase-service-account.json
   ```

2. Check file path is correct (should be in `backend/` directory)

3. Verify file permissions (should be readable)

4. Check environment variable if using custom path:
   ```powershell
   echo $env:FIREBASE_SERVICE_ACCOUNT_PATH
   ```

5. Verify JSON file is valid:
   ```powershell
   Get-Content backend\firebase-service-account.json | ConvertFrom-Json
   ```

---

## ✅ Quick Checklist

- [ ] Redis installed and running
- [ ] Redis environment variables set (or using Docker)
- [ ] Django connects to Redis (check startup logs)
- [ ] Firebase Service Account key downloaded
- [ ] Service Account file placed in `backend/firebase-service-account.json`
- [ ] Firebase initialized successfully (check startup logs)
- [ ] Both services tested and working

---

## 📝 Notes

- **Development:** InMemoryChannelLayer is fine for basic development, but Redis is needed for WebSocket features
- **Production:** Both Redis and Firebase are required for full functionality
- **Security:** Never commit `firebase-service-account.json` to git (already in `.gitignore`)

