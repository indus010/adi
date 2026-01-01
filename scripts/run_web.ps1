# Script to build Flutter counsellor app for web by temporarily removing firebase_messaging
# This avoids firebase_messaging_web compilation errors

$ErrorActionPreference = 'Stop'

# Add common Flutter installation paths to PATH if they exist
$commonFlutterPaths = @(
    "C:\flutter\bin",
    "$env:LOCALAPPDATA\flutter\bin",
    "$env:USERPROFILE\flutter\bin"
)

foreach ($flutterBinPath in $commonFlutterPaths) {
    if (Test-Path $flutterBinPath) {
        # Check if not already in PATH
        if ($env:PATH -notlike "*$flutterBinPath*") {
            $env:PATH = "$flutterBinPath;$env:PATH"
            Write-Host "Added Flutter to PATH: $flutterBinPath" -ForegroundColor Green
        }
        break
    }
}

Write-Host "Building counsellor app for web - temporarily excluding firebase_messaging..." -ForegroundColor Yellow

# Backup original pubspec.yaml
Copy-Item pubspec.yaml pubspec.yaml.backup

try {
    # Use web-specific pubspec
    Copy-Item pubspec.web.yaml pubspec.yaml -Force
    
    Write-Host "Running flutter pub get..." -ForegroundColor Cyan
    flutter pub get
    
    Write-Host "Building for web..." -ForegroundColor Cyan
    flutter build web
    
    Write-Host "Build complete!" -ForegroundColor Green
} finally {
    # Restore original pubspec.yaml
    Copy-Item pubspec.yaml.backup pubspec.yaml -Force
    Remove-Item pubspec.yaml.backup -ErrorAction SilentlyContinue
    Write-Host "Restored original pubspec.yaml" -ForegroundColor Gray
}

