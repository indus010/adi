# Script to run push notification tests for both backend and frontend
# Usage: .\scripts\test_push_notifications.ps1

# Get project root (go up one level from scripts folder)
$projectRoot = Split-Path -Parent $PSScriptRoot
Set-Location $projectRoot

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Push Notification Test Suite" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Test Backend
Write-Host "Testing Backend..." -ForegroundColor Yellow
Write-Host "----------------------------------------" -ForegroundColor Yellow
Set-Location backend
python manage.py test api.tests.PushNotificationTestCase -v 2
$backendResult = $LASTEXITCODE
Set-Location ..

Write-Host ""
Write-Host "----------------------------------------" -ForegroundColor Yellow
Write-Host ""

# Test Frontend
Write-Host "Testing Frontend..." -ForegroundColor Yellow
Write-Host "----------------------------------------" -ForegroundColor Yellow
Set-Location apps/app_user
flutter test test/push_notification_test.dart
$frontendResult = $LASTEXITCODE
Set-Location ../..

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Test Results Summary" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan

if ($backendResult -eq 0) {
    Write-Host "Backend Tests: PASSED" -ForegroundColor Green
} else {
    Write-Host "Backend Tests: FAILED" -ForegroundColor Red
}

if ($frontendResult -eq 0) {
    Write-Host "Frontend Tests: PASSED" -ForegroundColor Green
} else {
    Write-Host "Frontend Tests: FAILED" -ForegroundColor Red
}

Write-Host ""

if ($backendResult -eq 0 -and $frontendResult -eq 0) {
    Write-Host "All tests passed!" -ForegroundColor Green
    exit 0
} else {
    Write-Host "Some tests failed!" -ForegroundColor Red
    exit 1
}

