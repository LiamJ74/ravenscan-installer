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

echo "  Writing docker-compose.yml..."
cat > docker-compose.yml <<COMPOSE
services:
  ravenscan:
    image: ${IMAGE}
    container_name: ravenscan
    restart: unless-stopped
    ports:
      - "${PORT}:8080"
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
echo "Updating Ravenscan..."
docker compose pull
docker compose up -d
echo "Updated!"
UPDATE
chmod +x update.sh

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

if command -v open &> /dev/null; then
    open "http://localhost:${PORT}"
elif command -v xdg-open &> /dev/null; then
    xdg-open "http://localhost:${PORT}"
fi
