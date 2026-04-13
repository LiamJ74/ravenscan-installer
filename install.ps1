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

Write-Host "  Writing docker-compose.yml..."
$Compose = @"
services:
  ravenscan:
    image: $Image
    container_name: ravenscan
    restart: unless-stopped
    ports:
      - "${Port}:8080"
    volumes:
      - ravenscan-data:/home/ravenscan/.ravenscan
    environment:
      - TZ=Europe/Zurich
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
Write-Host "Updating Ravenscan..."
docker compose pull
docker compose up -d
Write-Host "Updated!"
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

Start-Process "http://localhost:$Port"
