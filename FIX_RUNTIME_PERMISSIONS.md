# 🔧 Fix: Runtime Permission Requests for Microphone

## Problem
The app was still failing with `getUserMedia(): DOMException, NotAllowedError` even after adding permissions to AndroidManifest.xml.

**Root Cause**: Android 6.0+ requires **runtime permission requests** in addition to manifest declarations. The app was not requesting permissions before accessing the microphone.

## ✅ Solution Applied

### 1. Added permission_handler Package
**File**: `apps/app_user/pubspec.yaml`

Added:
```yaml
permission_handler: ^11.3.1
```

### 2. Added Runtime Permission Requests
**File**: `apps/app_user/lib/webrtc/webrtc_manager.dart`

Updated `_getUserMedia()` method to:
- Request `Permission.microphone` before accessing audio
- Request `Permission.camera` for video calls
- Only request on mobile (not web)

## 🚀 Next Steps

### 1. Install Dependencies
```powershell
cd apps/app_user
flutter pub get
```

### 2. Rebuild the App
```powershell
flutter clean
flutter run
```

### 3. Test the Fix
1. Start a call from the Android app
2. You should see a permission prompt: **"Allow Soul Support User to record audio?"**
3. Tap **"Allow"**
4. The call should now connect successfully!

## 📝 How It Works

1. **Manifest Permissions** (already added):
   - `RECORD_AUDIO` - Declares the app needs microphone access
   - `CAMERA` - Declares the app needs camera access (for video calls)

2. **Runtime Permission Request** (now added):
   - When starting a call, the app requests permission
   - User sees Android's permission dialog
   - If granted, `getUserMedia()` can access the microphone
   - Permission is remembered for future calls

## ✅ Verification

After rebuilding, check the logs:
- ✅ No more `NotAllowedError` errors
- ✅ Permission prompt appears on first call
- ✅ Call connects successfully after granting permission

## 🔍 Troubleshooting

### If Permission Was Previously Denied:
1. Go to **Settings** → **Apps** → **Soul Support User**
2. Tap **Permissions**
3. Enable **Microphone** (and **Camera** for video calls)
4. Try the call again

### If Permission Prompt Doesn't Appear:
- Make sure you rebuilt the app after adding `permission_handler`
- Check that `flutter pub get` completed successfully
- Verify the app is running the latest build

