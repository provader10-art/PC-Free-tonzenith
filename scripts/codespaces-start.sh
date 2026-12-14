#!/usr/bin/env bash
set -Eeuo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

# The nested Docker daemon needs the tun device for the dockur/windows network.
if [[ ! -c /dev/net/tun ]]; then
  if command -v sudo >/dev/null 2>&1; then
    sudo mkdir -p /dev/net
    sudo mknod /dev/net/tun c 10 200 2>/dev/null || true
    sudo chmod 0666 /dev/net/tun 2>/dev/null || true
  fi
fi

if command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1; then
  echo "Docker-in-Docker daemon is ready."
else
  echo "WARNING: Docker daemon is not ready. Dashboard will start, but VM actions will remain unavailable."
fi

nohup env PCFREE_CONTROL_HOST=0.0.0.0 PCFREE_CONTROL_PORT=8765 CODESPACES=true python3 control-center/server.py > /tmp/pc-free-control-center.log 2>&1 &
echo "PC-Free Control Center startup requested on port 8765."
