# PC-Free Control Center

A local-first dashboard for managing the PC-Free Docker Compose Windows VM.

## Features

- Live Docker container status and host KVM availability.
- Start, stop, and restart controls that preserve VM data.
- Editable Windows, resource, and browser-viewer settings.
- Recent Docker Compose logs.
- Direct link to the Windows browser viewer and your GitHub Codespaces workspace.

## Run locally

From the repository root:

```bash
python3 control-center/server.py
```

Open http://localhost:8765. No third-party Python packages are required.

On Windows, run `Start-Control-Center.ps1` from the repository root.

## Codespaces

The root `.devcontainer/devcontainer.json` forwards port 8765 privately and starts this dashboard. Codespaces is supported for editing and previewing the Control Center. It is not a guaranteed runtime for the Windows VM: the VM needs Docker plus host KVM at `/dev/kvm`.

## Security

- The server binds to 127.0.0.1 by default.
- Do not expose the dashboard on a public or untrusted network.
- The saved Windows password is never sent back to the browser.
- Settings are validated before writing the ignored `.env` file.
- The dashboard offers no delete/reset action; your VM disk is not removed by Stop or Restart.

If you change `WEB_BIND_ADDRESS` to `0.0.0.0`, protect the Windows viewer with an authenticated private network layer. Keep your `.env` file private.
