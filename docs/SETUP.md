# PC-Free Setup Guide

PC-Free runs a Windows virtual machine using Docker and the [dockur/windows](https://github.com/dockur/windows) container. The browser interface is a remote display for that VM; it does not run Windows inside the browser itself.

## Before you start

The supported setup requires:

- A Linux host with Intel VT-x or AMD-V virtualization enabled.
- KVM available on the host at `/dev/kvm`.
- Docker Engine and the Docker Compose v2 plugin.
- At least 2 GB of available host RAM; 8 GB or more is recommended for a usable Windows desktop.
- At least 32 GB of free disk space. The default virtual disk is 64 GB and grows as needed.
- A valid Windows license where required by your use.

This repository does not provide Windows installation media or a Windows product license.

## First launch (Linux)

1. Clone your fork and enter its directory:

   ```bash
   git clone https://github.com/provader10-art/PC-Free-tonzenith.git
   cd PC-Free-tonzenith
   ```

2. Copy the example settings:

   ```bash
   cp .env.example .env
   ```

3. Open `.env` in a text editor. Set a strong, unique `WINDOWS_PASSWORD`. Adjust RAM, CPU, disk size, and Windows version if needed. Do not commit this file.

4. Start the VM:

   ```bash
   chmod +x scripts/*.sh
   ./scripts/start.sh
   ```

5. Open [http://localhost:8006](http://localhost:8006). The first boot downloads installation files and installs Windows; allow time for it to finish.

## Start, stop, logs, and status

Run these commands from the repository directory:

| Task | Command |
| --- | --- |
| Start | `docker compose up -d` |
| Stop (keep data) | `docker compose stop` |
| Start helper | `./scripts/start.sh` |
| Stop helper | `./scripts/stop.sh` |
| Status | `docker compose ps` |
| Follow logs | `docker compose logs -f windows` |
| Recent logs | `./scripts/status.sh` |

To remove the container but keep the VM files, run `docker compose down`.

**Destructive reset:** `docker compose down -v` does not remove the bind-mounted `data/windows` directory. To completely erase the VM, stop the service and manually delete `data/windows`. This permanently deletes the Windows installation and all files stored inside it. Back up anything important first.

## Configuration

Edit `.env`, then recreate the container with `docker compose up -d --force-recreate`.

| Setting | Default | Purpose |
| --- | --- | --- |
| `WINDOWS_VERSION` | `11` | Windows version requested from the image (for example, `10` or `11`) |
| `WINDOWS_LANGUAGE` | `English` | Windows installation language |
| `WINDOWS_USERNAME` | `PCFree` | Windows account name |
| `WINDOWS_PASSWORD` | Set by you | Windows account password |
| `WINDOWS_RAM` | `4G` | VM memory allocation |
| `WINDOWS_CPU_CORES` | `2` | VM virtual CPU count |
| `WINDOWS_DISK_SIZE` | `64G` | Virtual disk capacity |
| `WEB_PORT` | `8006` | Local browser interface port |
| `WEB_BIND_ADDRESS` | `127.0.0.1` | Host interface used for the browser port |

Changing installation settings after Windows has already been installed may not change the existing guest installation. Back up the data directory before experimenting.

## Platform notes

### Linux

Linux with working KVM is the recommended path. Check for KVM with:

```bash
ls -l /dev/kvm
```

If the device is missing, enable hardware virtualization in BIOS/UEFI and install the KVM packages for your distribution. Your user or Docker daemon must also have permission to access the device.

### Windows

The upstream container documents Docker Desktop on Windows 10 with nested virtualization enabled. This is not a standard Docker Desktop configuration on every machine. Confirm that Docker can expose KVM to the container before expecting the VM to start. See the upstream requirements before troubleshooting.

Run `Start-PC-Free.ps1` from PowerShell to validate the Compose configuration and start the service once your Docker environment is ready.

### macOS

The upstream container does not list macOS as a supported host for KVM acceleration. Do not assume that Docker Desktop on macOS can run this VM.

### GitHub Codespaces and free cloud hosting

Do not assume a Codespace can run this VM: Codespaces does not guarantee that nested virtualization or `/dev/kvm` is available. Codespaces also has usage quotas and may incur charges after included usage. This project is self-hosted software, not a free hosted Windows service.

## Network and security

- The web viewer is bound to `127.0.0.1` by default so it is only reachable from the Docker host.
- Do not change `WEB_BIND_ADDRESS` to `0.0.0.0` or expose port 8006 publicly unless you have put an authenticated private access layer in front of it.
- Do not publish RDP (3389) to the public internet.
- Use a unique Windows password and keep `.env` private.
- Treat files in `data/windows` as sensitive personal data.

## Troubleshooting

**Docker command not found:** Install Docker Engine and Docker Compose v2, then ensure the daemon is running.

**`/dev/kvm` missing:** The host does not currently expose KVM. Check BIOS/UEFI virtualization, kernel modules, and cloud-provider nested-virtualization support.

**Permission denied for `/dev/kvm`:** Check the device group and Docker daemon permissions. Do not solve this by making the entire container privileged unless you understand the security implications.

**Port 8006 is already in use:** Change `WEB_PORT` in `.env`, then recreate the service.

**Windows is still installing:** Follow logs with `docker compose logs -f windows`. The first installation is slower than later boots.

**Not enough RAM or disk:** Reduce VM allocations only if the host has enough resources for both Docker and Windows. Keep adequate free disk space for the VM image.

## Upstream documentation

- [dockur/windows README](https://github.com/dockur/windows)
- [dockur/windows environment variables](https://github.com/dockur/windows/blob/master/docs/environment.md)
- [Docker Compose documentation](https://docs.docker.com/compose/)


## PC-Free Control Center

Start the local dashboard from the repository root:

```bash
python3 control-center/server.py
```

Open http://localhost:8765. The dashboard uses Python's standard library and provides container status, KVM/Docker checks, settings editing, start/stop/restart controls, and recent logs. It binds to 127.0.0.1 by default. Do not expose the dashboard to an untrusted network.

On Windows, use `Start-Control-Center.ps1`.

### GitHub Codespaces development

The repository includes `.devcontainer/devcontainer.json`. Open the fork in Codespaces and the Control Center starts on forwarded port 8765. Codespaces is intended for source editing and dashboard development. The Windows VM still requires a host with `/dev/kvm`; Codespaces does not guarantee that device or nested virtualization.


### GitHub Codespaces: VM mode

1. Open this fork in Codespaces and rebuild the dev container after changing `.devcontainer/devcontainer.json`.
2. Wait for the Docker-in-Docker feature and dashboard to initialize. The dashboard appears on forwarded port 8765.
3. Create `.env` from `.env.example`, set a unique `WINDOWS_PASSWORD`, and save it.
4. Run `./scripts/start.sh` in the Codespaces terminal. The script selects the Codespaces software-emulation override and binds the desktop viewer to the forwarded interface.
5. Open forwarded port 8006 from the Ports panel, or use **Open Windows desktop** in the dashboard.

The Codespaces devcontainer uses the Docker-in-Docker feature. Its VM fallback sets `KVM=N`; this asks the upstream QEMU-based image to run without hardware acceleration. It is not equivalent to KVM and may be too slow for practical use. If the Codespaces host does not permit nested Docker, provide `/dev/net/tun`, or allocate sufficient memory, the guest will not start. The project cannot override those host restrictions.
