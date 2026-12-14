#!/usr/bin/env bash
set -Eeuo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"
source scripts/compose.sh
command -v docker >/dev/null 2>&1 || { echo "ERROR: Docker is not installed."; exit 1; }
pcfree_compose ps
echo
echo "Recent logs:"
pcfree_compose logs --tail=40 windows
echo
echo "Runtime mode: $PCFREE_RUNTIME_MODE"
