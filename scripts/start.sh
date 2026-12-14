#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

if ! command -v docker >/dev/null 2>&1; then
  echo "ERROR: Docker is not installed or is not on PATH."
  echo "Install Docker Engine and the Docker Compose plugin, then try again."
  exit 1
fi

if ! docker compose version >/dev/null 2>&1; then
  echo "ERROR: Docker Compose v2 is unavailable."
  echo "Install the Docker Compose plugin, then try again."
  exit 1
fi

if [[ ! -f .env ]]; then
  cp .env.example .env
  echo "Created .env from .env.example."
  echo "IMPORTANT: Edit .env and replace WINDOWS_PASSWORD with a strong, unique password."
  echo "Then run this script again."
  exit 1
fi

if grep -Eq '^WINDOWS_PASSWORD=ChangeThisToALongUniquePassword$' .env; then
  echo "ERROR: Change the example password in .env before starting."
  exit 1
fi

if [[ ! -e /dev/kvm ]]; then
  echo "ERROR: /dev/kvm was not found."
  echo "PC-Free needs a host with KVM hardware virtualization for the supported setup."
  echo "Enable Intel VT-x or AMD-V in firmware and install/enable KVM on the Linux host."
  echo "See docs/SETUP.md for platform notes."
  exit 1
fi

mkdir -p data/windows data/shared

echo "Validating Docker Compose configuration..."
docker compose config --quiet

echo "Starting PC-Free. The first Windows installation can take a while."
docker compose up -d

echo
echo "Container status:"
docker compose ps
echo
echo "When Windows is ready, open: http://localhost:${WEB_PORT:-8006}"
echo "Live logs: docker compose logs -f windows"
