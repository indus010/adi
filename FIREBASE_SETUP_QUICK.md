# 🔥 Firebase Setup - Quick Guide

## Current Status: ❌ Firebase file NOT FOUND

**Location checked:** `backend/firebase-service-account.json`

## ✅ Steps to Enable Push Notifications

### Step 1: Get Firebase Service Account Key

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Select your project (e.g., `comsoulsupportuser`)
3. Click **⚙️ Settings** → **Project settings**
4. Go to **Service accounts** tab
5. Click **Generate new private key**
6. A JSON file will download (e.g., `comsoulsupportuser-firebase-adminsdk-xxxxx.json`)

### Step 2: Place the File

1. **Rename** the downloaded file to: `firebase-service-account.json`
2. **Move** it to: `backend/firebase-service-account.json`

**File path should be:**
```
Soul-support/
  backend/
    firebase-service-account.json  ← Place here
    manage.py
    settings.py
    ...
```

### Step 3: Verify

After placing the file, restart your Django server. You should see:
```
[FIREBASE] Initialized with default service account file
[FIREBASE] Firebase Admin SDK initialized successfully
```

Instead of:
```
[FIREBASE] No service account found - push notifications disabled
```

## 🔍 Alternative: Use Environment Variable

If you prefer using an environment variable, add to your `.env` file:

```env
FIREBASE_SERVICE_ACCOUNT_PATH=C:\path\to\firebase-service-account.json
```

## ⚠️ Important Notes

- The file is already in `.gitignore` (won't be committed to git)
- This file contains sensitive credentials - keep it secure
- Never share or commit this file publicly

## 🧪 Test After Setup

```powershell
cd backend
python manage.py shell
```

```python
from api.utils.firebase_config import is_firebase_available
is_firebase_available()  # Should return True
```

