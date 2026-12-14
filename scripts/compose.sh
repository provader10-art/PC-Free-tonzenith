#!/usr/bin/env bash
# Shared Compose selection for native Linux hosts and GitHub Codespaces.
PCFREE_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PCFREE_COMPOSE_FILES=(-f "$PCFREE_ROOT/docker-compose.yml")

if [[ "${CODESPACES:-}" == "true" ]]; then
  PCFREE_COMPOSE_FILES+=(-f "$PCFREE_ROOT/docker-compose.codespaces.yml")
  export PCFREE_RUNTIME_MODE="codespaces-software"
elif [[ -e /dev/kvm ]]; then
  PCFREE_COMPOSE_FILES+=(-f "$PCFREE_ROOT/docker-compose.kvm.yml")
  export PCFREE_RUNTIME_MODE="kvm"
else
  export PCFREE_RUNTIME_MODE="software"
fi

pcfree_compose() {
  docker compose "${PCFREE_COMPOSE_FILES[@]}" "$@"
}
