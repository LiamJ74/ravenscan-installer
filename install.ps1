# =============================================================================
# Ravenscan - One-line installer (PowerShell)
# Usage: irm https://install.coderaft.io/ravenscan.ps1 | iex
# =============================================================================

$ErrorActionPreference = 'Stop'

$InstallDir = if ($env:INSTALL_DIR) { $env:INSTALL_DIR } else { 'ravenscan' }
$Image      = 'ghcr.io/liamj74/ravenscan:latest'
$Port       = if ($env:PORT) { $env:PORT } else { '8080' }

Write-Host ""
Write-Host "  +--------------------------------------+"
Write-Host "  |        Ravenscan - Installer         |"
Write-Host "  |       Watching your perimeter.       |"
Write-Host "  +--------------------------------------+"
Write-Host ""

function Test-Command($name) {
    if (-not (Get-Command $name -ErrorAction SilentlyContinue)) {
        Write-Host "  [X] $name is required but not installed." -ForegroundColor Red
        exit 1
    }
    Write-Host "  [OK] $name found" -ForegroundColor Green
}

Write-Host "  Checking prerequisites..."
Test-Command docker
& docker compose version *> $null
if ($LASTEXITCODE -ne 0) {
    Write-Host "  [X] 'docker compose' plugin is required." -ForegroundColor Red
    exit 1
}
Write-Host "  [OK] docker compose found" -ForegroundColor Green
Write-Host ""

Write-Host "  Creating installation directory: $InstallDir"
New-Item -ItemType Directory -Force -Path $InstallDir | Out-Null
Set-Location $InstallDir

# -----------------------------------------------------------------------------
# Generate .env with a master key. The master key is the ONLY secret kept on
# disk — all sensitive values (license, credentials) are encrypted in SQLite
# using this key. The key is generated once and never regenerated so that a
# reinstall preserves access to the existing encrypted data volume.
# -----------------------------------------------------------------------------
$keepExistingKey = $false
if (Test-Path '.env') {
    $envContent = Get-Content '.env' -Raw
    if ($envContent -match '(?m)^RAVENSCAN_SECRET_KEY=') {
        Write-Host "  [OK] Existing .env detected — keeping current master key" -ForegroundColor Green
        $keepExistingKey = $true
    }
}
if (-not $keepExistingKey) {
    $bytes = New-Object 'byte[]' 32
    [System.Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
    $MasterKey = ($bytes | ForEach-Object { $_.ToString('x2') }) -join ''
    $envBody = @"
# Ravenscan local configuration
# ---------------------------------------------------------------------------
# RAVENSCAN_SECRET_KEY is the master key used to encrypt secrets stored in
# SQLite (license key, credentials, etc.). Keep this file private.
# It was generated once on install; do NOT regenerate it — existing encrypted
# data would become unreadable.
RAVENSCAN_SECRET_KEY=$MasterKey

# Runtime
RAVENSCAN_PORT=$Port
TZ=Europe/Zurich
"@
    Set-Content -Path '.env' -Value $envBody -Encoding UTF8
    Write-Host "  [OK] Generated .env with new master key" -ForegroundColor Green
}

Write-Host "  Writing docker-compose.yml..."
$Compose = @"
services:
  ravenscan:
    image: $Image
    container_name: ravenscan
    restart: unless-stopped
    env_file:
      - .env
    ports:
      - "`${RAVENSCAN_PORT:-8080}:8080"
    volumes:
      - ravenscan-data:/home/ravenscan/.ravenscan
    # Uncomment for SYN scan / ARP discovery:
    # cap_add:
    #   - NET_RAW
    #   - NET_ADMIN

volumes:
  ravenscan-data:
"@
Set-Content -Path 'docker-compose.yml' -Value $Compose -Encoding UTF8

Set-Content -Path 'start.ps1' -Value @"
Write-Host "Starting Ravenscan..."
docker compose up -d
Write-Host ""
Write-Host "  Ravenscan is running!"
Write-Host "  Open: http://localhost:$Port"
Start-Process "http://localhost:$Port"
"@ -Encoding UTF8

Set-Content -Path 'stop.ps1' -Value @'
Write-Host "Stopping Ravenscan..."
docker compose down
Write-Host "Done."
'@ -Encoding UTF8

Set-Content -Path 'update.ps1' -Value @'
$ErrorActionPreference = 'Stop'

# Self-update: download latest update script from GitHub
$selfUrl = "https://raw.githubusercontent.com/LiamJ74/ravenscan-installer/master/scripts/update.ps1"
try {
    $latest = Invoke-RestMethod -Uri $selfUrl -TimeoutSec 10
    if ($latest.Length -gt 50) {
        $current = Get-Content -Path $MyInvocation.MyCommand.Path -Raw -ErrorAction SilentlyContinue
        if ($latest -ne $current) {
            Set-Content -Path $MyInvocation.MyCommand.Path -Value $latest -Encoding UTF8
            Write-Host "  [OK] Update script refreshed from GitHub" -ForegroundColor Green
            & $MyInvocation.MyCommand.Path
            return
        }
    }
} catch { }

Write-Host "Updating Ravenscan..."
docker compose pull
docker compose up -d --force-recreate --remove-orphans
Write-Host ""
Write-Host "  [OK] Ravenscan updated!" -ForegroundColor Green
'@ -Encoding UTF8

Write-Host ""
Write-Host "  Pulling Docker image..."
docker compose pull

Write-Host ""
Write-Host "  Starting Ravenscan..."
docker compose up -d

Write-Host ""
Write-Host "  Waiting for service to be ready..."
Start-Sleep -Seconds 5

Write-Host ""
Write-Host "  +--------------------------------------+"
Write-Host "  |   Installation complete!             |"
Write-Host "  |                                      |"
Write-Host "  |   Open: http://localhost:$Port            |"
Write-Host "  |                                      |"
Write-Host "  |   The Setup Wizard will guide you    |"
Write-Host "  |   through license activation         |"
Write-Host "  +--------------------------------------+"
Write-Host ""
Write-Host "  Useful commands:"
Write-Host "    .\start.ps1   - Start the scanner"
Write-Host "    .\stop.ps1    - Stop the scanner"
Write-Host "    .\update.ps1  - Update to latest version"
Write-Host ""
Write-Host "  [!] Back up .env — it holds the master key for your encrypted secrets." -ForegroundColor Yellow
Write-Host ""

Start-Process "http://localhost:$Port"
