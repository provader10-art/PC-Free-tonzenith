#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"
source scripts/compose.sh

fail() {
  echo "ERROR: $*" >&2
  exit 1
}

command -v docker >/dev/null 2>&1 || fail "Docker is not installed or is not on PATH."

if ! docker info >/dev/null 2>&1; then
  if [[ "${CODESPACES:-}" == "true" ]]; then
    fail "Docker is not reachable through the Codespaces Docker socket. Rebuild the dev container and verify the Docker-from-Docker feature."
  fi
  fail "Docker daemon is not reachable. Start Docker Desktop or Docker Engine and retry."
fi

docker compose version >/dev/null 2>&1 || fail "Docker Compose v2 is unavailable."

if [[ ! -f .env ]]; then
  cp .env.example .env
  echo "Created .env. Set WINDOWS_PASSWORD to a strong, unique password, then run this script again."
  exit 1
fi

if grep -Eq '^WINDOWS_PASSWORD=(|ChangeThisToALongUniquePassword)$' .env; then
  fail "Change the example or empty WINDOWS_PASSWORD in .env before starting."
fi

if [[ "${CODESPACES:-}" == "true" ]]; then
  if grep -q '^WEB_BIND_ADDRESS=' .env; then
    sed -i 's/^WEB_BIND_ADDRESS=.*/WEB_BIND_ADDRESS=0.0.0.0/' .env
  else
    printf '\nWEB_BIND_ADDRESS=0.0.0.0\n' >> .env
  fi
fi

mkdir -p data/windows data/shared

echo "Validating Docker Compose configuration ($PCFREE_RUNTIME_MODE mode)..."
pcfree_compose config --quiet || fail "Docker Compose configuration is invalid. Check .env and the Compose output above."

echo "Starting PC-Free. First boot downloads and installs Windows 10 and may take a long time."
pcfree_compose up -d || fail "PC-Free failed to start. Inspect logs with: docker compose ${PCFREE_COMPOSE_FILES[*]} logs --tail=100 windows"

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
