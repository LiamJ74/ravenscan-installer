# ravenscan-installer — Release host for the native capture daemon

**This repository no longer ships an end-user installer.**

Ravenscan is installed and updated through the unified Coderaft Platform
oneliner:

```bash
curl -fsSL https://install.coderaft.io | bash
```

The platform dashboard activates a license and deploys Ravenscan via Docker.

## What this repo still does

It hosts GitHub Releases that publish the native packet-capture daemon
binaries used by Ravenscan on Docker Desktop hosts (macOS / Windows), where
containers cannot see the host's real network interfaces. The current
release is `capture-v0.1.0` — `coderaft-installer/install.sh` and
`install.ps1` download it during platform setup when the host is macOS or
Windows.

Future supply-chain or install changes should land in
[coderaft-installer](https://github.com/LiamJ74/coderaft-installer).
The capture daemon source and release artifacts stay here.

— Coderaft, 2026-04-30
