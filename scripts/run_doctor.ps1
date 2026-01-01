# Runs the Django backend and Flutter Doctor App together.
# Usage: .\run_doctor.ps1 [-Release] [-Device <device>]
#        .\run_doctor.ps1 -release -device windows
#        .\run_doctor.ps1 -r -d chrome

param(
    [Alias('r')]
    [switch]$Release,
    [Alias('d')]
    [ValidateSet('windows', 'chrome', 'edge', 'web-server', 'android', ignorecase=$true)]
    [string]$Device = 'chrome'
)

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

# Determine project root relative to this script (go up one level from scripts folder)
$projectRoot = Split-Path -Parent $PSScriptRoot
$backendPath = Join-Path $projectRoot 'backend'
$flutterPath = Join-Path $projectRoot 'apps\app_doctor'

# Try to find Python - prefer virtual environment, fallback to system Python
$pythonExe = Join-Path $projectRoot '.venv\Scripts\python.exe'
$venvPath = Join-Path $projectRoot '.venv'
$pythonArgs = @()

if (!(Test-Path $pythonExe)) {
    $fallbackPythonExe = Join-Path $backendPath 'venv\Scripts\python.exe'
    if (Test-Path $fallbackPythonExe) {
        $pythonExe = $fallbackPythonExe
        $venvPath = Join-Path $backendPath 'venv'
    }
}

# If no virtual environment found, use system Python
if (!(Test-Path $pythonExe)) {
    $pyLauncher = Get-Command py -ErrorAction SilentlyContinue
    if ($pyLauncher) {
        Write-Host "Virtual environment not found. Using system Python (py launcher)." -ForegroundColor Yellow
        Write-Host "For best results, create a virtual environment:" -ForegroundColor Yellow
        Write-Host "  cd backend" -ForegroundColor Yellow
        Write-Host "  py -m venv venv" -ForegroundColor Yellow
        Write-Host "  .\venv\Scripts\activate" -ForegroundColor Yellow
        Write-Host "  pip install -r requirements.txt" -ForegroundColor Yellow
        Write-Host ""
        $pythonExe = "py"
        $pythonArgs = @("-3")
    } else {
        $pythonCmd = Get-Command python -ErrorAction SilentlyContinue
        if ($pythonCmd) {
            Write-Host "Virtual environment not found. Using system Python." -ForegroundColor Yellow
            Write-Host "For best results, create a virtual environment:" -ForegroundColor Yellow
            Write-Host "  cd backend" -ForegroundColor Yellow
            Write-Host "  python -m venv venv" -ForegroundColor Yellow
            Write-Host "  .\venv\Scripts\activate" -ForegroundColor Yellow
            Write-Host "  pip install -r requirements.txt" -ForegroundColor Yellow
            Write-Host ""
            $pythonExe = "python"
        } else {
            Write-Error "Python not found. Please install Python 3.11+ or create a virtual environment."
            exit 1
        }
    }
} else {
    # Virtual environment found - check if Django is installed
    Write-Host "Checking Python dependencies..." -ForegroundColor Cyan
    $pipExe = Join-Path $venvPath 'Scripts\pip.exe'
    if (Test-Path $pipExe) {
        $needsInstall = $false
        
        # Check Django
        try {
            $djangoCheck = & $pythonExe -c "import django; print(django.__version__)" 2>&1
            if ($LASTEXITCODE -ne 0 -or $djangoCheck -match "ModuleNotFoundError|ImportError|Traceback") {
                Write-Host "Django not found." -ForegroundColor Yellow
                $needsInstall = $true
            }
        } catch {
            Write-Host "Django not found." -ForegroundColor Yellow
            $needsInstall = $true
        }
        
        # Check daphne
        if (-not $needsInstall) {
            try {
                $daphneCheck = & $pythonExe -c "import daphne; print(daphne.__version__)" 2>&1
                if ($LASTEXITCODE -ne 0 -or $daphneCheck -match "ModuleNotFoundError|ImportError|Traceback") {
                    Write-Host "Daphne not found." -ForegroundColor Yellow
                    $needsInstall = $true
                }
            } catch {
                Write-Host "Daphne not found." -ForegroundColor Yellow
                $needsInstall = $true
            }
        }
        
        if ($needsInstall) {
            Write-Host "Required packages (Django/daphne) not found in virtual environment." -ForegroundColor Yellow
            Write-Host "Installing dependencies from requirements.txt..." -ForegroundColor Yellow
            $requirementsFile = Join-Path $backendPath 'requirements.txt'
            if (Test-Path $requirementsFile) {
                Write-Host "Running: pip install -r $requirementsFile" -ForegroundColor Cyan
                & $pipExe install -r $requirementsFile
                $installExitCode = $LASTEXITCODE
                if ($installExitCode -ne 0) {
                    Write-Error "Failed to install dependencies (exit code: $installExitCode). Please run manually:"
                    Write-Error "  cd backend"
                    Write-Error "  pip install -r requirements.txt"
                    exit 1
                }
                Write-Host "Dependencies installed successfully." -ForegroundColor Green
                
                # Verify installation
                Write-Host "Verifying installation..." -ForegroundColor Cyan
                $djangoVerify = & $pythonExe -c "import django; print(django.__version__)" 2>&1
                $daphneVerify = & $pythonExe -c "import daphne; print(daphne.__version__)" 2>&1
                $verifyExitCode = $LASTEXITCODE
                
                if ($verifyExitCode -eq 0 -and $djangoVerify -notmatch "ModuleNotFoundError|ImportError|Traceback" -and $daphneVerify -notmatch "ModuleNotFoundError|ImportError|Traceback") {
                    Write-Host "Dependencies verified successfully." -ForegroundColor Green
                    Write-Host "  Django: $djangoVerify" -ForegroundColor Gray
                    Write-Host "  Daphne: $daphneVerify" -ForegroundColor Gray
                } else {
                    Write-Warning "Installation completed but verification had issues."
                    Write-Warning "Django check: $djangoVerify"
                    Write-Warning "Daphne check: $daphneVerify"
                    Write-Warning "Continuing anyway, but errors may occur..."
                }
            } else {
                Write-Error "requirements.txt not found at $requirementsFile"
                exit 1
            }
        } else {
            Write-Host "Dependencies check passed (Django and daphne found)." -ForegroundColor Green
        }
    } else {
        Write-Warning "pip.exe not found in virtual environment. Cannot verify/install dependencies."
        Write-Warning "Please install dependencies manually: pip install -r backend/requirements.txt"
    }
}

if (!(Test-Path (Join-Path $flutterPath 'pubspec.yaml'))) {
    Write-Error "Flutter project (pubspec.yaml) not found at $flutterPath."
    exit 1
}

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Starting Django Backend + Doctor App" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Backend API: http://127.0.0.1:8000/api" -ForegroundColor Green
Write-Host "Device: $Device" -ForegroundColor Green
Write-Host "Mode: $(if ($Release) { 'Release' } else { 'Debug' })" -ForegroundColor Green
Write-Host ""

Write-Host "[1/2] Starting Django backend with Daphne (ASGI)..." -ForegroundColor Cyan
Write-Host "Backend will run in background in this terminal." -ForegroundColor Yellow
Write-Host "WebSocket support: ENABLED" -ForegroundColor Green
Write-Host ""

# Run database migrations first
Write-Host "Checking database migrations..." -ForegroundColor Cyan
Push-Location $backendPath
try {
    $makemigrationsArgs = $pythonArgs + @('manage.py', 'makemigrations')
    $makemigrationsProcess = Start-Process -FilePath $pythonExe `
        -ArgumentList $makemigrationsArgs `
        -WorkingDirectory $backendPath `
        -NoNewWindow `
        -Wait `
        -PassThru `
        -ErrorAction SilentlyContinue
    
    if ($makemigrationsProcess.ExitCode -ne 0) {
        Write-Warning "makemigrations had issues (exit code: $($makemigrationsProcess.ExitCode))"
    }
    
    $migrateArgs = $pythonArgs + @('manage.py', 'migrate', '--noinput')
    $migrateProcess = Start-Process -FilePath $pythonExe `
        -ArgumentList $migrateArgs `
        -WorkingDirectory $backendPath `
        -NoNewWindow `
        -Wait `
        -PassThru `
        -ErrorAction SilentlyContinue
    
    if ($migrateProcess.ExitCode -ne 0) {
        Write-Warning "migrate had issues (exit code: $($migrateProcess.ExitCode))"
        Write-Warning "Continuing anyway, but database may not be up to date."
    } else {
        Write-Host "Database migrations completed." -ForegroundColor Green
    }
}
catch {
    Write-Warning "Could not run migrations: $_"
    Write-Warning "Continuing anyway, but ensure database is up to date."
}
finally {
    Pop-Location
}
Write-Host ""

# Function to check if a port is available
function Test-Port {
    param([int]$Port)
    $connection = Get-NetTCPConnection -LocalPort $Port -ErrorAction SilentlyContinue
    return ($connection -eq $null)
}

# Function to find an available port
function Get-AvailablePort {
    param([int[]]$PreferredPorts = @(8000, 8080, 9001 ))
    foreach ($port in $PreferredPorts) {
        if (Test-Port -Port $port) {
            return $port
        }
    }
    # If none available, find any free port
    $tcpListener = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Any, 0)
    $tcpListener.Start()
    $freePort = ($tcpListener.LocalEndpoint).Port
    $tcpListener.Stop()
    return $freePort
}

# Check if port 8000 is already in use
Write-Host "Checking for existing server on port 8000..." -ForegroundColor Cyan
$port = 8000
$existingProcesses = Get-NetTCPConnection -LocalPort $port -ErrorAction SilentlyContinue | Select-Object -ExpandProperty OwningProcess -Unique
if ($existingProcesses) {
    Write-Host "Found existing server(s) on port $port. Attempting to stop them..." -ForegroundColor Yellow
    $stopped = $false
    $existingProcesses | ForEach-Object {
        try {
            $proc = Get-Process -Id $_ -ErrorAction SilentlyContinue
            if ($proc) {
                Write-Host "  Attempting to stop: $($proc.ProcessName) (PID: $_)" -ForegroundColor Yellow
                Stop-Process -Id $_ -Force -ErrorAction Stop
                $stopped = $true
            }
        } catch {
            Write-Warning "  Could not stop process (PID: $_). Access denied or process protected."
        }
    }
    Start-Sleep -Seconds 2
    
    # Check if port is still in use
    if (!(Test-Port -Port $port)) {
        Write-Host "Port $port is still in use. Trying alternative ports..." -ForegroundColor Yellow
        $port = Get-AvailablePort
        Write-Host "Using port $port instead." -ForegroundColor Green
    } else {
        Write-Host "Existing server(s) stopped. Using port $port." -ForegroundColor Green
    }
} else {
    Write-Host "Port $port is available." -ForegroundColor Green
}

$script:backendPort = $port

# Set environment variable for unbuffered output
[Environment]::SetEnvironmentVariable('PYTHONUNBUFFERED', '1', 'Process')

# Start backend in background job
Write-Host "Starting backend server on port $port..." -ForegroundColor Cyan
$backendJob = Start-Job -ScriptBlock {
    param($pythonExe, $pythonArgs, $backendPath, $port)
    Set-Location $backendPath
    if ($pythonArgs.Count -gt 0) {
        $allArgs = $pythonArgs + @('-m', 'daphne', 'core.asgi:application', '--bind', '0.0.0.0', '--port', "$port")
        & $pythonExe @allArgs 2>&1
    } else {
        & $pythonExe -m daphne core.asgi:application --bind 0.0.0.0 --port $port 2>&1
    }
} -ArgumentList $pythonExe, $pythonArgs, $backendPath, $port

# Wait for server to start and verify it's responding
Write-Host "Waiting for backend to be ready..." -ForegroundColor Cyan
$maxRetries = 10
$retryDelay = 2
$backendReady = $false

for ($i = 1; $i -le $maxRetries; $i++) {
    Start-Sleep -Seconds $retryDelay
    
    # Check if job is still running
    $jobState = $backendJob.State
    if ($jobState -ne 'Running') {
        Write-Warning "Backend job state: $jobState"
        $output = Receive-Job -Job $backendJob -ErrorAction SilentlyContinue
        if ($output) {
            Write-Host "Backend output: $output" -ForegroundColor Yellow
        }
        break
    }
    
    # Try to connect to health endpoint
    try {
        $testUrl = "http://127.0.0.1:$port/api/health/"
        $response = Invoke-WebRequest -Uri $testUrl -Method GET -UseBasicParsing -TimeoutSec 5 -ErrorAction Stop
        if ($response.StatusCode -eq 200) {
            # Also verify auth endpoint is accessible (CORS check)
            try {
                $authUrl = "http://127.0.0.1:$port/api/auth/token/"
                $authResponse = Invoke-WebRequest -Uri $authUrl -Method OPTIONS -UseBasicParsing -TimeoutSec 3 -ErrorAction Stop
                $backendReady = $true
                Write-Host "Backend is ready and responding! (Job ID: $($backendJob.Id))" -ForegroundColor Green
                Write-Host "API: http://127.0.0.1:$port/api" -ForegroundColor Green
                Write-Host "WebSocket: ws://127.0.0.1:$port/ws/chat/<chat_id>/" -ForegroundColor Green
                break
            } catch {
                # OPTIONS might not be supported, but if we got here, health endpoint works
                $backendReady = $true
                Write-Host "Backend is ready! (Job ID: $($backendJob.Id))" -ForegroundColor Green
                Write-Host "API: http://127.0.0.1:$port/api" -ForegroundColor Green
                Write-Host "WebSocket: ws://127.0.0.1:$port/ws/chat/<chat_id>/" -ForegroundColor Green
                break
            }
        }
    } catch {
        if ($i -lt $maxRetries) {
            Write-Host "  Attempt ${i}/${maxRetries}: Backend not ready yet, retrying in ${retryDelay}s..." -ForegroundColor Yellow
        } else {
            Write-Warning "Backend did not become ready after $maxRetries attempts."
            Write-Warning "Check backend logs for errors. The app may still work if backend starts later."
            Write-Host "API: http://127.0.0.1:$port/api" -ForegroundColor Yellow
            Write-Host "WebSocket: ws://127.0.0.1:$port/ws/chat/<chat_id>/" -ForegroundColor Yellow
        }
    }
}

if (-not $backendReady) {
    Write-Warning "Backend may not be fully ready. Flutter app will attempt to connect anyway."
    Write-Host "If connection fails, ensure backend is running and accessible." -ForegroundColor Yellow
}
Write-Host ""

if ($Device -eq 'windows') {
    Write-Host "Ensuring no stale Flutter desktop processes..." -ForegroundColor Cyan
    Get-Process -Name 'app_doctor' -ErrorAction SilentlyContinue | ForEach-Object {
        try {
            $_.Kill()
            $_.WaitForExit()
        }
        catch {
            Write-Warning "Failed to terminate process $($_.Name): $_"
        }
    }

    $generatedPluginFile = Join-Path $flutterPath 'windows\flutter\generated_plugin_registrant.h'
    if (Test-Path $generatedPluginFile) {
        try {
            Remove-Item $generatedPluginFile -Force
        }
        catch {
            Write-Warning "Could not remove locked file $generatedPluginFile. Continuing..."
        }
    }
}

Write-Host "[2/2] Launching Flutter Doctor App..." -ForegroundColor Cyan
Write-Host ""

# Verify we're in the correct directory
if (-not (Test-Path (Join-Path $flutterPath 'pubspec.yaml'))) {
    Write-Error "ERROR: pubspec.yaml not found at $flutterPath. Cannot proceed."
    exit 1
}

# Verify this is app_doctor, not app_user
$pubspecContent = Get-Content (Join-Path $flutterPath 'pubspec.yaml') -Raw
if ($pubspecContent -notmatch 'app_doctor|doctor') {
    Write-Warning "WARNING: This doesn't appear to be the doctor app. Current path: $flutterPath"
}

Write-Host "Working directory: $flutterPath" -ForegroundColor Gray
Write-Host ""

Push-Location $flutterPath
try {
    # Verify we're in the right place
    $currentDir = Get-Location
    Write-Host "Current Flutter directory: $currentDir" -ForegroundColor Gray
    
    # For web builds, temporarily swap pubspec to exclude firebase_messaging if needed
    $isWebBuild = ($Device -eq 'chrome' -or $Device -eq 'edge' -or $Device -eq 'web-server')
    $pubspecBackup = $null
    if ($isWebBuild -and (Test-Path 'pubspec.web.yaml')) {
        Write-Host "Web build detected - temporarily excluding firebase_messaging..." -ForegroundColor Yellow
        if (Test-Path 'pubspec.yaml') {
            Copy-Item 'pubspec.yaml' 'pubspec.yaml.backup' -Force
            $pubspecBackup = $true
        }
        Copy-Item 'pubspec.web.yaml' 'pubspec.yaml' -Force
        flutter pub get | Out-Null
    }
    
    # Fix Firebase CMakeLists.txt for Windows builds (CMake 3.1 -> 3.5 compatibility)
    if ($Device -eq 'windows') {
        Write-Host "Checking Firebase CMakeLists.txt for Windows build..." -ForegroundColor Cyan
        $firebaseCmakePaths = @(
            "build\windows\x64\extracted\firebase_cpp_sdk_windows\CMakeLists.txt",
            "build\windows\x86\extracted\firebase_cpp_sdk_windows\CMakeLists.txt"
        )
        foreach ($firebaseCmake in $firebaseCmakePaths) {
            $fullPath = Join-Path $flutterPath $firebaseCmake
            if (Test-Path $fullPath) {
                $content = Get-Content $fullPath -Raw
                if ($content -match 'cmake_minimum_required\(VERSION 3\.1\)') {
                    Write-Host "  Patching Firebase CMakeLists.txt: $firebaseCmake" -ForegroundColor Yellow
                    $content = $content -replace 'cmake_minimum_required\(VERSION 3\.1\)', 'cmake_minimum_required(VERSION 3.5)'
                    Set-Content -Path $fullPath -Value $content -NoNewline
                    Write-Host "  Fixed CMake version requirement (3.1 -> 3.5)" -ForegroundColor Green
                }
            }
        }
    }
    
    $flutterArgs = @('run', '-d', $Device)
    if ($Release) {
        $flutterArgs += '--release'
    }
    
    Write-Host "Backend is running in background. Starting Flutter app (logs will appear below)...`n" -ForegroundColor Cyan
    Write-Host "Note: Backend logs are running in background. Press Ctrl+C to stop both." -ForegroundColor Yellow
    Write-Host "----------------------------------------" -ForegroundColor DarkGray
    Write-Host ""
    
    # Run Flutter in foreground - this will show all Flutter logs in the terminal
    # Explicitly set working directory to ensure we're in app_doctor
    Set-Location $flutterPath
    flutter @flutterArgs
    
    Write-Host ""
    Write-Host "----------------------------------------" -ForegroundColor DarkGray
    Write-Host "`nFlutter exited." -ForegroundColor Yellow
}
catch {
    Write-Host "`nError: $_" -ForegroundColor Red
}
finally {
    # Restore original pubspec.yaml if it was swapped for web build
    if ($pubspecBackup -and (Test-Path 'pubspec.yaml.backup')) {
        Copy-Item 'pubspec.yaml.backup' 'pubspec.yaml' -Force
        Remove-Item 'pubspec.yaml.backup' -ErrorAction SilentlyContinue
        Write-Host "Restored original pubspec.yaml" -ForegroundColor Gray
    }
    
    Pop-Location
    Write-Host "`nStopping Django backend..." -ForegroundColor Yellow
    
    # Stop backend job
    if ($backendJob -and $backendJob.State -eq 'Running') {
        try {
            Stop-Job -Job $backendJob
            Remove-Job -Job $backendJob -Force
            Write-Host "Backend stopped." -ForegroundColor Green
        }
        catch {
            Write-Warning "Error stopping backend job: $_"
        }
    }
}

Write-Host "All processes stopped." -ForegroundColor Green

