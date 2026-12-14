#!/usr/bin/env python3
"""Local PC-Free control center. Uses only the Python standard library."""
from __future__ import annotations

import json
import os
import platform
import re
import shutil
import subprocess
import tempfile
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlparse

ROOT = Path(__file__).resolve().parents[1]
WEB = Path(__file__).resolve().parent / "web"
ENV_FILE = ROOT / ".env"
ENV_EXAMPLE = ROOT / ".env.example"
PORT = int(os.environ.get("PCFREE_CONTROL_PORT", "8765"))
HOST = os.environ.get("PCFREE_CONTROL_HOST", "127.0.0.1")
MAX_BODY = 16_384

DEFAULTS = {
    "WINDOWS_VERSION": "10",
    "WINDOWS_LANGUAGE": "English",
    "WINDOWS_USERNAME": "PCFree",
    "WINDOWS_RAM": "4G",
    "WINDOWS_CPU_CORES": "2",
    "WINDOWS_DISK_SIZE": "64G",
    "WEB_BIND_ADDRESS": "127.0.0.1",
    "WEB_PORT": "8006",
}
ALLOWED = set(DEFAULTS) | {"WINDOWS_PASSWORD"}
VALIDATORS = {
    "WINDOWS_VERSION": re.compile(r"^(10|10l|10e|11|11l|11e)$"),
    "WINDOWS_LANGUAGE": re.compile(r"^[A-Za-z0-9_-]{2,32}$"),
    "WINDOWS_USERNAME": re.compile(r"^[A-Za-z0-9_.-]{1,32}$"),
    "WINDOWS_RAM": re.compile(r"^[1-9][0-9]?(?:G|M)$"),
    "WINDOWS_CPU_CORES": re.compile(r"^[1-9][0-9]?$"),
    "WINDOWS_DISK_SIZE": re.compile(r"^[1-9][0-9]{0,3}G$"),
    "WEB_BIND_ADDRESS": re.compile(r"^(127\.0\.0\.1|0\.0\.0\.0)$"),
    "WEB_PORT": re.compile(r"^[0-9]{2,5}$"),
    "WINDOWS_PASSWORD": re.compile(r"^[A-Za-z0-9!@#%^&*()_+=.,?-]{12,128}$"),
}


def read_env() -> dict[str, str]:
    values = dict(DEFAULTS)
    if ENV_FILE.exists():
        for line in ENV_FILE.read_text(encoding="utf-8").splitlines():
            line = line.strip()
            if not line or line.startswith("#") or "=" not in line:
                continue
            key, value = line.split("=", 1)
            if key in ALLOWED:
                values[key] = value.strip().strip('"').strip("'")
    if os.environ.get("CODESPACES", "").lower() == "true":
        values["WEB_BIND_ADDRESS"] = "0.0.0.0"
    return values


def runtime_mode() -> str:
    if os.environ.get("CODESPACES", "").lower() == "true":
        return "codespaces-software"
    return "kvm" if Path("/dev/kvm").exists() else "software"


def docker_available() -> bool:
    if shutil.which("docker") is None:
        return False
    try:
        check = subprocess.run(["docker", "info"], capture_output=True, text=True, timeout=8, check=False)
        return check.returncode == 0
    except (subprocess.TimeoutExpired, OSError):
        return False


def compose(args: list[str], timeout: int = 20) -> subprocess.CompletedProcess[str]:
    files = ["-f", "docker-compose.yml"]
    mode = runtime_mode()
    if mode == "kvm":
        files += ["-f", "docker-compose.kvm.yml"]
    elif mode == "codespaces-software":
        files += ["-f", "docker-compose.codespaces.yml"]
    return subprocess.run(
        ["docker", "compose", *files, *args],
        cwd=ROOT,
        capture_output=True,
        text=True,
        timeout=timeout,
        check=False,
    )


def snapshot() -> dict:
    values = read_env()
    if not ENV_FILE.exists() and ENV_EXAMPLE.exists():
        pass
    docker = docker_available()
    kvm = Path("/dev/kvm").exists()
    mode = runtime_mode()
    result = {
        "project": "PC-Free",
        "platform": platform.platform(),
        "dockerAvailable": docker,
        "kvmAvailable": kvm,
        "runtimeMode": mode,
        "envConfigured": ENV_FILE.exists(),
        "settings": {k: v for k, v in values.items() if k != "WINDOWS_PASSWORD"},
        "passwordConfigured": bool(values.get("WINDOWS_PASSWORD")) and values.get("WINDOWS_PASSWORD") != "ChangeThisToALongUniquePassword",
        "status": "unavailable",
        "container": None,
        "logs": "",
        "message": "",
    }
    if not docker:
        result["message"] = "Docker daemon is unavailable. In Codespaces, rebuild the dev container and check the Docker-from-Docker feature."
        return result
    if mode != "kvm":
        result["message"] = "Software emulation is selected. The dashboard and VM controls are available, but Windows performance will be significantly slower without KVM."
    try:
        ps = compose(["ps", "--format", "json"], timeout=12)
        if ps.returncode == 0:
            rows = []
            try:
                decoded = json.loads(ps.stdout)
                rows = decoded if isinstance(decoded, list) else [decoded]
            except json.JSONDecodeError:
                for line in ps.stdout.splitlines():
                    try:
                        rows.append(json.loads(line))
                    except json.JSONDecodeError:
                        continue
            container = next((x for x in rows if x.get("Service") == "windows" or x.get("Name") == "pc-free-windows"), None)
            result["container"] = container
            state = str((container or {}).get("State", "")).lower()
            result["status"] = "running" if state == "running" else ("stopped" if container else "not_created")
        else:
            result["message"] = (ps.stderr or ps.stdout).strip()[-700:]
    except (subprocess.TimeoutExpired, OSError) as exc:
        result["message"] = str(exc)
    try:
        logs = compose(["logs", "--tail=35", "--no-color", "windows"], timeout=12)
        result["logs"] = (logs.stdout + logs.stderr)[-9000:]
    except (subprocess.TimeoutExpired, OSError) as exc:
        result["logs"] = str(exc)
    return result


class Handler(BaseHTTPRequestHandler):
    server_version = "PCFreeControlCenter/1.0"

    def log_message(self, fmt: str, *args) -> None:
        print("[control-center] " + (fmt % args))

    def send_json(self, status: int, payload: dict) -> None:
        data = json.dumps(payload).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(data)))
        self.send_header("Cache-Control", "no-store")
        self.send_header("X-Content-Type-Options", "nosniff")
        self.end_headers()
        self.wfile.write(data)

    def send_file(self, path: Path) -> None:
        if not path.is_file() or WEB not in path.parents:
            self.send_error(404)
            return
        data = path.read_bytes()
        content_type = {".html": "text/html; charset=utf-8", ".css": "text/css; charset=utf-8", ".js": "application/javascript; charset=utf-8"}.get(path.suffix, "application/octet-stream")
        self.send_response(200)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(data)))
        self.send_header("X-Content-Type-Options", "nosniff")
        self.send_header("Cache-Control", "no-cache")
        self.end_headers()
        self.wfile.write(data)

    def read_body(self) -> dict:
        length = int(self.headers.get("Content-Length", "0"))
        if length < 1 or length > MAX_BODY:
            raise ValueError("Request body is missing or too large.")
        raw = self.rfile.read(length)
        value = json.loads(raw.decode("utf-8"))
        if not isinstance(value, dict):
            raise ValueError("Expected a JSON object.")
        return value

    def check_origin(self) -> bool:
        origin = self.headers.get("Origin")
        if not origin:
            return True
        return urlparse(origin).netloc == self.headers.get("Host")

    def do_GET(self) -> None:
        parsed = urlparse(self.path)
        if parsed.path == "/api/status":
            self.send_json(200, snapshot())
            return
        if parsed.path == "/" or parsed.path == "/index.html":
            self.send_file(WEB / "index.html")
            return
        if parsed.path in ("/styles.css", "/app.js"):
            self.send_file(WEB / parsed.path.lstrip("/"))
            return
        self.send_error(404)

    def do_POST(self) -> None:
        if not self.check_origin():
            self.send_json(403, {"error": "Cross-origin requests are not allowed."})
            return
        try:
            body = self.read_body()
            action = urlparse(self.path).path
            if action == "/api/settings":
                self.save_settings(body)
            elif action == "/api/action":
                self.run_action(body)
            else:
                self.send_json(404, {"error": "Unknown endpoint."})
        except (ValueError, json.JSONDecodeError) as exc:
            self.send_json(400, {"error": str(exc)})
        except Exception as exc:
            self.send_json(500, {"error": str(exc)})

    def save_settings(self, submitted: dict) -> None:
        unknown = set(submitted) - ALLOWED
        if unknown:
            self.send_json(400, {"error": "Unsupported settings: " + ", ".join(sorted(unknown))})
            return
        current = read_env()
        updated = dict(current)
        for key, value in submitted.items():
            if not isinstance(value, str):
                self.send_json(400, {"error": f"{key} must be text."})
                return
            if key == "WINDOWS_PASSWORD" and value == "":
                continue
            if not VALIDATORS[key].fullmatch(value):
                self.send_json(400, {"error": f"{key} has an invalid value. Check the field format."})
                return
            if key == "WEB_PORT" and not 1024 <= int(value) <= 65535:
                self.send_json(400, {"error": "WEB_PORT must be between 1024 and 65535."})
                return
            if key == "WINDOWS_PASSWORD" and value == "ChangeThisToALongUniquePassword":
                self.send_json(400, {"error": "Choose a unique Windows password instead of the example password."})
                return
            updated[key] = value
        if not updated.get("WINDOWS_PASSWORD") or updated["WINDOWS_PASSWORD"] == "ChangeThisToALongUniquePassword":
            self.send_json(400, {"error": "Set a unique Windows password before saving your settings."})
            return
        if os.environ.get("CODESPACES", "").lower() == "true":
            updated["WEB_BIND_ADDRESS"] = "0.0.0.0"
        lines = [
            "# Managed by PC-Free Control Center. Keep this file private.",
            *[f"{key}={updated[key]}" for key in DEFAULTS],
            f"WINDOWS_PASSWORD={updated['WINDOWS_PASSWORD']}",
        ]
        old = ENV_FILE.read_bytes() if ENV_FILE.exists() else None
        fd, temp_name = tempfile.mkstemp(prefix=".env.", dir=ROOT)
        try:
            with os.fdopen(fd, "w", encoding="utf-8") as stream:
                stream.write("\n".join(lines) + "\n")
            os.chmod(temp_name, 0o600)
            os.replace(temp_name, ENV_FILE)
            if docker_available():
                check = compose(["config", "--quiet"], timeout=20)
                if check.returncode != 0:
                    if old is None:
                        ENV_FILE.unlink(missing_ok=True)
                    else:
                        ENV_FILE.write_bytes(old)
                    self.send_json(400, {"error": "Docker Compose rejected the configuration: " + (check.stderr or check.stdout).strip()[-500:]})
                    return
        finally:
            if os.path.exists(temp_name):
                os.unlink(temp_name)
        self.send_json(200, {"ok": True, "message": "Settings saved. Recreate the VM container to apply changed settings.", "settings": {k: v for k, v in updated.items() if k != "WINDOWS_PASSWORD"}})

    def run_action(self, body: dict) -> None:
        action = body.get("action")
        commands = {
            "start": ["up", "-d"],
            "stop": ["stop", "windows"],
            "restart": ["restart", "windows"],
        }
        if action not in commands:
            self.send_json(400, {"error": "Choose start, stop, or restart."})
            return
        if not docker_available():
            self.send_json(503, {"error": "Docker is not installed or is not available on PATH."})
            return
        if action == "start":
            if not docker_available():
                self.send_json(503, {"error": "Docker daemon is not reachable. Check the Codespaces Codespaces Docker socket setup or start Docker Desktop."})
                return
            if not ENV_FILE.exists():
                self.send_json(400, {"error": "Create your .env settings first."})
                return
            password = read_env().get("WINDOWS_PASSWORD", "")
            if not password or password == "ChangeThisToALongUniquePassword":
                self.send_json(400, {"error": "Set a unique WINDOWS_PASSWORD in Settings before starting."})
                return
        try:
            result = compose(commands[action], timeout=90)
        except subprocess.TimeoutExpired:
            self.send_json(504, {"error": "Docker Compose timed out. Check the container logs."})
            return
        output = (result.stdout + result.stderr).strip()
        if result.returncode != 0:
            self.send_json(500, {"error": output[-1200:] or "Docker Compose failed."})
            return
        messages = {
            "start": "Windows container started. The first installation can take a long time. " + ("KVM acceleration is enabled." if runtime_mode() == "kvm" else "Software emulation is active; expect significantly slower performance."),
            "stop": "Windows container stopped. Your VM data was kept.",
            "restart": "Windows container restarted.",
        }
        self.send_json(200, {"ok": True, "message": messages[action]})


if __name__ == "__main__":
    print(f"PC-Free Control Center listening on http://{HOST}:{PORT}")
    print("Keep this dashboard private. The default bind address is localhost.")
    ThreadingHTTPServer((HOST, PORT), Handler).serve_forever()
