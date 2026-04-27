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
