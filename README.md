# Home Assistant on a Windows PC (WSL2 setup)

Run [Home Assistant](https://www.home-assistant.io/) Core on a Windows 10/11 PC
you already own — no Raspberry Pi, no Docker, no dedicated hardware.

This repo is a small, free installer: two scripts that set up WSL2 (Windows
Subsystem for Linux) with Ubuntu, then install Home Assistant Core inside it
as an auto-starting service. It works on **x64 and ARM64** Windows PCs
(including Snapdragon X laptops).

Home Assistant itself is a separate open-source project (Apache 2.0) — this
repo only automates installing it on Windows. All credit for Home Assistant
goes to its community.

## What you get

- Home Assistant Core running on your PC, reachable in any browser at
  `http://<your-pc-ip>:8123` and in the free Home Assistant mobile apps
- **Mirrored networking**, so Home Assistant sits on your home LAN and can
  discover local devices (TVs, casters, printers, bridges) as well as sign
  in to cloud services (LG ThinQ, etc.)
- Auto-start: Home Assistant comes back by itself whenever the PC/WSL starts
- The PC is set to never sleep on AC power, so your smart home stays up

## Requirements

- Windows 10 (build 19041+) or Windows 11, x64 or ARM64
- An administrator account
- ~10 GB free disk space
- The PC left on (it is now your smart-home hub)

## Install

### Step 1 — Windows side (PowerShell, as Administrator)

Right-click PowerShell → *Run as administrator*, then:

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\1-install-wsl.ps1
```

This enables the WSL and Virtual Machine Platform features, downloads and
installs the current official WSL package for your CPU architecture, and
writes a `.wslconfig` with mirrored networking.

**Restart the PC when it finishes.**

### Step 2 — Ubuntu + Home Assistant

After the restart, open PowerShell (normal is fine) and run:

```powershell
wsl --install -d Ubuntu-24.04
```

Ubuntu asks you to create a Linux username and password the first time —
that password is only for Linux admin (`sudo`) inside Ubuntu.

Then, inside the Ubuntu window:

```bash
sudo bash 2-install-home-assistant.sh
```

(If you cloned this repo on Windows, the script is also visible from Ubuntu
under `/mnt/c/Users/<you>/...` — or just clone the repo inside Ubuntu.)

The script installs the build tools, Python 3.13 (via
[uv](https://docs.astral.sh/uv/)), Home Assistant Core in a virtual
environment at `/opt/homeassistant`, and a `systemd` service named
`home-assistant`. First start takes a few minutes while it downloads its
remaining components.

### Step 3 — Open Home Assistant

On the PC or any device on your home network:

```
http://<your-pc-ip>:8123
```

Create your Home Assistant account on the welcome screen — that account is
yours; the installer never sets a password for you.

## Day-to-day commands (inside Ubuntu)

```bash
sudo systemctl status home-assistant    # is it running?
sudo systemctl restart home-assistant   # restart it
journalctl -u home-assistant -f         # watch the log
```

Update Home Assistant:

```bash
sudo -u homeassistant /opt/homeassistant/bin/pip install --upgrade homeassistant
sudo systemctl restart home-assistant
```

## Notes & honest limits

- Your PC must stay on and awake for automations to run. Step 1 disables
  sleep on AC power; if you run on battery, change it back in Windows
  Settings and expect gaps.
- WSL starts when you sign in to Windows. For a fully headless hub, set
  Windows to sign in automatically or start the distro from Task Scheduler.
- Local discovery (mDNS/SSDP) works through mirrored networking. A few
  integrations that need raw sockets or USB hardware may still need a
  dedicated hub — that's a Home Assistant platform limit, not this
  installer's.
- Some vendor clouds have no Home Assistant integration at all (for
  example, Chamberlain MyQ's official integration was withdrawn). Check
  [integrations](https://www.home-assistant.io/integrations/) for your
  devices.

## License

MIT — see [LICENSE](LICENSE). Free to use, copy and modify.
