#!/usr/bin/env bash
set -Eeuo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"
if ! command -v python3 >/dev/null 2>&1; then
  echo "ERROR: Python 3 is required to run the PC-Free Control Center."
  exit 1
fi
exec python3 control-center/server.py
