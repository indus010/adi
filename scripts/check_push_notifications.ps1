# Comprehensive push notification diagnostic script
# Checks both backend and frontend
# Usage: .\scripts\check_push_notifications.ps1

# Get project root (go up one level from scripts folder)
$projectRoot = Split-Path -Parent $PSScriptRoot
Set-Location $projectRoot

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "PUSH NOTIFICATION DIAGNOSTIC TOOL" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Check Backend
Write-Host "CHECKING BACKEND..." -ForegroundColor Yellow
Write-Host "----------------------------------------" -ForegroundColor Yellow
Set-Location backend

Write-Host "Running backend diagnostic..." -ForegroundColor White
python diagnose_push_notifications.py

Write-Host ""
Write-Host "Checking backend logs for push notifications..." -ForegroundColor White
Write-Host "(Look for [PUSH] and [FIREBASE] log entries)" -ForegroundColor Gray
Write-Host ""

Set-Location ..

# Check Frontend
Write-Host "----------------------------------------" -ForegroundColor Yellow
Write-Host "CHECKING FRONTEND..." -ForegroundColor Yellow
Write-Host "----------------------------------------" -ForegroundColor Yellow
Set-Location apps/app_user

Write-Host "Frontend diagnostic code is available at:" -ForegroundColor White
Write-Host "  apps/app_user/lib/utils/push_notification_diagnostic.dart" -ForegroundColor Gray
Write-Host ""
Write-Host "To use in your app, add this to a screen:" -ForegroundColor White
Write-Host "  import 'package:app_user/utils/push_notification_diagnostic.dart';" -ForegroundColor Gray
Write-Host "  final results = await PushNotificationDiagnostic.runDiagnostic();" -ForegroundColor Gray
Write-Host ""

Set-Location ../..

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "DIAGNOSTIC COMPLETE" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Next Steps:" -ForegroundColor Yellow
Write-Host "1. Check backend diagnostic output above" -ForegroundColor White
Write-Host "2. Verify device tokens are registered" -ForegroundColor White
Write-Host "3. Check Firebase configuration" -ForegroundColor White
Write-Host "4. Test by having counsellor send a message" -ForegroundColor White
Write-Host "5. Check backend logs for push notification attempts" -ForegroundColor White
Write-Host ""

