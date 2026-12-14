#!/usr/bin/env bash
set -Eeuo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"
source scripts/compose.sh

if ! command -v docker >/dev/null 2>&1; then
  echo "ERROR: Docker is not installed or is not on PATH."
  exit 1
fi
if ! docker info >/dev/null 2>&1; then
  echo "ERROR: Docker CLI exists, but its daemon is not reachable."
  echo "In Codespaces, rebuild the dev container so the Docker-in-Docker feature starts."
  exit 1
fi
if ! docker compose version >/dev/null 2>&1; then
  echo "ERROR: Docker Compose v2 is unavailable."
  exit 1
fi
if [[ ! -f .env ]]; then
  cp .env.example .env
  echo "Created .env. Edit WINDOWS_PASSWORD to a strong, unique password, then run again."
  exit 1
fi
if grep -Eq '^WINDOWS_PASSWORD=ChangeThisToALongUniquePassword
echo "Validating Docker Compose configuration ($PCFREE_RUNTIME_MODE mode)..."
pcfree_compose config --quiet
echo "Starting PC-Free. First boot downloads and installs Windows 10 and may take a long time."
pcfree_compose up -d
echo
pcfree_compose ps
echo
echo "Open the forwarded/local desktop viewer on port ${WEB_PORT:-8006}."
if [[ "$PCFREE_RUNTIME_MODE" == "kvm" ]]; then
  echo "KVM hardware acceleration is enabled."
else
  echo "WARNING: QEMU software emulation is enabled. Expect very slow Windows performance."
fi
echo "Live logs: docker compose ${PCFREE_COMPOSE_FILES[*]} logs -f windows"
 .env; then
  echo "ERROR: Change the example password in .env before starting."
  exit 1
fi
if [[ "${CODESPACES:-}" == "true" ]]; then
  if grep -q '^WEB_BIND_ADDRESS=' .env; then
    sed -i 's/^WEB_BIND_ADDRESS=.*/WEB_BIND_ADDRESS=0.0.0.0/' .env
  else
    echo 'WEB_BIND_ADDRESS=0.0.0.0' >> .env
  fi
fi
mkdir -p data/windows data/shared
echo "Validating Docker Compose configuration ($PCFREE_RUNTIME_MODE mode)..."
pcfree_compose config --quiet
echo "Starting PC-Free. First boot downloads and installs Windows 10 and may take a long time."
pcfree_compose up -d
echo
pcfree_compose ps
echo
echo "Open the forwarded/local desktop viewer on port ${WEB_PORT:-8006}."
if [[ "$PCFREE_RUNTIME_MODE" == "kvm" ]]; then
  echo "KVM hardware acceleration is enabled."
else
  echo "WARNING: QEMU software emulation is enabled. Expect very slow Windows performance."
fi
echo "Live logs: docker compose ${PCFREE_COMPOSE_FILES[*]} logs -f windows"
