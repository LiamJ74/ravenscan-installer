#!/bin/bash
# =============================================================================
# Ravenscan - One-line installer
# Usage: curl -sL https://install.coderaft.io/ravenscan | bash
# =============================================================================

set -e

INSTALL_DIR="${INSTALL_DIR:-./ravenscan}"
IMAGE="ghcr.io/liamj74/ravenscan:latest"
PORT="${PORT:-8080}"

echo ""
echo "  ╔══════════════════════════════════════╗"
echo "  ║        Ravenscan - Installer         ║"
echo "  ║       Watching your perimeter.       ║"
echo "  ╚══════════════════════════════════════╝"
echo ""

check_command() {
    if ! command -v "$1" &> /dev/null; then
        echo "  ✗ $1 is required but not installed."
        exit 1
    fi
    echo "  ✓ $1 found"
}

echo "  Checking prerequisites..."
check_command docker
if ! docker compose version &> /dev/null; then
    echo "  ✗ Docker Compose v2 (docker compose) is required."
    exit 1
fi
echo "  ✓ docker compose found"
echo ""

echo "  Creating installation directory: ${INSTALL_DIR}"
mkdir -p "${INSTALL_DIR}"
cd "${INSTALL_DIR}"

# -----------------------------------------------------------------------------
# Generate .env with a master key. The master key is the ONLY secret kept on
# disk — all sensitive values (license, credentials) are encrypted in SQLite
# using this key. The key is generated once and never regenerated, so that
# a reinstall preserves access to the existing encrypted data volume.
# -----------------------------------------------------------------------------
if [ -f ".env" ] && grep -q "^RAVENSCAN_SECRET_KEY=" .env; then
    echo "  ✓ Existing .env detected — keeping current master key"
else
    if command -v openssl &> /dev/null; then
        MASTER_KEY=$(openssl rand -hex 32)
    else
        MASTER_KEY=$(head -c 32 /dev/urandom | od -An -tx1 | tr -d ' \n')
    fi
    cat > .env <<ENV
# Ravenscan local configuration
# ---------------------------------------------------------------------------
# RAVENSCAN_SECRET_KEY is the master key used to encrypt secrets stored in
# SQLite (license key, credentials, etc.). Keep this file private (chmod 600).
# It was generated once on install; do NOT regenerate it — existing encrypted
# data would become unreadable.
RAVENSCAN_SECRET_KEY=${MASTER_KEY}

# Runtime
RAVENSCAN_PORT=${PORT}
TZ=Europe/Zurich
ENV
    chmod 600 .env
    echo "  ✓ Generated .env with new master key"
fi

echo "  Writing docker-compose.yml..."
cat > docker-compose.yml <<COMPOSE
services:
  ravenscan:
    image: ${IMAGE}
    container_name: ravenscan
    restart: unless-stopped
    env_file:
      - .env
    ports:
      - "\${RAVENSCAN_PORT:-8080}:8080"
    volumes:
      - ravenscan-data:/home/ravenscan/.ravenscan
    # Uncomment for SYN scan / ARP discovery:
    # cap_add:
    #   - NET_RAW
    #   - NET_ADMIN

volumes:
  ravenscan-data:
COMPOSE

cat > start.sh <<'START'
#!/bin/bash
echo "Starting Ravenscan..."
docker compose up -d
echo ""
echo "  Ravenscan is running!"
echo "  Open: http://localhost:8080"
if command -v open &> /dev/null; then open http://localhost:8080; fi
if command -v xdg-open &> /dev/null; then xdg-open http://localhost:8080; fi
START
chmod +x start.sh

cat > stop.sh <<'STOP'
#!/bin/bash
echo "Stopping Ravenscan..."
docker compose down
echo "Done."
STOP
chmod +x stop.sh

cat > update.sh <<'UPDATE'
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
UPDATE
chmod +x update.sh

echo ""
echo "  Verifying image signature..."
if [ "${SKIP_COSIGN_VERIFY:-}" != "1" ]; then
    if command -v cosign &> /dev/null; then
        if cosign verify \
            --certificate-identity-regexp="^https://github.com/LiamJ74/" \
            --certificate-oidc-issuer="https://token.actions.githubusercontent.com" \
            "${IMAGE}" > /dev/null 2>&1; then
            echo "  ✓ Signature valid: ${IMAGE}"
        else
            if [ "${STRICT_COSIGN_VERIFY:-}" = "1" ]; then
                echo "  ✗ Signature verification FAILED (STRICT_COSIGN_VERIFY=1)"
                exit 1
            fi
            echo "  ⚠ Signature missing or invalid (continuing — set STRICT_COSIGN_VERIFY=1 to enforce)"
        fi
    else
        if [ "${STRICT_COSIGN_VERIFY:-}" = "1" ]; then
            echo "  ✗ cosign required (STRICT_COSIGN_VERIFY=1). Install: https://docs.sigstore.dev/cosign/installation"
            exit 1
        fi
        echo "  ⚠ cosign not installed — skipping (set STRICT_COSIGN_VERIFY=1 to enforce)"
    fi
fi

echo ""
echo "  Pulling Docker image..."
docker compose pull

echo ""
echo "  Starting Ravenscan..."
docker compose up -d

echo ""
echo "  Waiting for service to be ready..."
sleep 5

echo ""
echo "  ╔══════════════════════════════════════╗"
echo "  ║   Installation complete!             ║"
echo "  ║                                      ║"
echo "  ║   Open: http://localhost:${PORT}        ║"
echo "  ║                                      ║"
echo "  ║   The Setup Wizard will guide you    ║"
echo "  ║   through license activation         ║"
echo "  ╚══════════════════════════════════════╝"
echo ""
echo "  Useful commands:"
echo "    ./start.sh   - Start the scanner"
echo "    ./stop.sh    - Stop the scanner"
echo "    ./update.sh  - Update to latest version"
echo ""
echo "  ⚠  Back up .env — it holds the master key for your encrypted secrets."
echo ""

if command -v open &> /dev/null; then
    open "http://localhost:${PORT}"
elif command -v xdg-open &> /dev/null; then
    xdg-open "http://localhost:${PORT}"
fi
