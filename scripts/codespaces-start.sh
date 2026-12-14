#!/usr/bin/env bash
set -Eeuo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

if command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1; then
  echo "Codespaces Docker socket is reachable."
else
  echo "WARNING: Docker is not reachable through the Codespaces host socket. The dashboard will start, but VM controls will be unavailable."
fi

if [[ ! -c /dev/net/tun ]]; then
  echo "WARNING: /dev/net/tun is not visible in this Codespace. The Windows container may fail to create its network device."
fi

nohup env PCFREE_CONTROL_HOST=0.0.0.0 PCFREE_CONTROL_PORT=8765 CODESPACES=true python3 control-center/server.py > /tmp/pc-free-control-center.log 2>&1 &
echo "PC-Free Control Center startup requested on port 8765."
