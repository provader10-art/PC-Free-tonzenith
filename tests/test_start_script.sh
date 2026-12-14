#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

mkdir -p "$TMP/project/scripts" "$TMP/bin"
cp "$ROOT/scripts/start.sh" "$ROOT/scripts/compose.sh" "$TMP/project/scripts/"
chmod +x "$TMP/project/scripts/start.sh"
cp "$ROOT/docker-compose.yml" "$ROOT/docker-compose.codespaces.yml" "$ROOT/.env.example" "$TMP/project/"
cat > "$TMP/bin/docker" <<'MOCK'
#!/usr/bin/env bash
set -Eeuo pipefail
if [[ "$1" == "info" ]]; then exit 0; fi
if [[ "$1" == "compose" && "$2" == "version" ]]; then exit 0; fi
printf '%s\n' "$*" >> "$DOCKER_CALL_LOG"
if [[ "$1" == "compose" && "$*" == *" ps"* ]]; then
  echo "NAME  IMAGE  STATUS"
fi
MOCK
chmod +x "$TMP/bin/docker"
export PATH="$TMP/bin:$PATH"
export DOCKER_CALL_LOG="$TMP/docker-calls.log"
export CODESPACES=true

cd "$TMP/project"
if ./scripts/start.sh >/dev/null 2>&1; then
  echo "Expected first run to create .env and stop."
  exit 1
fi
[[ -f .env ]] || { echo "Expected .env to be created."; exit 1; }

if ./scripts/start.sh >/dev/null 2>&1; then
  echo "Expected the example password to be rejected."
  exit 1
fi
if grep -q 'compose .* up -d' "$DOCKER_CALL_LOG" 2>/dev/null; then
  echo "VM must not start with the example password."
  exit 1
fi

sed -i 's/^WINDOWS_PASSWORD=.*/WINDOWS_PASSWORD=ThisIsAValidTestPassword-123!/' .env
./scripts/start.sh >/dev/null

grep -q '^WEB_BIND_ADDRESS=0.0.0.0$' .env || { echo "Codespaces must bind the forwarded viewer to 0.0.0.0."; exit 1; }
grep -q 'docker-compose.codespaces.yml' "$DOCKER_CALL_LOG" || { echo "Codespaces Compose override was not selected."; exit 1; }
grep -q ' up -d' "$DOCKER_CALL_LOG" || { echo "Compose up was not called."; exit 1; }
[[ -d data/windows && -d data/shared ]] || { echo "Persistent data directories were not created."; exit 1; }

echo "Startup smoke tests passed."
