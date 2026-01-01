<#
.SYNOPSIS
    Runs the Soul Support project using Docker Compose.

.DESCRIPTION
    This script sets up and runs the entire project stack using Docker:
    - PostgreSQL database
    - Redis (for WebSocket/Channels)
    - Django backend
    - Nginx reverse proxy
    - Coturn (TURN server for WebRTC)

.PARAMETER Build
    Force rebuild Docker images before starting.

.PARAMETER Down
    Stop and remove all containers, networks, and volumes.

.PARAMETER Logs
    Show logs from all services.

.PARAMETER Restart
    Restart all services.

.EXAMPLE
    .\run_docker.ps1
    Start all services with Docker Compose.

.EXAMPLE
    .\run_docker.ps1 -Build
    Rebuild images and start services.

.EXAMPLE
    .\run_docker.ps1 -Down
    Stop and remove all containers.

.EXAMPLE
    .\run_docker.ps1 -Logs
    View logs from all services.

.NOTES
    Prerequisites:
    - Docker Desktop must be installed and running
    - Docker Compose V2 must be available
    - Ports 80, 443, 3478, 5349 must be available
    - Backend port will be automatically selected (default: 8000, fallback: 8001-9999)
#>

param(
    [switch]$Build,
    [switch]$Down,
    [switch]$Logs,
    [switch]$Restart,
    [switch]$Status
)

$ErrorActionPreference = 'Stop'

# Function to check if a port is available
function Test-PortAvailable {
    param([int]$Port)
    try {
        $connection = Get-NetTCPConnection -LocalPort $Port -ErrorAction SilentlyContinue
        return (-not $connection)
    } catch {
        return $true
    }
}

# Function to find an available port
function Get-AvailablePort {
    param([int[]]$PreferredPorts = @(8000, 8001, 8002, 8003, 8004, 8005, 9000, 9001))
    foreach ($port in $PreferredPorts) {
        if (Test-PortAvailable -Port $port) {
            return $port
        }
    }
    # If none available, find any free port in range 8000-9999
    for ($port = 8000; $port -le 9999; $port++) {
        if (Test-PortAvailable -Port $port) {
            return $port
        }
    }
    Write-Error "Could not find an available port in range 8000-9999"
    exit 1
}

# Determine project root (go up one level from scripts folder)
if ($PSScriptRoot) {
    $projectRoot = Split-Path -Parent $PSScriptRoot
} elseif ($MyInvocation.MyCommand.Path) {
    $scriptPath = $MyInvocation.MyCommand.Path
    $projectRoot = Split-Path -Parent (Split-Path -Parent $scriptPath)
} else {
    $projectRoot = (Get-Location).Path
}

Write-Host "=== Soul Support Docker Setup ===" -ForegroundColor Cyan
Write-Host "Project root: $projectRoot" -ForegroundColor Gray
Write-Host ""

# Function to check if Docker is running
function Test-DockerRunning {
    try {
        $result = docker ps 2>&1
        if ($LASTEXITCODE -eq 0) {
            return $true
        }
        return $false
    } catch {
        return $false
    }
}

# Function to check if Docker Desktop is installed
function Test-DockerInstalled {
    $dockerCmd = Get-Command docker -ErrorAction SilentlyContinue
    $dockerComposeCmd = Get-Command docker-compose -ErrorAction SilentlyContinue
    
    if (-not $dockerCmd -and -not $dockerComposeCmd) {
        # Try docker compose (V2)
        $dockerComposeV2 = docker compose version 2>&1
        if ($LASTEXITCODE -eq 0) {
            return $true
        }
        return $false
    }
    return $true
}

# Check Docker installation
Write-Host "[1/6] Checking Docker installation..." -ForegroundColor Yellow
if (-not (Test-DockerInstalled)) {
    Write-Error "Docker is not installed or not in PATH."
    Write-Host "Please install Docker Desktop from: https://www.docker.com/products/docker-desktop" -ForegroundColor Yellow
    exit 1
}
Write-Host "  [OK] Docker is installed" -ForegroundColor Green

# Check if Docker is running
Write-Host "[2/6] Checking if Docker is running..." -ForegroundColor Yellow
if (-not (Test-DockerRunning)) {
    Write-Host "  [X] Docker is not running" -ForegroundColor Red
    Write-Host "  Attempting to start Docker Desktop..." -ForegroundColor Yellow
    
    # Try to start Docker Desktop
    $dockerDesktopPaths = @(
        "${env:ProgramFiles}\Docker\Docker\Docker Desktop.exe",
        "${env:ProgramFiles(x86)}\Docker\Docker\Docker Desktop.exe",
        "$env:LOCALAPPDATA\Programs\Docker\Docker\Docker Desktop.exe"
    )
    
    $dockerStarted = $false
    foreach ($path in $dockerDesktopPaths) {
        if (Test-Path $path) {
            Write-Host "  Starting Docker Desktop from: $path" -ForegroundColor Yellow
            Start-Process -FilePath $path -ErrorAction SilentlyContinue
            $dockerStarted = $true
            break
        }
    }
    
    if (-not $dockerStarted) {
        Write-Error "Could not find Docker Desktop. Please start it manually."
        exit 1
    }
    
    # Wait for Docker to start (up to 60 seconds)
    Write-Host "  Waiting for Docker to start (this may take up to 60 seconds)..." -ForegroundColor Yellow
    $timeout = 60
    $elapsed = 0
    $dockerReady = $false
    
    while ($elapsed -lt $timeout) {
        Start-Sleep -Seconds 2
        $elapsed += 2
        
        if (Test-DockerRunning) {
            $dockerReady = $true
            break
        }
        
        if ($elapsed % 10 -eq 0) {
            Write-Host "  Still waiting... $elapsed / $timeout seconds" -ForegroundColor Gray
        }
    }
    
    if (-not $dockerReady) {
        Write-Error "Docker did not start within $timeout seconds. Please start Docker Desktop manually and try again."
        exit 1
    }
}
Write-Host "  [OK] Docker is running" -ForegroundColor Green

# Check Docker Compose
Write-Host "[3/6] Checking Docker Compose..." -ForegroundColor Yellow
$composeCmd = $null
if (Get-Command docker-compose -ErrorAction SilentlyContinue) {
    $composeCmd = "docker-compose"
} else {
    # Try Docker Compose V2
    $composeV2Test = docker compose version 2>&1
    if ($LASTEXITCODE -eq 0) {
        $composeCmd = "docker compose"
    }
}

if (-not $composeCmd) {
    Write-Error "Docker Compose is not available. Please install Docker Desktop which includes Docker Compose."
    exit 1
}
Write-Host "  [OK] Docker Compose is available ($composeCmd)" -ForegroundColor Green

# Check/create .env file
Write-Host "[4/6] Checking environment configuration..." -ForegroundColor Yellow
$envFile = Join-Path $projectRoot ".env"
$envExample = Join-Path $projectRoot "env.example"

if (-not (Test-Path $envFile)) {
    if (Test-Path $envExample) {
        Write-Host "  Creating .env file from env.example..." -ForegroundColor Yellow
        Copy-Item $envExample $envFile
        Write-Host "  [OK] .env file created" -ForegroundColor Green
        Write-Host "  [WARN] Please review and update .env file with your configuration" -ForegroundColor Yellow
    }
    else {
        Write-Warning "  env.example not found. Creating basic .env file..."
        $envContent = "# Django Configuration`n"
        $envContent += "DJANGO_SECRET_KEY=change-me-to-a-random-secret-key`n"
        $envContent += "DJANGO_DEBUG=True`n"
        $envContent += "DJANGO_ALLOWED_HOSTS=localhost,127.0.0.1,0.0.0.0`n"
        $envContent += "`n# Database Configuration`n"
        $envContent += "POSTGRES_DB=soulsupport`n"
        $envContent += "POSTGRES_USER=postgres`n"
        $envContent += "POSTGRES_PASSWORD=2828`n"
        $envContent += "DATABASE_URL=postgres://postgres:2828@postgres:5432/soulsupport`n"
        $envContent += "`n# Redis Configuration`n"
        $envContent += "REDIS_URL=redis://redis:6379/0`n"
        $envContent += "`n# TURN Server Configuration`n"
        $envContent += "TURN_SHARED_SECRET=generate-with-openssl-rand-hex-32`n"
        $envContent += "TURN_REALM=soulsupport.local`n"
        $envContent += "TURN_SERVER=turn.soulsupport.local`n"
        $envContent += "TURN_PORT=3478`n"
        $envContent += "`n# Email Configuration`n"
        $envContent += "EMAIL_HOST=smtp.gmail.com`n"
        $envContent += "EMAIL_PORT=587`n"
        $envContent += "EMAIL_USE_TLS=True`n"
        $envContent += "EMAIL_HOST_USER=your-email@gmail.com`n"
        $envContent += "EMAIL_HOST_PASSWORD=your-app-password-here`n"
        $envContent += "DEFAULT_FROM_EMAIL=your-email@gmail.com`n"
        $envContent += "USE_CONSOLE_EMAIL=false`n"
        $envContent += "`n# CORS Configuration`n"
        $envContent += "CORS_ALLOWED_ORIGINS=http://localhost:3000,http://localhost:8080,http://localhost:8000`n"
        $envContent += "`n# Static and Media Files`n"
        $envContent += "STATIC_ROOT=/app/static`n"
        $envContent += "MEDIA_ROOT=/app/media`n"
        $envContent | Out-File -FilePath $envFile -Encoding utf8 -NoNewline
        Write-Host "  [OK] Basic .env file created" -ForegroundColor Green
    }
}
else {
    Write-Host "  [OK] .env file exists" -ForegroundColor Green
}

# Handle different operations
if ($Down) {
    Write-Host ""
    Write-Host "[5/6] Stopping and removing containers..." -ForegroundColor Yellow
    Push-Location $projectRoot
    try {
        Invoke-Expression "$composeCmd down -v"
        Write-Host "  [OK] Containers stopped and removed" -ForegroundColor Green
    } finally {
        Pop-Location
    }
    exit 0
}

if ($Status) {
    Write-Host ""
    Write-Host "[5/6] Checking container status..." -ForegroundColor Yellow
    Push-Location $projectRoot
    try {
        Invoke-Expression "$composeCmd ps"
    } finally {
        Pop-Location
    }
    exit 0
}

if ($Logs) {
    Write-Host ""
    Write-Host "[5/6] Showing logs (Press Ctrl+C to exit)..." -ForegroundColor Yellow
    Push-Location $projectRoot
    try {
        Invoke-Expression "$composeCmd logs -f"
    } finally {
        Pop-Location
    }
    exit 0
}

if ($Restart) {
    Write-Host ""
    Write-Host "[5/6] Restarting services..." -ForegroundColor Yellow
    Push-Location $projectRoot
    try {
        Invoke-Expression "$composeCmd restart"
        Write-Host "  [OK] Services restarted" -ForegroundColor Green
    } finally {
        Pop-Location
    }
    exit 0
}

# Check port availability and find dynamic port for backend
Write-Host "[5/6] Checking port availability..." -ForegroundColor Yellow
$requiredPorts = @(80, 443, 3478, 5349)
$portsInUse = @()

foreach ($port in $requiredPorts) {
    $connection = Get-NetTCPConnection -LocalPort $port -ErrorAction SilentlyContinue
    if ($connection) {
        $portsInUse += $port
        Write-Host "  [WARN] Port $port is in use" -ForegroundColor Yellow
    } else {
        Write-Host "  [OK] Port $port is available" -ForegroundColor Green
    }
}

# Find available port for backend (dynamic)
Write-Host "  Finding available port for backend..." -ForegroundColor Cyan
$backendPort = Get-AvailablePort
Write-Host "  [OK] Backend will use port: $backendPort" -ForegroundColor Green

# Set environment variable for docker-compose
$env:BACKEND_PORT = $backendPort
$env:PORT = $backendPort

# Save port to file for later reference
$portFile = Join-Path $projectRoot ".backend_port"
$backendPort | Out-File -FilePath $portFile -Encoding utf8 -NoNewline
Write-Host "  Port saved to: $portFile" -ForegroundColor Gray

if ($portsInUse.Count -gt 0) {
    Write-Host ""
    Write-Warning "Some required ports are in use. Docker will attempt to start anyway."
    Write-Host "If you encounter port conflicts, stop the services using those ports." -ForegroundColor Yellow
}

# Build and start services
Write-Host ""
Write-Host "[6/6] Starting Docker services..." -ForegroundColor Yellow

# Check if base image is available, if not try to pull it
Write-Host "  Checking for base image (python:3.11-slim)..." -ForegroundColor Cyan
$imageCheck = docker images python:3.11-slim --format "{{.Repository}}:{{.Tag}}" 2>&1
if (-not $imageCheck -or $imageCheck -match "error") {
    Write-Host "  Base image not found. Attempting to pull..." -ForegroundColor Yellow
    $pullResult = docker pull python:3.11-slim 2>&1
    if ($LASTEXITCODE -ne 0) {
        Write-Host ""
        Write-Host "  [ERROR] Failed to pull base image. Docker Hub authentication required." -ForegroundColor Red
        Write-Host ""
        Write-Host "  To fix this issue:" -ForegroundColor Yellow
        Write-Host "  1. Log in to Docker Hub:" -ForegroundColor Cyan
        Write-Host "     docker login" -ForegroundColor White
        Write-Host "  2. Verify your email address in Docker Hub:" -ForegroundColor Cyan
        Write-Host "     https://hub.docker.com/settings/email" -ForegroundColor White
        Write-Host "  3. Or use an alternative registry (if you have access)" -ForegroundColor Cyan
        Write-Host ""
        Write-Host "  After logging in, run this script again." -ForegroundColor Yellow
        exit 1
    }
    Write-Host "  [OK] Base image pulled successfully" -ForegroundColor Green
} else {
    Write-Host "  [OK] Base image already available" -ForegroundColor Green
}

Push-Location $projectRoot
try {
    if ($Build) {
        Write-Host "  Building images..." -ForegroundColor Cyan
        Invoke-Expression "$composeCmd build"
        if ($LASTEXITCODE -ne 0) {
            Write-Host ""
            Write-Host "  [ERROR] Docker build failed." -ForegroundColor Red
            Write-Host ""
            Write-Host "  If you see authentication errors:" -ForegroundColor Yellow
            Write-Host "  1. Run: docker login" -ForegroundColor Cyan
            Write-Host "  2. Verify your email at: https://hub.docker.com/settings/email" -ForegroundColor Cyan
            Write-Host "  3. Then run this script again" -ForegroundColor Cyan
            Write-Host ""
            exit 1
        }
    }
    
    Write-Host "  Starting containers..." -ForegroundColor Cyan
    Invoke-Expression "$composeCmd up -d"
    
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Failed to start Docker containers. Please check the errors above."
        exit 1
    }
    
    Write-Host ""
    Write-Host "  [OK] Services started successfully!" -ForegroundColor Green
    Write-Host ""
    
    # Wait a moment for services to initialize
    Start-Sleep -Seconds 3
    
    # Show service status
    Write-Host "Service Status:" -ForegroundColor Cyan
    Invoke-Expression "$composeCmd ps"
    
    Write-Host ""
    Write-Host "=== Services are running ===" -ForegroundColor Green
    Write-Host ""
    Write-Host "Backend API:     http://localhost:$backendPort/api" -ForegroundColor White
    Write-Host "WebSocket:        ws://localhost:$backendPort/ws/chat/<chat_id>/" -ForegroundColor White
    Write-Host "Nginx (HTTP):     http://localhost" -ForegroundColor White
    Write-Host "Nginx (HTTPS):    https://localhost" -ForegroundColor White
    Write-Host "TURN Server:      turn:localhost:3478" -ForegroundColor White
    Write-Host ""
    Write-Host "Note: Backend port ($backendPort) was automatically selected" -ForegroundColor Cyan
    Write-Host "      Port saved to: .backend_port" -ForegroundColor Gray
    Write-Host ""
    Write-Host "Useful commands:" -ForegroundColor Cyan
    Write-Host "  View logs:       .\run_docker.ps1 -Logs" -ForegroundColor Gray
    Write-Host "  View status:     .\run_docker.ps1 -Status" -ForegroundColor Gray
    Write-Host "  Restart:         .\run_docker.ps1 -Restart" -ForegroundColor Gray
    Write-Host "  Stop all:        .\run_docker.ps1 -Down" -ForegroundColor Gray
    Write-Host "  Rebuild:         .\run_docker.ps1 -Build" -ForegroundColor Gray
    Write-Host ""
    Write-Host "To view logs in real-time, run: .\run_docker.ps1 -Logs" -ForegroundColor Yellow
    Write-Host "Press Ctrl+C to stop viewing logs (containers will keep running)" -ForegroundColor Gray
    
} catch {
    $errorMsg = $_.Exception.Message
    Write-Error "Error starting Docker services: $errorMsg"
    exit 1
} finally {
    Pop-Location
}

