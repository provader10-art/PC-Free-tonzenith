# PC-Free — self-hosted Windows desktop in your browser

PC-Free packages the [dockur/windows](https://github.com/dockur/windows) virtual machine with a browser-based remote desktop interface. This fork adds a beginner-friendly Docker Compose setup, example configuration, launch helpers, and a clearer setup guide.

> **Important:** PC-Free is self-hosted software. It does not provide a free hosted Windows computer. You supply the machine, storage, network, and Windows licensing required for your use. GitHub Codespaces and other cloud environments may not expose the nested virtualization/KVM support this VM needs, and cloud usage can incur charges.

## Quick start

### What you need

- A Linux host with hardware virtualization (Intel VT-x or AMD-V) enabled and available as `/dev/kvm` is recommended for good performance.
- Docker Engine and the Docker Compose v2 plugin.
- At least 2 GB of available RAM; 8 GB or more is recommended for a more comfortable Windows desktop.
- At least 32 GB of free disk space.
- A valid Windows license where required.

The upstream container documents Linux with KVM as the recommended host. See its [requirements](https://github.com/dockur/windows#requirements-) before using Windows or another platform.

### 1. Download your fork

```bash
git clone https://github.com/provader10-art/PC-Free-tonzenith.git
cd PC-Free-tonzenith
```

### 2. Create your private settings file

```bash
cp .env.example .env
```

Open `.env` and change `WINDOWS_PASSWORD` to a strong, unique password. You can also change the Windows version, memory, CPU, and disk size there.

**Never commit your real `.env` file.** It is excluded by `.gitignore`.

### 3. Start PC-Free

On Linux:

```bash
chmod +x scripts/*.sh
./scripts/start.sh
```

The helper script detects `/dev/kvm` and enables hardware acceleration automatically. If KVM is unavailable, it selects QEMU software emulation, which is much slower. For manual Compose use on a KVM Linux host:

```bash
docker compose -f docker-compose.yml -f docker-compose.kvm.yml up -d
```

On Windows PowerShell, after configuring Docker Desktop:

```powershell
.\Start-PC-Free.ps1
```

Use `-UseKvm` only if your Docker host actually exposes `/dev/kvm` to containers:

```powershell
.\Start-PC-Free.ps1 -UseKvm
```

### 4. Open your Windows desktop

Go to **http://localhost:8006**.

The first launch downloads the Windows installation files and creates the virtual machine. It can take several minutes. Follow the setup with:

```bash
docker compose logs -f windows
```

## Everyday commands

Run these from the repository folder:

| Action | Command |
| --- | --- |
| Start | `./scripts/start.sh` |
| Stop and keep files | `./scripts/stop.sh` |
| Restart | `./scripts/restart.sh` |
| See status | `docker compose ps` |
| Follow logs | `docker compose logs -f windows` |
| Stop and remove container | `docker compose down` |

Linux helper scripts are also included:

- `./scripts/start.sh` — checks Docker and configuration, then selects KVM or software emulation based on the host.
- `./scripts/stop.sh` — stops the VM without deleting its data.
- `./scripts/restart.sh` — restarts the VM without deleting its data.
- `./scripts/status.sh` — shows container status and recent logs.
- The helper scripts automatically enable KVM on Linux hosts where `/dev/kvm` is present; otherwise they use software emulation.

## Configure your VM

All personal settings are in `.env`. Windows 10 Pro is the default guest. Windows 10 Pro, LTSC, and Enterprise are supported by the upstream image. Windows 11 Pro, LTSC, and Enterprise are also selectable. The defaults are intentionally modest:

| Variable | Default | Description |
| --- | --- | --- |
| `WINDOWS_VERSION` | `10` | Windows guest: `10`, `10l`, `10e`, `11`, `11l`, or `11e` |
| `WINDOWS_LANGUAGE` | `English` | Installation language |
| `WINDOWS_USERNAME` | `PCFree` | Windows account name |
| `WINDOWS_PASSWORD` | You choose | Windows account password |
| `WINDOWS_RAM` | `4G` | RAM assigned to the VM |
| `WINDOWS_CPU_CORES` | `2` | Virtual CPU cores |
| `WINDOWS_DISK_SIZE` | `64G` | Virtual disk capacity |
| `WEB_PORT` | `8006` | Browser interface port |
| `WEB_BIND_ADDRESS` | `127.0.0.1` | Host interface for the browser interface |

After changing settings, apply them with:

```bash
docker compose up -d --force-recreate
```

Some installation options only take effect when the VM is first created. Back up your VM data before making major changes.

## Where your data lives

- `data/windows/` — persistent Windows virtual disk and machine files.
- `data/shared/` — host folder mounted for file exchange, where supported by the upstream image.
- `.env` — private configuration and password; do not share it.

Stopping or recreating the container does not remove the Windows data.

**To permanently erase the VM:** stop the container, then manually delete `data/windows/`. This permanently removes Windows and every file inside it. Back up anything important first.

## Security

- The browser port binds to `127.0.0.1` by default and is not intended to be exposed directly to the public internet.
- Do not set `WEB_BIND_ADDRESS=0.0.0.0` unless you have configured an authenticated private access layer and understand the exposure.
- Do not publish RDP port 3389 directly to the internet.
- Use a unique Windows password and keep `.env` private.
- Treat the VM disk and shared folder as sensitive data.

## Platform compatibility

| Host | Status |
| --- | --- |
| Linux with working KVM | Recommended |
| Windows 11 + Docker Desktop | Upstream-supported only when nested virtualization/KVM is available; software emulation is slower |
| Windows 10 + Docker Desktop | Not supported by the upstream dockur/windows requirements |
| macOS + Docker Desktop | Not listed as a supported KVM host by the upstream project |
| GitHub Codespaces | Docker-from-Docker + software-emulation fallback configured; actual guest startup depends on Codespaces host permissions, TUN, and available resources |
| Generic VPS/cloud VM | Only if the provider supports nested virtualization and exposes KVM |

GitHub Codespaces is configured with Docker-from-Docker and a QEMU software-emulation fallback. It can run the dashboard and may run the Windows guest without KVM, but performance can be extremely slow. Codespaces does not guarantee Docker socket access, the TUN device, sufficient RAM, or permission to run this workload. A 4-core / 16-GB Codespace is a practical starting point, not a guarantee. Usage can incur charges. For a reliable Windows desktop, use a Linux host with KVM.

## Documentation

- [Beginner setup and troubleshooting guide](docs/SETUP.md)
- [Quick Start website page](quickstart.html)
- [Full documentation website](docs.html)
- [Frequently asked questions](faq.html)
- [Upstream dockur/windows documentation](https://github.com/dockur/windows)
- [Upstream environment variables](https://github.com/dockur/windows/blob/master/docs/environment.md)

## Troubleshooting

**`/dev/kvm` does not exist:** Enable Intel VT-x or AMD-V in BIOS/UEFI and configure KVM on the Linux host. If you are using a VPS, ask the provider whether nested virtualization is supported.

**Docker cannot access KVM:** Check the device permissions and ensure the Docker daemon can access `/dev/kvm`. Avoid making the container privileged as a quick fix.

**Port 8006 is busy:** Change `WEB_PORT` in `.env`, then recreate the container.

**Windows is still installing:** The first boot is slower. Follow the container logs and wait for installation to finish.

**Not enough memory or disk:** Reduce the VM allocation only if the host still has enough resources for Docker and the guest OS. Keep free disk space available for the virtual disk.

If you still need help, open an issue in [this fork](https://github.com/provader10-art/PC-Free-tonzenith/issues) and include the relevant logs. Remove passwords, tokens, and other private information before posting.

## Credits and license

This fork builds on the original [PC-Free project by JephersonRD](https://github.com/jephersonRD/PC-Free) and the [dockur/windows](https://github.com/dockur/windows) container. Review the upstream repositories for their respective licenses and attribution requirements before redistributing modified copies.

The original repository metadata does not declare a license file in this fork. Do not assume that the upstream website's badges alone grant rights to redistribute every asset or file.


## PC-Free Control Center

Launch the local dashboard from the repository root:

```bash
python3 control-center/server.py
```

Open **http://localhost:8765**. It uses only Python's standard library and provides VM status, Docker/KVM checks, configuration editing, start/stop/restart controls, and recent logs. Keep it on localhost and do not expose it to an untrusted network.

On Windows, run `Start-Control-Center.ps1`.

### GitHub Codespaces

Open [your fork in GitHub Codespaces](https://github.com/codespaces/new?repo=provader10-art%2FPC-Free-tonzenith). The included devcontainer provides the Codespaces host Docker socket through Docker-from-Docker, forwards ports 8765 and 8006 privately, and starts the dashboard. Use the VM-mode steps below to start Windows 10 through software emulation when KVM is unavailable. Codespaces host restrictions and resource limits can still prevent the guest from booting; usage may incur charges.

The saved Windows password is never returned to the browser. Settings are validated and written to the ignored, private `.env` file.


### GitHub Codespaces: VM mode

1. Open this fork in Codespaces and rebuild the dev container after changing `.devcontainer/devcontainer.json`.
2. Wait for the Docker-from-Docker feature and dashboard to initialize. The dashboard appears on forwarded port 8765.
3. Create `.env` from `.env.example`, set a unique `WINDOWS_PASSWORD`, and save it.
4. Run `chmod +x scripts/*.sh && ./scripts/start.sh` in the Codespaces terminal. The script selects the Codespaces software-emulation override and binds the desktop viewer to the forwarded interface.
5. Open forwarded port 8006 from the Ports panel, or use **Open Windows desktop** in the dashboard.

The Codespaces devcontainer uses the Docker-from-Docker feature. Its VM fallback sets `KVM=N`; this asks the upstream QEMU-based image to run without hardware acceleration. It is not equivalent to KVM and may be too slow for practical use. If the Codespaces host does not permit nested Docker, provide `/dev/net/tun`, or allocate sufficient memory, the guest will not start. The project cannot override those host restrictions.
