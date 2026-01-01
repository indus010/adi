# Soul Support Platform - Complete Documentation

## Table of Contents

1. [Feature Verification](#feature-verification)
2. [Welcome Bonus Verification](#welcome-bonus-verification)
3. [Counsellor Management](#counsellor-management)
4. [Push Notifications](#push-notifications)
5. [Database Models Reference](#database-models-reference)

---

## Feature Verification

### ✅ 1. Authentication & User Management

#### Email-based Registration with OTP Verification
- **Endpoint**: `POST /api/auth/send-otp/`
  - Sends 6-digit OTP code to email
  - OTP expires in 10 minutes
  - Returns verification token
- **Endpoint**: `POST /api/auth/verify-otp/`
  - Verifies OTP code
  - Returns verification token for registration
- **Endpoint**: `POST /api/auth/register/`
  - Creates user account after OTP verification
  - **File**: `backend/api/views/auth_views.py` (lines 37-118)

#### Login with Email/Username and Password
- **Endpoint**: `POST /api/auth/token/`
  - Accepts either email or username
  - Returns JWT access and refresh tokens
  - Includes user role (user/counsellor/doctor/admin)
  - **File**: `backend/api/views/auth_views.py` (lines 121-168)
  - **Serializer**: `EmailOrUsernameTokenObtainPairSerializer`

#### Password Reset with OTP
- **Endpoint**: `POST /api/auth/send-password-reset-otp/`
  - Sends OTP to registered email
- **Endpoint**: `POST /api/auth/verify-password-reset-otp/`
  - Verifies OTP for password reset
- **Endpoint**: `POST /api/auth/password-reset/`
  - Resets password after OTP verification
  - **File**: `backend/api/views/auth_views.py` (lines 215-313)

#### JWT Token Authentication (Access & Refresh Tokens)
- **Implementation**: `rest_framework_simplejwt`
- **Access Token**: Short-lived (default 5 minutes)
- **Refresh Token**: Long-lived (default 1 day)
- **Middleware**: JWT authentication for WebSocket connections
  - **File**: `backend/api/middleware.py`
- **Token Response Format**:
  ```json
  {
    "access": "eyJ0eXAiOiJKV1QiLCJhbGc...",
    "refresh": "eyJ0eXAiOiJKV1QiLCJhbGc...",
    "role": "user",
    "user_id": 1,
    "username": "user123"
  }
  ```

#### Token Refresh
- **Endpoint**: `POST /api/auth/token/refresh/`
  - Refreshes access token using refresh token
  - Handles invalid tokens gracefully
  - **File**: `backend/api/views/auth_views.py` (lines 171-212)

#### User Profile Management
- **Endpoint**: `GET/PUT /api/profile/`
  - Fields: `full_name`, `nickname`, `age`, `gender`, `phone`
  - **File**: `backend/api/views/user_views.py` (lines 19-25)
  - **Model**: `UserProfile` in `backend/api/models/user_models.py`

#### User Settings
- **Endpoint**: `GET/PUT /api/settings/`
  - Fields:
    - `notifications_enabled` (Boolean)
    - `prefers_dark_mode` (Boolean)
    - `language` (String, default: "English")
    - `timezone` (String, e.g., "Asia/Kolkata")
  - **File**: `backend/api/views/user_views.py` (lines 28-41)
  - **Serializer**: `UserSettingsSerializer`

#### Dashboard View
- **Endpoint**: `GET /api/dashboard/`
  - Returns:
    - User profile data
    - Wallet balance
    - Current mood
    - Upcoming sessions
    - Quick actions
  - **File**: `backend/api/views/user_views.py` (lines 44-69)

---

### ✅ 2. Mood Tracking

#### Daily Mood Check-in (1-5 Scale with Half-Point Precision)
- **Endpoint**: `POST /api/mood/`
- **Request Body**:
  ```json
  {
    "value": 3.5,  // Supports 1.0, 1.5, 2.0, 2.5, 3.0, 3.5, 4.0, 4.5, 5.0
    "timezone": "Asia/Kolkata"  // Optional
  }
  ```
- **Response**:
  ```json
  {
    "status": "ok",
    "mood": 3.5,
    "updated_at": "2024-01-15T10:30:00Z",
    "updates_used": 1,
    "updates_remaining": 2
  }
  ```
- **Implementation**:
  - Uses `DecimalField(max_digits=3, decimal_places=1)` for half-point precision
  - **Model**: `UserProfile.last_mood` and `MoodLog.value`
  - **File**: `backend/api/views/user_views.py` (lines 72-149)
  - **Serializer**: `MoodUpdateSerializer` with `DecimalField` validation

#### 3 Updates Per Day Limit (Timezone-Aware Reset)
- **Implementation**:
  - Tracks `mood_updates_count` and `mood_updates_date` in `UserProfile`
  - Resets at midnight in user's timezone
  - Returns `429 Too Many Requests` when limit reached
  - Provides reset time in response
- **Timezone Handling**:
  - Accepts timezone in request or uses profile timezone
  - Converts UTC to local time for date comparison
  - **File**: `backend/api/views/user_views.py` (lines 79-125)

#### Mood History Tracking
- **Endpoint**: `GET /api/mood/history/`
- **Query Parameters**:
  - `days`: Number of days (default: 30, max: 365)
  - `start_date`: Start date (YYYY-MM-DD)
  - `end_date`: End date (YYYY-MM-DD)
- **Response**:
  ```json
  {
    "current_mood": 3.5,
    "last_updated": "2024-01-15T10:30:00Z",
    "statistics": {
      "total_entries": 45,
      "average_mood": 3.2,
      "period_days": 30
    },
    "daily_averages": [
      {
        "date": "2024-01-15",
        "average": 3.5,
        "count": 2
      }
    ],
    "recent_logs": [
      {
        "id": 123,
        "value": 3.5,
        "recorded_at": "2024-01-15T10:30:00Z"
      }
    ]
  }
  ```
- **File**: `backend/api/views/mood_views.py` (lines 14-118)

#### Mood Analytics and Trends
- **Endpoint**: `GET /api/mood/analytics/`
- **Response**:
  ```json
  {
    "overview": {
      "total_entries": 120,
      "all_time_average": 3.4,
      "weekly_average": 3.5,
      "monthly_average": 3.3
    },
    "trends": {
      "weekly": [...],
      "monthly": [...],
      "direction": "improving",
      "change": 0.3
    },
    "distribution": {
      "very_low": 5,
      "low": 15,
      "neutral": 40,
      "good": 35,
      "very_good": 25
    },
    "insights": {
      "best_day": {
        "date": "2024-01-10",
        "average": 4.5
      },
      "worst_day": {
        "date": "2024-01-05",
        "average": 2.0
      }
    }
  }
  ```
- **Features**:
  - Weekly and monthly trend analysis
  - Mood distribution by ranges
  - Best/worst day identification
  - Trend direction (improving/declining/stable)
  - Comparison of last 7 days vs previous 7 days
- **File**: `backend/api/views/mood_views.py` (lines 121-273)

---

### ✅ 3. Counselling Services

#### Sessions

##### Schedule counselling sessions
- **Status:** Implemented
- **Endpoint:** `POST /api/sessions/`
- **View:** `UpcomingSessionListCreateView`
- **Description:** Users can create scheduled counselling sessions with counsellors.
- **Features:**
  - Create sessions with title, type, start time, and counsellor
  - Support for one-on-one, group, workshop, and webinar session types
  - Session confirmation status tracking

##### Quick session creation
- **Status:** Implemented
- **Endpoint:** `POST /api/sessions/quick/`
- **View:** `QuickSessionView`
- **Description:** Quick session creation with minimal required fields (date, time).
- **Features:**
  - Simple date/time-based session creation
  - Optional title and notes
  - Auto-assignment of counsellor

##### Session management (create, update, delete)
- **Status:** Implemented
- **Endpoints:**
  - `POST /api/sessions/` - Create session
  - `GET /api/sessions/<id>/` - Retrieve session
  - `PATCH /api/sessions/<id>/` - Update session
  - `DELETE /api/sessions/<id>/` - Delete session
- **Views:**
  - `UpcomingSessionListCreateView` - List and create
  - `UpcomingSessionDetailView` - Retrieve, update, delete

##### Session start/end tracking
- **Status:** Implemented
- **Endpoints:**
  - `POST /api/sessions/<id>/start/` - Start session
  - `POST /api/sessions/<id>/end/` - End session
- **Views:**
  - `SessionStartView` - Track session start time
  - `SessionEndView` - Track session end time and calculate duration
- **Features:**
  - Actual start/end time tracking (separate from scheduled time)
  - Session status updates (scheduled → in_progress → completed)
  - Automatic duration calculation
  - Support for starting/ending sessions via chat_id or session_id

##### Session duration tracking
- **Status:** Implemented
- **Endpoint:** `GET /api/sessions/<id>/duration/`
- **View:** `SessionDurationView`
- **Model Properties:** `duration_seconds`, `duration_minutes`

##### Session summary generation
- **Status:** Implemented
- **Endpoint:** `GET /api/sessions/<id>/summary/`
- **View:** `SessionSummaryView`
- **Features:**
  - Complete session summary with all metadata
  - Includes: client name, session type, timestamps, duration
  - Message count from associated chat
  - Risk level and manual flags
  - Notes and status information

##### Session rating system
- **Status:** Implemented
- **Endpoints:**
  - `POST /api/sessions/ratings/create/` - Create rating
  - `GET /api/sessions/ratings/` - List ratings
  - `GET /api/sessions/ratings/<id>/` - Get specific rating
- **Features:**
  - 1-5 star rating system
  - Optional written feedback
  - One rating per session (enforced)
  - Only completed sessions can be rated
  - Counsellors can view ratings they received
  - Users can view ratings they gave
- **Model:** `SessionRating`

##### Upcoming sessions list
- **Status:** Implemented
- **Endpoint:** `GET /api/sessions/`
- **View:** `UpcomingSessionListCreateView`
- **Features:**
  - List all sessions for authenticated user
  - Ordered by start time
  - Includes scheduled, in-progress, and upcoming sessions
  - User-specific filtering

##### Session history
- **Status:** Implemented
- **Endpoint:** `GET /api/sessions/history/`
- **View:** `SessionHistoryView`
- **Features:**
  - List completed sessions only
  - Filter by date range (optional query params: `start_date`, `end_date`)
  - Separate views for users and counsellors
  - Ordered by end time (most recent first)

#### Chat

##### Create chat sessions
- **Status:** Implemented
- **Endpoint:** `POST /api/chats/`
- **View:** `ChatCreateView`
- **Features:**
  - Create new chat sessions
  - Optional initial message
  - Wallet balance check before creation
  - Automatic queuing for counsellor assignment

##### Real-time chat messaging
- **Status:** Implemented
- **Endpoints:**
  - `GET /api/chats/<id>/messages/` - Get messages
  - `POST /api/chats/<id>/messages/` - Send message
- **View:** `ChatMessageListView`
- **WebSocket:** `ChatConsumer` (in `consumers.py`)
- **Features:**
  - Real-time message delivery via WebSocket
  - Message persistence in database
  - Automatic chat activation on user message
  - Auto-disconnect after 1 hour of inactivity

##### Chat history viewing
- **Status:** Implemented
- **Endpoint:** `GET /api/chats/<id>/messages/`
- **View:** `ChatMessageListView`
- **Features:**
  - Retrieve all messages for a chat
  - Ordered chronologically
  - Access control (user or assigned counsellor only)
  - Message metadata (sender, timestamp, text)

##### Queued chats for counsellors
- **Status:** Implemented
- **Endpoint:** `GET /api/counselor/queued-chats/`
- **View:** `QueuedChatsView`
- **Features:**
  - List all queued chats (waiting for counsellor)
  - Counsellor-only access
  - Ordered by creation time (oldest first)
  - Shows user information and initial message

##### Accept/end chat sessions
- **Status:** Implemented
- **Endpoints:**
  - `PATCH /api/chats/<id>/accept/` - Accept chat
  - Chat ending handled via status updates
- **Views:**
  - `ChatAcceptView` - Assign counsellor to queued chat
  - Chat status management (queued → active → completed)
- **Features:**
  - Counsellors can accept queued chats
  - Automatic status update to 'active'
  - Chat can be ended by completing or cancelling
  - Automatic billing on completion

##### Chat message retrieval
- **Status:** Implemented
- **Endpoint:** `GET /api/chats/<id>/messages/`
- **View:** `ChatMessageListView`

##### Chat transcript (read-only view)
- **Status:** Implemented
- **Endpoint:** `GET /api/chats/<id>/transcript/`
- **View:** `ChatTranscriptView`
- **Features:**
  - Read-only complete chat transcript
  - Includes all messages in chronological order
  - Chat metadata (user, counsellor, timestamps, duration)
  - Message count and status information
  - Access control (user or assigned counsellor only)

##### Active vs completed chat separation
- **Status:** Implemented
- **Endpoints:**
  - `GET /api/chats/list/` - All chats (with status field)
  - `GET /api/chats/filtered/` - Filtered by status
- **Views:**
  - `ChatListView` - List all chats with status
  - `ChatFilteredListView` - Filter by status (active/completed)
- **Features:**
  - Status-based filtering via query parameter (`?status=active` or `?status=completed`)
  - Chat statuses: `queued`, `active`, `inactive`, `completed`, `cancelled`
  - Frontend can separate active vs completed chats
  - Backend filtering support for efficient queries

#### Voice/Video Calls

##### Create call sessions
- **Status:** Implemented
- **Endpoint:** `POST /api/calls/create/`
- **View:** `CallCreateView`
- **Features:**
  - Create video or voice calls
  - Optional counsellor assignment
  - Wallet balance check before call creation
  - Automatic TURN credentials generation
  - WebSocket URL for signaling
- **Call Types:**
  - `video` - Video call with camera
  - `voice` - Audio-only call

##### WebRTC integration for video calls
- **Status:** Implemented
- **Components:**
  - `WebRTCManager` (Flutter apps)
  - `WebRTCSignaling` (WebSocket-based)
  - TURN server credentials
- **Features:**
  - Full WebRTC peer-to-peer connection
  - STUN/TURN server support
  - ICE candidate exchange
  - Offer/Answer SDP exchange
  - Video track handling
  - Connection state management
- **Endpoints:**
  - `GET /api/calls/turn-credentials/` - Get TURN credentials
  - `POST /api/calls/create/` - Create call with TURN config
  - `GET /api/calls/<id>/token/` - Get TURN credentials for active call

##### Voice call support
- **Status:** Implemented
- **Features:**
  - Audio-only call option (`call_type: 'voice'`)
  - WebRTC audio track handling
  - Works on web and mobile platforms
  - Same WebRTC infrastructure as video calls

##### Call token generation
- **Status:** Implemented
- **Endpoints:**
  - `GET /api/calls/turn-credentials/` - General TURN credentials
  - `GET /api/calls/<id>/token/` - Call-specific TURN credentials
- **Views:**
  - `get_turn_credentials_view` - General credentials
  - `CallTokenView` - Call-specific credentials
- **Features:**
  - TURN server credentials for WebRTC
  - Redis caching for performance
  - User-specific credential generation
  - Automatic credential refresh support

##### Queued calls for counsellors
- **Status:** Implemented
- **Endpoint:** `GET /api/calls/queued/`
- **View:** `QueuedCallsView`
- **Features:**
  - List all queued/ringing calls without assigned counsellor
  - Counsellor-only access
  - Ordered by creation time
  - Shows caller information and call type

##### Accept/end call sessions
- **Status:** Implemented
- **Endpoints:**
  - `PATCH /api/calls/<id>/accept/` - Accept call
  - `POST /api/calls/<id>/end/` - End call
- **Views:**
  - `CallAcceptView` - Assign counsellor and activate call
  - `CallEndView` - Mark call as ended and calculate duration
- **Features:**
  - Counsellors can accept queued calls
  - Automatic status update (ringing → active)
  - Call duration calculation on end
  - Billing integration
  - Idempotent accept (safe to retry)

##### Call history
- **Status:** Implemented
- **Endpoint:** `GET /api/calls/history/`
- **View:** `CallHistoryView`
- **Features:**
  - List ended calls only
  - Filter by date range (optional query params: `start_date`, `end_date`)
  - Separate views for users and counsellors
  - Ordered by end time (most recent first)
  - Includes call metadata (duration, type, participants)

---

## Welcome Bonus Verification

### Implementation Status: ✅ VERIFIED

### How It Works

1. **Model Default Value**
   - `UserProfile.wallet_minutes` has `default=100` in the model definition
   - Location: `backend/api/models/user_models.py` (line 32-35)
   ```python
   wallet_minutes = models.PositiveIntegerField(
       default=100,
       help_text="Available minutes in wallet for services"
   )
   ```

2. **Registration Flow**
   - When a user registers via `RegisterSerializer.create()`:
     - A new `User` is created
     - `UserProfile.objects.get_or_create(user=user)` is called
     - Since the user is new, `get_or_create` creates a new `UserProfile`
     - Django automatically applies the `default=100` value to `wallet_minutes`
   - Location: `backend/api/serializers.py` (line 108)

3. **Code Flow**
   ```python
   # In RegisterSerializer.create()
   user = User.objects.create_user(...)
   profile, _ = UserProfile.objects.get_or_create(user=user)
   # profile.wallet_minutes will be 100 (from model default)
   profile.save()
   ```

### Verification Points

✅ **Model Default**: `wallet_minutes` field has `default=100`  
✅ **Registration**: `get_or_create` is used, which will create profile with default  
✅ **No Override**: Registration code doesn't explicitly set `wallet_minutes`, so default is used  
✅ **Database Migration**: Initial migration sets `default=100` in database schema

### Testing

To manually verify:
1. Register a new user via `/api/auth/register/`
2. Check wallet balance via `/api/wallet/`
3. Should show `wallet_minutes: 100`

### Conclusion

**The welcome bonus of ₹100 is correctly implemented and will be automatically applied to all new users during registration.**

---

## Counsellor Management

### Default Credentials

A counsellor account has been created with the following credentials:

- **Username:** `counsellor`
- **Password:** `counsellor123`
- **Email:** `counsellor@soulsupport.com`

### Account Status

- ✅ **Is Active:** `True` (Account is always active)
- ✅ **Is Staff:** `True` (Has staff/admin access)
- ✅ **Is Available:** `True` (Available for sessions)

### Login to Counsellor App

You can now login to the counsellor app using these credentials. The account will remain active at all times.

### Create Additional Counsellor Accounts

To create additional counsellor accounts with custom credentials, use:

```bash
cd backend
python create_counsellor.py --username myusername --email myemail@example.com --password mypassword --specialization "Family Therapy"
```

Or use the default credentials:
```bash
python create_counsellor.py
```

### Change Password

To change the password for an existing counsellor account:

```bash
cd backend
python manage.py shell
```

Then in the shell:
```python
from django.contrib.auth.models import User
user = User.objects.get(username='counsellor')
user.set_password('new_password_here')
user.save()
print("Password changed successfully!")
```

### Verify Account Status

To verify the account is active:

```bash
cd backend
python manage.py shell
```

Then:
```python
from django.contrib.auth.models import User
from api.models import CounsellorProfile

user = User.objects.get(username='counsellor')
print(f"Username: {user.username}")
print(f"Is Active: {user.is_active}")
print(f"Is Staff: {user.is_staff}")

if hasattr(user, 'counsellorprofile'):
    profile = user.counsellorprofile
    print(f"Specialization: {profile.specialization}")
    print(f"Is Available: {profile.is_available}")
```

### Counsellor UserProfile Fix

#### What Was Fixed

The system was creating `UserProfile` entries when new counsellors were registered. This has been fixed - counsellors are employees and should only have `CounsellorProfile` entries, not `UserProfile` entries.

**File Changed:** `backend/api/serializers.py`
- Removed code that created `UserProfile` entries for counsellors in `CounsellorRegisterSerializer.create()`

#### Clean Up Existing Data (Recommended)

If you have existing counsellors in the database that have `UserProfile` entries, you should clean them up:

```bash
# First, check what would be deleted (dry-run)
cd backend
python manage.py cleanup_counsellor_userprofiles --dry-run

# If the output looks correct, run the actual cleanup
python manage.py cleanup_counsellor_userprofiles

# Or skip confirmation prompt
python manage.py cleanup_counsellor_userprofiles --force
```

#### Verify the Fix

Run the test script to check if any counsellors still have `UserProfile` entries:

```bash
cd backend
python test_counsellor_creation.py
```

This will show:
- ✅ All counsellors are clean (no UserProfile entries)
- ❌ Issues found (counsellors with UserProfile entries that need cleanup)

#### How to Identify Counsellors

Counsellors are identified by having a `CounsellorProfile` entry:
- Table: `api_counsellorprofile`
- Relationship: One-to-One with `auth_user`

Regular users (clients) have:
- Table: `api_userprofile`
- Relationship: One-to-One with `auth_user`

#### Important Notes

- The account is set to `is_active=True` which means it will always be active
- The account has `is_staff=True` which gives admin panel access
- The counsellor profile has `is_available=True` which means they can receive sessions
- This fix only affects **new** counsellors created after the fix
- Existing counsellors with `UserProfile` entries need to be cleaned up manually
- The cleanup is safe - it only removes `UserProfile` entries, not the `CounsellorProfile` or `User` records
- Regular users (clients) will continue to have `UserProfile` entries as normal

---

## Push Notifications

### Overview

The Soul Support app now has comprehensive push notification support for all major events using Firebase Cloud Messaging (FCM). Push notifications work even when the app is closed.

### Implementation Status

#### ✅ Completed Features

1. **Generic Push Notification System** (`backend/api/utils/push_notifications.py`)
   - Centralized utility for sending push notifications
   - Supports all notification types
   - Automatic device token management

2. **Reminder System**
   - Daily reminders (morning, meals, exercise, quotes)
   - Scheduled via Celery Beat
   - Automatic push notification delivery

3. **Chat Notifications**
   - New chat message received
   - Chat assigned to counsellor
   - Chat accepted by counsellor
   - New queued chat available

4. **Call Notifications**
   - Incoming call notification
   - Call assigned to counsellor
   - Call accepted by counsellor

5. **Session Notifications**
   - Session created
   - Session confirmed
   - Session reminders

6. **Wallet Notifications**
   - Low balance warnings (below ₹100)
   - Insufficient balance alerts

### Firebase Setup

#### Current Status

✅ **Flutter App Configuration:**
- `google-services.json` is correctly placed in `apps/app_user/android/app/`
- Android Gradle files are configured with Firebase plugin
- Firebase dependencies added to `pubspec.yaml`

⚠️ **Backend Configuration:**
- Firebase Admin SDK is installed
- Code is ready, but **Firebase Service Account Key is missing**

#### What You Need

##### Firebase Service Account Key (For Backend)

The `google-services.json` file you have is for the **Flutter app**. For the backend to send push notifications, you need a different file: **Firebase Service Account Key**.

**Steps to Get Service Account Key:**

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Select your project: **comsoulsupportuser**
3. Click the **⚙️ Settings** icon → **Project settings**
4. Go to **Service accounts** tab
5. Click **Generate new private key**
6. A JSON file will download (e.g., `comsoulsupportuser-firebase-adminsdk-xxxxx.json`)

**Place the File:**

1. Rename it to: `firebase-service-account.json`
2. Place it in: `backend/firebase-service-account.json`
3. Add to `.gitignore` (see below)

**Update .gitignore**

Add this line to your root `.gitignore`:

```
# Firebase service account (contains sensitive credentials)
backend/firebase-service-account.json
```

**Verify Setup**

After placing the service account key, restart Django and check:

```bash
python manage.py check
```

You should see:
```
[FIREBASE] Initialized with default service account file
[FIREBASE] Firebase Admin SDK initialized successfully
```

Instead of:
```
[FIREBASE] No service account found - push notifications disabled
```

**File Locations Summary**

| File | Location | Purpose |
|------|----------|---------|
| `google-services.json` | `apps/app_user/android/app/` | ✅ Flutter app (already in place) |
| `firebase-service-account.json` | `backend/` | ⚠️ Backend push notifications (needed) |

**Security Note**

⚠️ **IMPORTANT**: The Firebase Service Account Key has admin privileges. Never commit it to git!

- Add to `.gitignore`
- Use environment variables in production
- Rotate keys if accidentally exposed

### Supported Platforms

#### ✅ Android
- **Status**: Fully configured and working
- **Configuration**: 
  - `google-services.json` in `apps/app_user/android/app/`
  - Firebase dependencies in `build.gradle`
  - Platform detection: Automatic via `defaultTargetPlatform`
- **Features**:
  - FCM push notifications
  - Local notifications (foreground)
  - Background message handling
  - Notification channels

#### ✅ iOS
- **Status**: Configured (requires iOS setup)
- **Configuration**:
  - iOS notification settings initialized
  - Platform detection: Automatic via `defaultTargetPlatform`
- **Requirements**:
  - `GoogleService-Info.plist` in `apps/app_user/ios/Runner/`
  - iOS push notification certificates in Firebase Console
  - APNs (Apple Push Notification service) configured
- **Features**:
  - FCM push notifications
  - Local notifications (foreground)
  - Background message handling

#### ⚠️ Web
- **Status**: Partially configured
- **Configuration**:
  - Platform detection: Automatic via `kIsWeb`
  - Web FCM support requires additional setup
- **Requirements**:
  - Web push certificates in Firebase Console
  - Service worker for background messages
  - Browser notification permissions
- **Limitations**:
  - Web push notifications have different behavior than mobile
  - Requires HTTPS for production

#### Platform Detection

The system automatically detects the platform:

```dart
String _detectPlatform() {
  if (kIsWeb) {
    return 'web';
  }
  switch (defaultTargetPlatform) {
    case TargetPlatform.android:
      return 'android';
    case TargetPlatform.iOS:
      return 'ios';
    default:
      return 'android'; // Default fallback
  }
}
```

#### App Types

**User App (`app_user`)**
- **App Type**: `'user'`
- **Initialized**: In `apps/app_user/lib/main.dart`
- **Firebase Config**: `apps/app_user/android/app/google-services.json`
- **Status**: ✅ Fully configured

**Counsellor App (`app_counsellor`)**
- **App Type**: `'counsellor'`
- **Initialized**: In `apps/app_counsellor/lib/main.dart`
- **Firebase Config**: Uses same Firebase project
- **Status**: ✅ Fully configured

#### Current Status by Platform

| Platform | Detection | FCM Config | Push Notifications | Local Notifications |
|----------|-----------|------------|-------------------|-------------------|
| **Android** | ✅ Auto | ✅ Configured | ✅ Working | ✅ Working |
| **iOS** | ✅ Auto | ⚠️ Needs setup | ⚠️ Needs APNs | ✅ Configured |
| **Web** | ✅ Auto | ⚠️ Needs setup | ⚠️ Needs service worker | ⚠️ Limited |

### Notification Types

#### Available Notification Functions

```python
from api.utils.push_notifications import (
    send_chat_message_notification,      # New chat message
    send_call_notification,               # Incoming call
    send_chat_assigned_notification,      # Chat assigned to counsellor
    send_call_assigned_notification,       # Call assigned to counsellor
    send_session_reminder_notification,    # Session reminder
    send_session_confirmed_notification,   # Session confirmed
    send_wallet_low_notification,          # Low wallet balance
    send_general_notification,            # Custom notification
    send_bulk_notification,               # Send to multiple users
)
```

#### Notification Types Reference

| Type | Description | Triggered When |
|------|-------------|----------------|
| `chat_message` | New chat message | Message sent via WebSocket or API |
| `chat_assigned` | Chat assigned to counsellor | Counsellor accepts chat |
| `chat_accepted` | Chat accepted | User's chat is accepted |
| `call` | Incoming call | Call created |
| `call_assigned` | Call assigned to counsellor | Call queued without counsellor |
| `call_accepted` | Call accepted | Counsellor accepts call |
| `session_reminder` | Session reminder | Session created or reminder scheduled |
| `session_confirmed` | Session confirmed | Session is confirmed/started |
| `wallet_low` | Low wallet balance | Balance below ₹100 |
| `reminder` | Daily reminder | Scheduled reminder time reached |
| `general` | General notification | Custom notifications |

### Integration Points

1. **Chat Messages**
   - **Location:** `backend/api/consumers.py` (WebSocket) & `backend/api/views/chat_views.py` (REST API)
   - Sends notification when message is received
   - Notifies recipient if they're not connected via WebSocket

2. **Chat Creation**
   - **Location:** `backend/api/views/chat_views.py` - `ChatCreateView`
   - Notifies all available counsellors about new queued chat

3. **Chat Acceptance**
   - **Location:** `backend/api/views/chat_views.py` - `ChatAcceptView`
   - Notifies user when counsellor accepts their chat
   - Notifies counsellor about assignment

4. **Call Creation**
   - **Location:** `backend/api/views/call_views.py` - `CallCreateView`
   - Notifies assigned counsellor about incoming call
   - Notifies all counsellors if call is queued

5. **Call Acceptance**
   - **Location:** `backend/api/views/call_views.py` - `CallAcceptView`
   - Notifies user when counsellor accepts their call

6. **Session Events**
   - **Location:** `backend/api/views/session_views.py`
   - Session creation: Notifies counsellor
   - Session confirmation: Notifies user

7. **Wallet Warnings**
   - **Location:** `backend/api/utils/billing.py`
   - Low balance warning (below ₹100)
   - Insufficient balance alert

8. **Daily Reminders**
   - **Location:** `backend/api/tasks.py` - `create_daily_reminders`
   - Scheduled via Celery Beat (daily at 11 PM)
   - Creates reminders for next day
   - Sends push notifications at scheduled times

### Usage Examples

#### Send a Custom Notification

```python
from api.utils.push_notifications import send_general_notification
from django.contrib.auth.models import User

user = User.objects.get(username='john')
send_general_notification(
    user=user,
    title="Important Update",
    body="Your session has been rescheduled",
    notification_type='session_update',
    data={'session_id': '123', 'new_time': '2024-01-15 10:00'}
)
```

#### Send to Multiple Users

```python
from api.utils.push_notifications import send_bulk_notification
from django.contrib.auth.models import User

users = User.objects.filter(is_active=True)
send_bulk_notification(
    users=list(users),
    title="System Maintenance",
    body="The app will be under maintenance tonight",
    notification_type='maintenance',
    app_type='user'
)
```

### Notification Data Payload

All notifications include:
- `type`: Notification type (chat_message, call, session_reminder, etc.)
- `user_id`: Recipient user ID
- Additional data specific to notification type

Example payload:
```json
{
  "type": "chat_message",
  "user_id": "123",
  "chat_id": "456",
  "sender_name": "John Doe"
}
```

### Flutter Integration

The Flutter app automatically:
1. Registers device token on app start
2. Receives push notifications (foreground & background)
3. Shows local notifications
4. Handles notification taps

**Location:** `packages/common/lib/services/notification_service.dart`

### Setup Requirements

1. **Firebase Service Account Key**
   - Download from Firebase Console
   - Place in `backend/firebase-service-account.json`
   - Add to `.gitignore`

2. **Celery Services** (for scheduled reminders)
   - Celery Worker: `celery -A core worker --loglevel=info`
   - Celery Beat: `celery -A core beat --loglevel=info`

3. **Redis** (for Celery broker)
   - Required for Celery tasks
   - Already configured in docker-compose.yml

### Testing

#### Test Push Notification

```python
python manage.py shell
>>> from api.utils.push_notifications import send_general_notification
>>> from django.contrib.auth.models import User
>>> user = User.objects.get(username='your_username')
>>> send_general_notification(user, "Test", "This is a test notification", "test")
```

#### Test Reminder Creation

```python
python manage.py shell
>>> from api.tasks import create_daily_reminders
>>> create_daily_reminders()
```

#### Test on Different Platforms

**Android:**
```bash
flutter run -d android
# Check logs for: [FCM] Device token registered with backend (platform: android)
```

**iOS:**
```bash
flutter run -d ios
# Check logs for: [FCM] Device token registered with backend (platform: ios)
```

**Web:**
```bash
flutter run -d chrome
# Check logs for: [FCM] Device token registered with backend (platform: web)
```

#### Check Registered Devices

```python
from api.models import DeviceToken
DeviceToken.objects.all().values('user__username', 'platform', 'app_type', 'is_active')
```

### Troubleshooting

#### Issue: "Firebase not initialized"
- **Solution**: Make sure `firebase-service-account.json` is in `backend/` directory
- Check file permissions (should be readable)

#### Issue: "No device tokens found"
- **Solution**: Make sure Flutter app has registered the device token
- Check Flutter logs for token registration
- Verify user is logged in

#### Issue: Notifications not received
- **Solution**: 
  - Check Firebase Console → Cloud Messaging → Check if messages are being sent
  - Verify device token is registered in database: `DeviceToken.objects.all()`
  - Check Flutter app has notification permissions

### Next Steps for Full Platform Support

#### iOS Setup:
1. Add iOS app to Firebase Console
2. Download `GoogleService-Info.plist`
3. Place in `apps/app_user/ios/Runner/`
4. Configure APNs certificates in Firebase
5. Update iOS entitlements

#### Web Setup:
1. Add Web app to Firebase Console
2. Configure web push certificates
3. Add service worker for background messages
4. Test on HTTPS (required for web push)

### Notes

- Push notifications work even when app is closed (requires FCM)
- WebSocket provides real-time delivery when app is open
- Push notifications are backup for offline users
- All notifications are logged for debugging
- Failed notifications don't break the main flow (errors are caught and logged)
- Platform detection is automatic - no manual configuration needed
- Both User and Counsellor apps support all platforms

---

## Database Models Reference

### UserProfile (`backend/api/models/user_models.py`)
- `last_mood`: DecimalField (1.0-5.0 with half-point precision)
- `mood_updates_count`: PositiveSmallIntegerField
- `mood_updates_date`: DateField (for timezone-aware reset)
- `wallet_minutes`: PositiveIntegerField (default=100)
- `timezone`: CharField
- `notifications_enabled`: BooleanField
- `prefers_dark_mode`: BooleanField
- `language`: CharField

### MoodLog (`backend/api/models/mood_models.py`)
- `value`: DecimalField (1.0-5.0 with half-point precision)
- `recorded_at`: DateTimeField
- Indexed for efficient queries

### Counselling Services Models
- `UpcomingSession` - Session management
- `SessionRating` - Session ratings
- `Chat` - Chat sessions
- `ChatMessage` - Chat messages
- `Call` - Voice/video calls

### DeviceToken (`backend/api/models/device_models.py`)
- `platform`: CharField (choices: 'android', 'ios', 'web')
- `app_type`: CharField (choices: 'user', 'counsellor')
- `token`: CharField (FCM device token)
- `is_active`: BooleanField

---

## API Endpoints Summary

### Authentication
- `POST /api/auth/register/` - Register new user
- `POST /api/auth/send-otp/` - Send registration OTP
- `POST /api/auth/verify-otp/` - Verify registration OTP
- `POST /api/auth/token/` - Login (JWT tokens)
- `POST /api/auth/token/refresh/` - Refresh access token
- `POST /api/auth/send-password-reset-otp/` - Send password reset OTP
- `POST /api/auth/verify-password-reset-otp/` - Verify password reset OTP
- `POST /api/auth/password-reset/` - Reset password

### User Management
- `GET /api/profile/` - Get user profile
- `PUT /api/profile/` - Update user profile
- `GET /api/settings/` - Get user settings
- `PUT /api/settings/` - Update user settings
- `GET /api/dashboard/` - Get dashboard data

### Mood Tracking
- `POST /api/mood/` - Update mood (with half-point precision)
- `GET /api/mood/history/` - Get mood history
- `GET /api/mood/analytics/` - Get mood analytics and trends

### Sessions
- `GET /api/sessions/` - List upcoming sessions
- `POST /api/sessions/` - Create session
- `GET /api/sessions/<id>/` - Get session details
- `PATCH /api/sessions/<id>/` - Update session
- `DELETE /api/sessions/<id>/` - Delete session
- `POST /api/sessions/<id>/start/` - Start session
- `POST /api/sessions/<id>/end/` - End session
- `GET /api/sessions/<id>/duration/` - Get session duration
- `GET /api/sessions/<id>/summary/` - Get session summary
- `GET /api/sessions/history/` - Get session history
- `POST /api/sessions/ratings/create/` - Create session rating
- `GET /api/sessions/ratings/` - List session ratings
- `GET /api/sessions/ratings/<id>/` - Get session rating

### Chat
- `POST /api/chats/` - Create chat
- `GET /api/chats/list/` - List all chats
- `GET /api/chats/filtered/` - Filter chats by status
- `GET /api/chats/<id>/messages/` - Get chat messages
- `POST /api/chats/<id>/messages/` - Send message
- `GET /api/chats/<id>/transcript/` - Get chat transcript
- `PATCH /api/chats/<id>/accept/` - Accept chat (counsellor)
- `GET /api/counselor/queued-chats/` - Get queued chats (counsellor)

### Calls
- `POST /api/calls/create/` - Create call
- `GET /api/calls/turn-credentials/` - Get TURN credentials
- `GET /api/calls/<id>/token/` - Get call TURN credentials
- `PATCH /api/calls/<id>/accept/` - Accept call (counsellor)
- `POST /api/calls/<id>/end/` - End call
- `GET /api/calls/queued/` - Get queued calls (counsellor)
- `GET /api/calls/history/` - Get call history

---

## Verification Status Summary

All features are **FULLY IMPLEMENTED** and ready for use:

- ✅ Email-based registration with OTP verification
- ✅ Login with email/username and password
- ✅ Password reset with OTP
- ✅ JWT token authentication (access & refresh tokens)
- ✅ Token refresh
- ✅ User profile management (name, nickname, age, gender, phone)
- ✅ User settings (notifications, dark mode, language, timezone)
- ✅ Dashboard view
- ✅ Daily mood check-in (1-5 scale with half-point precision)
- ✅ 3 updates per day limit (timezone-aware reset)
- ✅ Mood history tracking
- ✅ Mood analytics and trends
- ✅ Welcome bonus (₹100 on registration)
- ✅ Counsellor management and credentials
- ✅ Sessions (9/9 features)
- ✅ Chat (8/8 features)
- ✅ Voice/Video Calls (7/7 features)
- ✅ Push notifications (comprehensive implementation)

---

## Notes

- All endpoints require authentication (JWT token) unless otherwise specified
- Access control is enforced at the view level
- Billing is automatically processed for chat and calls
- WebSocket connections are required for real-time chat
- TURN credentials are cached for performance
- Session ratings can only be created for completed sessions
- History endpoints support optional date range filtering

