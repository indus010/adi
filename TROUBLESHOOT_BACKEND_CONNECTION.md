# 🔧 Troubleshooting: Backend Connection Issue

## Problem
The app cannot connect to the backend server. Error shows:
- **Detected URL:** `http://10.0.2.2:8001`
- **Status:** Connection failed

## Quick Fixes

### ✅ Step 1: Verify Backend is Running

Check if Django backend is running:

```powershell
# Check if any process is using port 8000 or 8001
netstat -ano | findstr :8000
netstat -ano | findstr :8001
```

**If backend is NOT running**, start it:

```powershell
cd C:\Users\gudas\Downloads\Soul-support\backend
python manage.py runserver 0.0.0.0:8000
```

Or use port 8001:
```powershell
python manage.py runserver 0.0.0.0:8001
```

### ✅ Step 2: Test Backend Accessibility

Test if backend is accessible from your machine:

```powershell
# Test health endpoint
curl http://localhost:8000/api/health/
# or
curl http://127.0.0.1:8000/api/health/
```

**Expected response:**
```json
{"status":"ok","service":"Soul Support API"}
```

### ✅ Step 3: Verify Backend is Accessible from Android Emulator

The Android emulator uses `10.0.2.2` to access the host machine's `localhost`.

**Important:** When running Django, you MUST use `0.0.0.0` as the host, NOT `127.0.0.1`:

```powershell
# ✅ CORRECT - Accessible from emulator
python manage.py runserver 0.0.0.0:8000

# ❌ WRONG - Only accessible from localhost
python manage.py runserver 127.0.0.1:8000
```

### ✅ Step 4: Check Firewall

Windows Firewall might be blocking the connection:

1. Open **Windows Defender Firewall**
2. Click **Allow an app or feature through Windows Firewall**
3. Ensure **Python** is allowed for **Private** networks
4. Or temporarily disable firewall to test

### ✅ Step 5: Verify CORS Configuration

CORS is already configured correctly in `backend/core/settings.py`:
```python
CORS_ALLOW_ALL_ORIGINS = True
CORS_ALLOW_CREDENTIALS = True
```

### ✅ Step 6: Check Backend Port

The app auto-detects these ports:
- 8000, 8001, 8002, 8003
- 8080, 8081, 8082
- 9000, 9001, 9002
- 3000, 3001
- 5000, 5001
- 7000, 7001
- 8888, 9999

**Make sure your backend is running on one of these ports!**

## 🔍 Detailed Diagnosis

### Test 1: Backend Health Check

```powershell
cd backend
python manage.py shell
```

```python
from django.test import Client
client = Client()
response = client.get('/api/health/')
print(response.status_code)  # Should be 200
print(response.json())  # Should show {"status": "ok"}
```

### Test 2: Network Connectivity

From your **host machine**, test if you can reach the backend:

```powershell
# Test localhost
Test-NetConnection -ComputerName localhost -Port 8000

# Test 127.0.0.1
Test-NetConnection -ComputerName 127.0.0.1 -Port 8000
```

### Test 3: Check Django Settings

Verify `ALLOWED_HOSTS` in `backend/core/settings.py`:
```python
ALLOWED_HOSTS = ["*"]  # ✅ This is correct
```

## 🚀 Solution: Start Backend Correctly

### Option 1: Run on Port 8000 (Recommended)

```powershell
cd C:\Users\gudas\Downloads\Soul-support\backend
python manage.py runserver 0.0.0.0:8000
```

**Output should show:**
```
Starting development server at http://0.0.0.0:8000/
Quit the server with CTRL-BREAK.
```

### Option 2: Run on Port 8001

```powershell
cd C:\Users\gudas\Downloads\Soul-support\backend
python manage.py runserver 0.0.0.0:8001
```

### Option 3: Use a Script

If you have a startup script, make sure it uses `0.0.0.0`:

```powershell
# Check your run script
Get-Content scripts\run_backend.ps1
```

## 📱 Android Emulator Specific

### Understanding 10.0.2.2

- `10.0.2.2` = Android emulator's way to access host machine's `localhost`
- `127.0.0.1` = Only works on the emulator itself, NOT from host
- `localhost` = Only works on the emulator itself, NOT from host

### Correct Setup

1. **Backend must bind to `0.0.0.0`** (not `127.0.0.1`)
2. **Backend must be running** before starting the app
3. **Port must be accessible** (not blocked by firewall)

## 🧪 Manual Test from Emulator

You can test connectivity from the emulator using ADB:

```powershell
# Connect to emulator shell
adb shell

# Test connection (inside emulator shell)
curl http://10.0.2.2:8000/api/health/
```

## ✅ Verification Checklist

- [ ] Backend is running (`python manage.py runserver 0.0.0.0:8000`)
- [ ] Backend responds to `http://localhost:8000/api/health/`
- [ ] Backend is bound to `0.0.0.0` (not `127.0.0.1`)
- [ ] Port is not blocked by firewall
- [ ] CORS is enabled (`CORS_ALLOW_ALL_ORIGINS = True`)
- [ ] `ALLOWED_HOSTS = ["*"]` in settings
- [ ] App is trying to connect to the correct port

## 🔄 Restart Everything

If still not working, try this sequence:

1. **Stop backend** (Ctrl+C)
2. **Stop Flutter app** (close it)
3. **Start backend:**
   ```powershell
   cd backend
   python manage.py runserver 0.0.0.0:8000
   ```
4. **Wait for backend to start** (see "Starting development server...")
5. **Test backend:**
   ```powershell
   curl http://localhost:8000/api/health/
   ```
6. **Start Flutter app** (it will auto-detect the backend)

## 🆘 Still Not Working?

### Check Backend Logs

Look for errors in the Django console:
- Database connection errors?
- Import errors?
- Port already in use?

### Check Flutter Logs

In Flutter console, look for:
```
[API] 🔍 Trying: http://10.0.2.2:8001/api/health/
[API] ⏱️ Timeout connecting to...
```

### Common Issues

1. **Port already in use:**
   ```powershell
   # Find what's using the port
   netstat -ano | findstr :8000
   # Kill the process (replace PID)
   taskkill /PID <PID> /F
   ```

2. **Backend crashed:**
   - Check Django console for error messages
   - Verify database is accessible
   - Check Python dependencies are installed

3. **Network interface issue:**
   - Try binding to specific IP: `python manage.py runserver 192.168.1.X:8000`
   - Use your local network IP instead of localhost

## 📝 Quick Command Reference

```powershell
# Start backend (port 8000)
cd backend
python manage.py runserver 0.0.0.0:8000

# Test backend
curl http://localhost:8000/api/health/

# Check if port is in use
netstat -ano | findstr :8000

# Test from emulator (via ADB)
adb shell curl http://10.0.2.2:8000/api/health/
```

