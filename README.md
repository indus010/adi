# SoulSupport - Mental Health & Wellness Platform

A comprehensive mental health and wellness application built with Django REST Framework backend and Flutter multi-app frontend. The platform provides counselling services, mood tracking, wellness tools, journaling, meditation sessions, and professional guidance resources.

## 📋 Table of Contents

1. [Quick Start](#quick-start)
2. [Project Overview](#project-overview)
3. [Architecture](#architecture)
4. [Setup & Installation](#setup--installation)
5. [Running the Project](#running-the-project)
6. [Features](#features)
7. [WebRTC Implementation](#webrtc-implementation)
8. [Billing System](#billing-system)
9. [Counsellor Credentials](#counsellor-credentials)
10. [Docker Setup](#docker-setup)
11. [API Documentation](#api-documentation)
12. [Testing](#testing)
13. [Deployment](#deployment)
14. [Multi-App Architecture](#multi-app-architecture)
15. [Troubleshooting](#troubleshooting)

---

## 🚀 Quick Start

### Prerequisites
- Python 3.11+
- Flutter 3.24.0+
- Docker (optional, for TURN server and full stack)

### Run Everything (Recommended)
```powershell
# Set execution policy (one time per session)
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass

# Run all apps (opens 3 separate windows)
.\run_all_apps_simple.ps1
```

This starts:
- **Backend**: http://127.0.0.1:8000
- **User App**: Flutter on Chrome
- **Counsellor App**: Flutter on Chrome

**To stop:** Close each window individually.

### Alternative: Docker Setup
```bash
# Build and start all services
docker compose up -d --build

# Run migrations
docker compose exec web python manage.py migrate

# Create superuser
docker compose exec web python manage.py createsuperuser

# View logs
docker compose logs -f
```

---

## 📖 Project Overview

**SoulSupport** is a mental health platform connecting users with counsellors via:
- **Video/Audio Calls** (WebRTC)
- **Real-time Chat** (WebSocket)
- **Wellness Tools** (mood tracking, journaling, meditation)
- **Session Scheduling**
- **Wallet-based Billing** (₹5/min for calls, ₹1/min for chat)

### Apps
- **User App** (`apps/app_user/`) - Patient-facing app (Package ID: `com.soulsupport.user`)
- **Counsellor App** (`apps/app_counsellor/`) - Provider-facing app (Package ID: `com.soulsupport.counsellor`)
- **Common Package** (`packages/common/`) - Shared code (API client, models, widgets)

### Backend
- **Django REST Framework** - API server
- **Django Channels** - WebSocket support
- **PostgreSQL/SQLite** - Database
- **Redis** - Caching & Channels layer
- **Coturn** - TURN server for WebRTC

---

## 🏗️ Architecture

### Multi-App Structure
```
project/
├── backend/              # Django API
├── apps/
│   ├── app_user/        # User app (com.soulsupport.user)
│   └── app_counsellor/  # Counsellor app (com.soulsupport.counsellor)
└── packages/
    └── common/          # Shared code (API client, models, widgets)
```

### Key Components

**Backend:**
- `api/models/` - Database models
- `api/views/` - API endpoints
- `api/consumers_webrtc.py` - WebRTC WebSocket handler
- `api/utils/turn_credentials.py` - TURN server credentials
- `api/utils/billing.py` - Billing utilities

**Frontend:**
- `lib/webrtc/webrtc_manager.dart` - WebRTC connection manager
- `lib/webrtc/webrtc_signaling.dart` - WebSocket signaling
- `lib/screens/video_call_screen.dart` - Call UI

**Common:**
- `lib/api/api_client.dart` - HTTP client with JWT
- `lib/auth/token_manager.dart` - Token storage
- `lib/widgets/` - Shared UI components

---

## ⚙️ Setup & Installation

### 1. Backend Setup

```powershell
cd backend
python -m venv venv
.\venv\Scripts\activate
pip install -r requirements.txt
python manage.py migrate
python manage.py createsuperuser
```

### 2. Flutter Setup

```powershell
# Common package
cd packages/common
flutter pub get

# User app
cd ../../apps/app_user
flutter pub get

# Counsellor app
cd ../app_counsellor
flutter pub get
```

### 3. TURN Server (Optional - for WebRTC)

```bash
# Using Docker
docker compose up -d coturn

# Or configure in backend/api/utils/turn_credentials.py
TURN_SERVER=localhost
TURN_PORT=3478
TURN_SHARED_SECRET=your-secret-key
```

---

## 🏃 Running the Project

### Option 1: All-in-One Script (Recommended)
```powershell
.\run_all_apps_simple.ps1
```

### Option 2: Manual Method

**Terminal 1 - Backend:**
```powershell
cd backend
.\venv\Scripts\activate
python manage.py runserver 0.0.0.0:8000
```

**Terminal 2 - User App:**
```powershell
cd apps/app_user
flutter run -d chrome
```

**Terminal 3 - Counsellor App:**
```powershell
cd apps/app_counsellor
flutter run -d chrome
```

### Available Devices
- **`chrome`** - Chrome browser (default, recommended for development)
- **`windows`** - Windows desktop app
- **`android`** - Android device/emulator (requires setup)
- **`edge`** - Edge browser
- **`web-server`** - Web server mode

---

## ✨ Features

### Authentication & User Management
- ✅ Email-based registration with OTP verification
- ✅ Login with email/username and password
- ✅ Password reset with OTP
- ✅ JWT token authentication (access & refresh tokens)
- ✅ Token refresh
- ✅ User profile management (name, nickname, age, gender, phone)
- ✅ User settings (notifications, dark mode, language, timezone)
- ✅ Dashboard view

### Mood Tracking
- ✅ Daily mood check-in (1-5 scale with half-point precision: 1.0, 1.5, 2.0, ..., 5.0)
- ✅ 3 updates per day limit (timezone-aware reset at midnight)
- ✅ Mood history tracking
- ✅ Mood analytics and trends

### Wallet System
- ✅ Balance tracking in rupees (₹)
- ✅ Recharge functionality
- ✅ Service-based billing:
  - **Calls**: ₹5 per minute, minimum balance ₹100
  - **Chat**: ₹1 per minute, minimum balance ₹50
- ✅ New user welcome bonus: ₹100
- ✅ Insufficient balance warnings

### Wellness Features
- ✅ **Wellness Tasks**: Daily and evening tasks with completion tracking
- ✅ **Journaling**: Wellness journal entries with mood tags
- ✅ **Meditation**: Guided meditation sessions by category
- ✅ **Breathing Exercises**: Interactive breathing exercises with customizable cycle lengths
- ✅ **MindCare Boosters**: Quick wellness activities (breathing, movement, reflection, audio)
- ✅ **Music Tracks**: Mood-based music library

### Counselling Services
- ✅ **Session Scheduling**: Book counselling sessions (minimum 10 minutes ahead, recommended 1 hour)
- ✅ **Expert Connect**: Browse and connect with counsellors
- ✅ **Support Groups**: Join community support groups
- ✅ **Chat Interface**: Real-time chat with counsellors (wallet-based billing)
- ✅ **Video/Audio Calls**: WebRTC-based calls (wallet-based billing)
- ✅ **History Center**: View past sessions and activities

### Analytics & Reports
- ✅ Mood trends (weekly/monthly)
- ✅ Task completion statistics
- ✅ Session attendance tracking
- ✅ Personalized insights

### Content Library
- ✅ Professional guidance resources (articles, podcasts, videos)
- ✅ Meditation sessions by category
- ✅ Music tracks by mood
- ✅ MindCare booster activities

---

## 📞 WebRTC Implementation

### Overview
WebRTC enables video/audio calls between users and counsellors.

### How It Works

1. **User Creates Call**
   - API: `POST /api/calls/create/`
   - Returns: `call_id`, `turn_config`, `websocket_url`

2. **User Connects**
   - WebSocket: `ws://host/ws/webrtc/{call_id}/?token={jwt}`
   - Creates offer → sends via WebSocket

3. **Counsellor Accepts**
   - API: `PATCH /api/calls/{call_id}/accept/`
   - Connects to WebSocket
   - Receives offer → creates answer → sends answer

4. **Connection Established**
   - ICE candidates exchanged
   - Media streams flow
   - Audio/video works

### Key Files

**Backend:**
- `api/consumers_webrtc.py` - WebSocket handler with message replay
- `api/views/call_views.py` - Call API endpoints
- `api/utils/turn_credentials.py` - TURN credentials (cached in Redis)

**Frontend:**
- `lib/webrtc/webrtc_manager.dart` - WebRTC connection manager
- `lib/webrtc/webrtc_signaling.dart` - WebSocket signaling
- `lib/screens/video_call_screen.dart` - Call UI

### Features

✅ **Message Replay** - Handles race conditions (offers sent before callee connects)
✅ **TURN Caching** - Redis-based credential caching (faster responses)
✅ **Platform Detection** - Works on Chrome, Android, iOS (graceful fallback on desktop)
✅ **Audio Fix** - Hidden renderer for audio-only calls on web
✅ **Idempotent Accept** - Counsellor can retry accept without 404 errors

### Audio Playback Fix

**Problem:** Audio tracks received but not playing on web.

**Solution:**
- For audio-only calls: Initialize hidden `RTCVideoRenderer` on web
- For video calls: Renderer handles audio automatically
- Always enable audio tracks explicitly
- Works on all platforms (web, Android, iOS)

---

## 💰 Billing System

### Chat Billing Implementation

Implemented **time-based billing** for chat sessions at **1 rupee per minute** of active conversation time. Money is automatically deducted from the user's wallet when the chat ends.

### Billing Flow

1. **Chat Creation** (`ChatCreateView`)
   - ✅ Check wallet balance (minimum ₹1 required)
   - ✅ Create chat with `status='queued'`
   - ❌ If insufficient balance → Return error

2. **Chat Activation** (User sends message or Counselor accepts)
   - ✅ Set `started_at = now()`
   - ✅ Change `status = 'active'`
   - ⚠️ Log warning if balance is low (but allow activation)

3. **Chat Active** (Conversation ongoing)
   - ⏱️ Duration accumulates based on `started_at` to current time
   - 💰 Estimated cost: `duration_minutes × ₹1/minute`

4. **Chat Ends** (`Chat.save()` triggered)
   - ✅ Calculate final duration: `ended_at - started_at`
   - ✅ Calculate billing: `duration_minutes × ₹1`
   - ✅ Deduct from wallet: `wallet_minutes -= billing_amount`
   - ✅ Mark as billed: `is_billed = True`
   - ❌ If insufficient balance → Log error, mark unpaid

### Billing Calculation Example

```
Chat starts: 10:00:00
Chat ends:   10:15:30

Duration: 15 minutes 30 seconds
Rounded: 16 minutes (rounds up)
Billing: ₹16 (16 minutes × ₹1/minute)

Wallet before: ₹100
Wallet after:  ₹84
```

### Service Rates

| Service | Rate | Minimum Balance |
|---------|------|-----------------|
| **Calls** | ₹5/minute | ₹100 |
| **Chat** | ₹1/minute | ₹50 |

### Error Handling

**Insufficient Balance Scenarios:**

1. **Before Chat Creation:**
   - ✅ Blocked with error message
   - User must recharge wallet

2. **During Active Chat:**
   - ⚠️ Warning logged but chat continues
   - Billing calculated at end

3. **At Chat End (Billing Time):**
   - ❌ If insufficient balance:
     - Billing amount calculated and stored
     - Deduction fails
     - `is_billed = False`
     - Error logged for admin review
   - User can recharge and pay later

---

## 🔑 Counsellor Credentials

### Available Counsellor Accounts

All accounts are **active** and ready to use immediately!

#### Account 1 - General Counsellor
- **Username:** `counsellor`
- **Password:** `counsellor123`
- **Email:** counsellor@soulsupport.com
- **Specialization:** General Counseling
- **Status:** ✅ Active & Available

#### Account 2 - Dr. Sarah
- **Username:** `dr_sarah`
- **Password:** `sarah123`
- **Email:** sarah@soulsupport.com
- **Specialization:** Anxiety and Depression
- **Status:** ✅ Active & Available

#### Account 3 - Dr. John
- **Username:** `dr_john`
- **Password:** `john123`
- **Email:** john@soulsupport.com
- **Specialization:** Stress Management
- **Status:** ✅ Active & Available

### How to Login

1. **Start the counsellor app:**
   ```powershell
   .\run_counsellor.ps1 -d chrome
   ```

2. **Use any of the credentials above** to login

3. All accounts have:
   - ✅ Active status (always on)
   - ✅ Staff privileges
   - ✅ Available for sessions
   - ✅ Full counsellor profile

### Create More Accounts

```powershell
cd backend
python create_counsellor.py --username "your_username" --email "your_email@example.com" --password "your_password" --specialization "Your Specialization"
```

**Example:**
```powershell
python create_counsellor.py --username "dr_emily" --email "emily@soulsupport.com" --password "emily123" --specialization "Family Therapy"
```

⚠️ **Security Reminder:** These are development credentials only! Change passwords for production use.

---

## 🐳 Docker Setup

### Quick Start

1. **Create the `.env` file** (if it doesn't exist):
   ```bash
   cp env.example .env
   ```
   
   Then edit `.env` and update any necessary values (especially `DJANGO_SECRET_KEY` and email credentials).

2. **Build and start all services**:
   ```bash
   docker-compose up --build
   ```

   Or run in detached mode (background):
   ```bash
   docker-compose up -d --build
   ```

3. **Access the application**:
   - Backend API: http://localhost:80 (via Nginx)
   - Direct backend: http://localhost:8000 (exposed internally)
   - TURN server: localhost:3478

### Services

The Docker setup includes:

- **postgres**: PostgreSQL 15 database
- **redis**: Redis 6 for Channels/WebSocket support
- **web**: Django backend with Daphne ASGI server
- **nginx**: Reverse proxy and static file server
- **coturn**: TURN server for WebRTC

### Useful Commands

```bash
# View logs
docker-compose logs -f

# View logs for a specific service
docker-compose logs -f web
docker-compose logs -f postgres

# Stop all services
docker-compose down

# Stop and remove volumes (clean slate)
docker-compose down -v

# Rebuild after code changes
docker-compose up --build

# Run Django management commands
docker-compose exec web python manage.py migrate
docker-compose exec web python manage.py createsuperuser
docker-compose exec web python manage.py shell

# Access database
docker-compose exec postgres psql -U postgres -d soulsupport
```

### Environment Variables

The `.env` file contains all configuration. Key variables:

- `POSTGRES_DB`, `POSTGRES_USER`, `POSTGRES_PASSWORD`: Database credentials
- `REDIS_URL`: Redis connection URL
- `DJANGO_SECRET_KEY`: Django secret key (change this!)
- `EMAIL_HOST_USER`, `EMAIL_HOST_PASSWORD`: Email credentials
- `TURN_SERVER`: TURN server hostname
- `TURN_SHARED_SECRET`: TURN server shared secret

### Ports

- `80` - HTTP (Nginx)
- `443` - HTTPS (Nginx)
- `3478` - STUN/TURN (Coturn)
- `5349` - TURN over TLS (Coturn)
- `49152-65535` - TURN relay ports

---

## 📡 API Documentation

### Authentication Endpoints

#### Register User
```
POST /api/auth/register/
Body: {
  "username": "string",
  "email": "string",
  "password": "string",
  "full_name": "string",
  "nickname": "string",
  "phone": "string",
  "age": integer,
  "gender": "string",
  "otp_token": "string"
}
```

#### Send Registration OTP
```
POST /api/auth/send-otp/
Body: {
  "email": "string"
}
```

#### Verify OTP
```
POST /api/auth/verify-otp/
Body: {
  "email": "string",
  "code": "string"
}
Response: {
  "token": "string"
}
```

#### Login
```
POST /api/auth/token/
Body: {
  "username": "string",  // or email
  "password": "string"
}
Response: {
  "access": "jwt-token",
  "refresh": "refresh-token",
  "role": "user" | "counsellor" | "doctor" | "admin",
  "user_id": 1,
  "username": "user123"
}
```

#### Refresh Token
```
POST /api/auth/token/refresh/
Body: {
  "refresh": "refresh-token"
}
```

### User Profile Endpoints

#### Get Profile
```
GET /api/profile/
Headers: Authorization: Bearer <token>
Response: {
  "username": "string",
  "email": "string",
  "full_name": "string",
  "nickname": "string",
  "phone": "string",
  "age": integer,
  "gender": "string",
  "wallet_minutes": integer,
  "last_mood": decimal,
  "timezone": "string",
  ...
}
```

#### Update Profile
```
PUT /api/profile/
Headers: Authorization: Bearer <token>
Body: {
  "full_name": "string",
  "nickname": "string",
  "phone": "string",
  "age": integer,
  "gender": "string"
}
```

### Mood Tracking Endpoints

#### Update Mood
```
POST /api/mood/
Headers: Authorization: Bearer <token>
Body: {
  "value": 3.5,  // 1.0-5.0 with half-point precision
  "timezone": "string"  // optional
}
Response: {
  "status": "ok",
  "mood": 3.5,
  "updated_at": "2024-01-15T10:30:00Z",
  "updates_used": 1,
  "updates_remaining": 2
}
// Or if limit reached:
Response: {
  "status": "limit_reached",
  "reset_at_local": "ISO datetime",
  "timezone": "string",
  "updates_used": 3,
  "updates_remaining": 0
}
```

#### Get Mood History
```
GET /api/mood/history/
Query Params: ?days=30&start_date=YYYY-MM-DD&end_date=YYYY-MM-DD
```

#### Get Mood Analytics
```
GET /api/mood/analytics/
Response: {
  "overview": {...},
  "trends": {...},
  "distribution": {...},
  "insights": {...}
}
```

### Wallet Endpoints

#### Get Wallet Balance
```
GET /api/wallet/
Headers: Authorization: Bearer <token>
Response: {
  "wallet_minutes": integer,  // Balance in rupees
  "rates": {
    "call": 5,  // ₹5 per minute
    "chat": 1   // ₹1 per minute
  },
  "minimum_balance": {
    "call": 100,  // ₹100 minimum
    "chat": 50    // ₹50 minimum
  }
}
```

#### Recharge Wallet
```
POST /api/wallet/recharge/
Headers: Authorization: Bearer <token>
Body: {
  "minutes": integer  // Amount in rupees
}
Response: {
  "status": "ok",
  "wallet_minutes": integer
}
```

### Call Endpoints

#### Create Call
```
POST /api/calls/create/
Headers: Authorization: Bearer <token>
Body: {
  "call_type": "video" | "audio"
}
Response: {
  "call_id": 123,
  "turn_config": {...},
  "websocket_url": "ws://host/ws/webrtc/123/?token=..."
}
```

#### Accept Call
```
PATCH /api/calls/{call_id}/accept/
Headers: Authorization: Bearer <token>
```

#### End Call
```
POST /api/calls/{call_id}/end/
Headers: Authorization: Bearer <token>
```

#### Get TURN Credentials
```
GET /api/calls/turn-credentials/
Headers: Authorization: Bearer <token>
```

### WebSocket

#### WebRTC Signaling
```
ws://host/ws/webrtc/{call_id}/?token={jwt}
```

---

## 🧪 Testing

### WebRTC Testing

**Prerequisites:**
- Backend running on port 8000
- TURN server configured (for NAT traversal)
- Two devices/browsers
- Camera and microphone permissions

**Test Flow:**
1. User creates call → appears in counsellor queue
2. Counsellor accepts → both connect
3. Verify audio/video works
4. Test controls (mute, video toggle, speaker)
5. End call → verify cleanup

**Network Scenarios:**
- **Same network** (Wi-Fi) - May use STUN only, fast connection
- **Different networks** - Requires TURN, connection may take 5-10 seconds
- **Mobile data** - Requires TURN, quality depends on signal

**Physical Device Testing Checklist:**
- [ ] Camera/microphone permissions granted
- [ ] Backend accessible from device
- [ ] TURN server accessible
- [ ] WebSocket connection works
- [ ] Audio/video quality acceptable
- [ ] Controls work (mute, video, speaker, switch camera)
- [ ] Call timer updates correctly
- [ ] Call ends properly
- [ ] No memory leaks (test multiple calls)

### API Testing

```bash
# Get TURN credentials
curl -H "Authorization: Bearer TOKEN" \
  http://localhost:8000/api/calls/turn-credentials/

# Create call
curl -X POST -H "Authorization: Bearer TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"call_type": "video"}' \
  http://localhost:8000/api/calls/create/

# Accept call (counsellor)
curl -X PATCH -H "Authorization: Bearer TOKEN" \
  http://localhost:8000/api/calls/1/accept/
```

### Backend Tests
```powershell
cd backend
python manage.py test
python manage.py test api.tests
```

### Flutter Tests
```powershell
cd apps/app_user
flutter test

cd ../app_counsellor
flutter test
```

---

## 🚢 Deployment

### Docker Setup (Recommended)

**Quick Start:**
```bash
# Build and start all services
docker compose up -d --build

# Run migrations
docker compose exec web python manage.py migrate

# Create superuser
docker compose exec web python manage.py createsuperuser

# View logs
docker compose logs -f
```

**Services:**
- **PostgreSQL** - Database
- **Redis** - Channel layer & caching
- **Django (Daphne)** - ASGI server
- **Nginx** - Reverse proxy
- **Coturn** - TURN server

### Backend Deployment

**Production Settings:**
```python
DEBUG = False
SECRET_KEY = os.environ.get('SECRET_KEY')
ALLOWED_HOSTS = ['your-domain.com']
CORS_ALLOWED_ORIGINS = ['https://your-frontend.com']
```

**Environment Variables:**
```bash
TURN_SERVER=your-turn-server.com
TURN_SHARED_SECRET=your-secret-key
REDIS_HOST=redis
REDIS_PORT=6379
```

**TURN Server Configuration:**
- Edit `deploy/coturn/turnserver.conf`
- Set `external-ip` to your public IP
- Generate `static-auth-secret`: `openssl rand -hex 32`
- Configure `realm` to your domain

### Flutter Apps

**Build Commands:**
```bash
# Android
flutter build appbundle --release

# iOS
flutter build ios --release

# Web
flutter build web --release
```

**App Store Deployment:**
- User App: `com.soulsupport.user`
- Counsellor App: `com.soulsupport.counsellor`
- Separate listings on Google Play & App Store

---

## 🏗️ Multi-App Architecture

### Overview

Multi-app architecture allows you to build **multiple independent Flutter applications** from a **single codebase repository** while maintaining:

- ✅ **Separate app store listings** (Google Play, Apple App Store)
- ✅ **Independent versioning** (different release schedules)
- ✅ **Shared codebase** (common business logic, API clients, models)
- ✅ **Independent deployment** (deploy one app without affecting others)
- ✅ **Role-based user experiences** (different UIs for different user types)

### Project Structure

```
project/
├── backend/                    # Django Backend
│   ├── api/                    # Main API app
│   ├── core/                   # Django project settings
│   └── manage.py
│
├── apps/                       # Flutter Applications
│   ├── app_user/               # User App (App A)
│   │   ├── lib/
│   │   ├── android/           # applicationId: "com.soulsupport.user"
│   │   └── ios/               # Bundle ID: com.soulsupport.user
│   │
│   └── app_counsellor/         # Counsellor App (App B)
│       ├── lib/
│       ├── android/           # applicationId: "com.soulsupport.counsellor"
│       └── ios/               # Bundle ID: com.soulsupport.counsellor
│
└── packages/                   # Shared Dart Packages
    └── common/                # Common Package
        ├── lib/
        │   ├── api/           # API client
        │   ├── models/        # Data models
        │   ├── auth/          # Authentication
        │   └── utils/        # Utilities
        └── pubspec.yaml
```

### Code Sharing Strategy

#### ✅ Share These:
1. **API Client** - HTTP request handling, token management
2. **Data Models** - User, Session, Message models
3. **Authentication** - Token storage/retrieval, refresh logic
4. **WebSocket Client** - Connection management
5. **Utilities** - Date/time formatting, validation

#### ❌ Don't Share These:
1. **App-Specific Screens** - Each app has its own UI
2. **App-Specific Services** - Business logic unique to each app
3. **App Configuration** - App names, icons, colors

### Android Package IDs

#### `apps/app_user/android/app/build.gradle`:
```gradle
namespace = "com.soulsupport.user"
applicationId = "com.soulsupport.user"
```

#### `apps/app_counsellor/android/app/build.gradle.kts`:
```kotlin
namespace = "com.soulsupport.counsellor"
applicationId = "com.soulsupport.counsellor"
```

### iOS Bundle IDs

#### `apps/app_user/ios/Runner/Info.plist`:
```xml
<key>CFBundleIdentifier</key>
<string>com.soulsupport.user</string>
```

#### `apps/app_counsellor/ios/Runner/Info.plist`:
```xml
<key>CFBundleIdentifier</key>
<string>com.soulsupport.counsellor</string>
```

### Using Common Package

In each app's `pubspec.yaml`:
```yaml
dependencies:
  flutter:
    sdk: flutter
  common:
    path: ../../packages/common
```

In app code:
```dart
import 'package:common/api/api_client.dart';
import 'package:common/auth/token_manager.dart';
```

---

## 🐛 Troubleshooting

### Execution Policy Error

If you see "cannot be loaded. The file is not digitally signed":

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
```

This only affects the current PowerShell session.

### Backend Issues

**Port 8000 in use:**
```powershell
netstat -ano | findstr :8000
taskkill /PID <PID> /F
```

**Migration errors:**
```bash
python manage.py migrate --run-syncdb
```

**Python virtualenv not found:**
```powershell
cd backend
python -m venv venv
.\venv\Scripts\activate
pip install -r requirements.txt
python manage.py migrate
```

### Flutter Issues

**Build errors:**
```bash
flutter clean
flutter pub get
flutter run
```

**Import errors:**
- Verify `packages/common` is set up
- Run `flutter pub get` in all apps:
  ```powershell
  cd packages/common && flutter pub get
  cd ../../apps/app_user && flutter pub get
  cd ../app_counsellor && flutter pub get
  ```

**No devices found:**
```powershell
# Check available devices
flutter devices

# For Chrome, ensure Chrome is installed
# For Android, ensure device/emulator is connected
```

### WebRTC Issues

**No audio:**
- Check permissions (camera/microphone)
- Verify audio tracks are enabled
- Check browser console for errors
- Ensure renderer is initialized for audio-only calls

**Connection fails:**
- Verify TURN server is running
- Check TURN credentials are valid
- Verify firewall allows ports 3478, 50000-50100 (UDP range for Windows)
- Check WebSocket connection

**Race condition (caller connects first):**
- ✅ Fixed with message replay in backend
- Backend stores and replays missed offers/answers

### Docker Issues

**Database connection issues:**
- Ensure PostgreSQL service is healthy: `docker-compose ps`
- Check logs: `docker-compose logs postgres`

**Redis connection issues:**
- Check Redis is running: `docker-compose logs redis`
- Verify REDIS_URL in `.env` matches the service name

**Port conflicts:**
If ports 80, 443, or 3478 are already in use, modify the port mappings in `docker-compose.yml`.

**Windows UDP Port Binding Error:**
If you see `bind: An attempt was made to access a socket in a way forbidden by its access permissions`:

This is a Windows-specific issue where Docker can't bind to large UDP port ranges. The configuration has been updated to use a smaller port range (50000-50100) instead of the full range (49152-65535).

**Solutions:**
1. ✅ **Already fixed** - The `docker-compose.yml` now uses port range `50000-50100` instead of `49152-65535`
2. If you still encounter issues, you can exclude the port range from Windows reserved ports (requires admin):
   ```powershell
   # Run PowerShell as Administrator
   netsh int ipv4 add excludedportrange protocol=udp startport=50000 numberofports=101
   ```
3. Or run Docker Desktop as Administrator
4. Alternatively, you can disable Coturn if WebRTC is not needed:
   ```yaml
   # Comment out the coturn service in docker-compose.yml
   ```

### API Connection Issues

**Backend not reachable from Flutter:**
- Check backend is running: `http://localhost:8000/api/`
- For Android emulator, use `http://10.0.2.2:8000/api`
- Check CORS settings in `settings.py`
- Verify firewall isn't blocking port 8000

**JWT Token Expired:**
- Tokens auto-refresh on 401
- Check token storage in shared preferences
- Verify `SIMPLE_JWT` settings in `settings.py`

---

## 📝 Additional Notes

### Wallet System Details
- New users receive ₹100 welcome bonus
- Balance stored as `wallet_minutes` (represents rupees)
- Minimum balances enforced before service start
- Real-time deduction on session completion

### Mood Tracking Details
- Updates limited to 3 per day
- Resets at midnight in user's timezone
- Half-point precision (1.0, 1.5, 2.0, ..., 5.0)
- Timezone stored in user profile

### Session Scheduling
- Minimum 10 minutes ahead required
- Recommended 1 hour ahead
- Validation on both frontend and backend
- Timezone-aware scheduling

### Nickname System
- Collected during registration
- Shown to counsellors/doctors instead of full name
- Editable in profile settings
- Used in all user-facing displays

### WebRTC Notes
- **WebRTC** works on Chrome, Android, iOS (not Windows desktop)
- **TURN server** required for NAT traversal in production
- **Message replay** handles race conditions automatically
- **TURN credentials** cached in Redis (55 min TTL)
- **Audio** works via hidden renderer on web for audio-only calls

---

## 📄 License

[Specify your license here]

## 👥 Contributors

[Add contributor information]

## 📞 Support

For issues, questions, or contributions, please [create an issue] or [contact support].

---

**Last Updated:** 2025-01-07
**Version:** 1.0.0
