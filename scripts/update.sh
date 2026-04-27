#!/bin/bash
set -e

# Self-update: download latest update script from GitHub
SELF_URL="https://raw.githubusercontent.com/LiamJ74/ravenscan-installer/master/scripts/update.sh"
LATEST=$(curl -fsSL "$SELF_URL" 2>/dev/null || true)
if [ -n "$LATEST" ] && [ ${#LATEST} -gt 50 ]; then
    echo "$LATEST" > update.sh.tmp
    if ! cmp -s update.sh update.sh.tmp 2>/dev/null; then
        mv update.sh.tmp update.sh && chmod +x update.sh
        echo "  ✓ Update script refreshed from GitHub"
        exec bash update.sh "$@"
    else
        rm -f update.sh.tmp
    fi
fi

echo "Updating Ravenscan..."
docker compose pull
docker compose up -d --force-recreate --remove-orphans
echo ""
echo "  ✓ Ravenscan updated!"
echo "  Open: http://localhost:${RAVENSCAN_PORT:-8080}"
