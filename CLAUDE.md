# Ravenscan Installer -- Claude context

Installer scripts for Ravenscan network scanner.

## What it does

`install.sh` and `install.ps1`:
1. Check prerequisites (Docker, Docker Compose v2)
2. Create install directory (`./ravenscan` by default)
3. Generate `.env` with a `RAVENSCAN_SECRET_KEY` master key (preserves existing on reinstall)
4. Write `docker-compose.yml` with a single `ravenscan` service
5. Write helper scripts: `start.sh`, `stop.sh`, `update.sh`
6. Pull image and run `docker compose up -d`

Image: `ghcr.io/liamj74/ravenscan:latest`. Default port: 8080.

## Branch

Uses `master` (not `main`). The Cloudflare Worker at `install.coderaft.io` hardcodes `/master/install.sh` in the URL.

## Routing

Served via:
- `install.coderaft.io/ravenscan` (bash)
- `install.coderaft.io/ravenscan.ps1` (PowerShell)

Worker source lives in `LiamJ74/entra-audit-installer/worker.js`.

## Sync with image

The installer's `docker-compose.yml` template uses `:latest` tag. Only update the template here if services, ports, or volumes change in the Ravenscan image.
