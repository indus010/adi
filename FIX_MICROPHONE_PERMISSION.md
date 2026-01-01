# 🔧 Fix: Microphone Permission Issue

## Problem
The app was failing to connect audio calls with error:
- `getUserMedia(): DOMException, NotAllowedError`
- "Microphone permission is required for audio calls"

## Root Causes
1. **Missing Android Permissions**: AndroidManifest.xml didn't declare RECORD_AUDIO permission
2. **Wrong API Usage**: Code was using web-only API (`navigator.mediaDevices.getUserMedia`) without proper platform checks

## ✅ Fixes Applied

### 1. Added Android Permissions
**File**: `apps/app_user/android/app/src/main/AndroidManifest.xml`

Added:
```xml
<uses-permission android:name="android.permission.RECORD_AUDIO"/>
<uses-permission android:name="android.permission.CAMERA"/>
<uses-permission android:name="android.permission.MODIFY_AUDIO_SETTINGS"/>
```

### 2. Fixed getUserMedia API Usage
**File**: `apps/app_user/lib/webrtc/webrtc_manager.dart`

- Now properly detects platform (web vs mobile)
- Uses correct API for each platform
- flutter_webrtc plugin handles Android permissions automatically

## 🚀 Next Steps

### 1. Rebuild the App
The AndroidManifest.xml changes require a rebuild:

```powershell
cd apps/app_user
flutter clean
flutter pub get
flutter run
```

### 2. Grant Permissions on First Use
When you start a call, Android will prompt for microphone permission:
- **Tap "Allow"** when prompted
- The permission will be remembered for future calls

### 3. If Permission Was Denied Previously
If you previously denied the permission:
1. Go to **Settings** → **Apps** → **Soul Support User**
2. Tap **Permissions**
3. Enable **Microphone** (and **Camera** for video calls)

## ✅ Verification

After rebuilding, when you start a call:
1. You should see Android permission prompt
2. After granting permission, the call should connect
3. No more "NotAllowedError" errors

## 📝 Notes

- **Web Browser**: Users need to grant microphone permission in browser settings
- **Android**: Permissions are requested automatically on first use
- **iOS**: Similar automatic permission requests (if you build for iOS)

## 🔍 Testing

1. Start a call from the app
2. Grant microphone permission when prompted
3. Verify audio connection works
4. Check logs - should see `[WebRTC] User media obtained` instead of errors

