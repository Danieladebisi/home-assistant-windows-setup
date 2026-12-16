#!/usr/bin/env bash
# Home Assistant on Windows - Step 2: install Home Assistant Core in Ubuntu.
# Run INSIDE Ubuntu (WSL) as root:  sudo bash 2-install-home-assistant.sh
# Installs Python 3.13 via uv, Home Assistant Core in a venv at
# /opt/homeassistant, and a systemd service that starts it automatically.
set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then
  echo "Run this with sudo:  sudo bash 2-install-home-assistant.sh"
  exit 1
fi

# Enable systemd in WSL (needed for the auto-start service)
if ! grep -q "systemd=true" /etc/wsl.conf 2>/dev/null; then
  printf "[boot]\nsystemd=true\n" >> /etc/wsl.conf
  echo "systemd enabled in /etc/wsl.conf."
  echo "IMPORTANT: run 'wsl --shutdown' in PowerShell, reopen Ubuntu, and run this script again."
  exit 0
fi

export DEBIAN_FRONTEND=noninteractive
echo "Installing build prerequisites..."
apt-get update
apt-get install -y \
  python3 python3-venv python3-dev build-essential \
  libffi-dev libssl-dev libjpeg-dev zlib1g-dev libturbojpeg0 \
  ffmpeg libudev-dev libpcap-dev pkg-config \
  libavformat-dev libavcodec-dev libavdevice-dev libavutil-dev \
  libswscale-dev libswresample-dev libavfilter-dev \
  curl ca-certificates

# Dedicated service user + install layout
id homeassistant >/dev/null 2>&1 || useradd -r -s /bin/false homeassistant || true
mkdir -p /opt/homeassistant /var/lib/homeassistant
chown -R homeassistant:homeassistant /opt/homeassistant /var/lib/homeassistant

# uv provides a current Python (Home Assistant needs 3.13+)
if ! command -v uv >/dev/null 2>&1; then
  curl -LsSf https://astral.sh/uv/install.sh | sh
  export PATH="$HOME/.local/bin:$PATH"
fi

echo "Creating the Python 3.13 virtual environment..."
sudo -u homeassistant uv venv --python 3.13 /opt/homeassistant/venv

echo "Installing Home Assistant Core (this can take a while)..."
sudo -u homeassistant /opt/homeassistant/venv/bin/python -m pip install --upgrade pip
sudo -u homeassistant /opt/homeassistant/venv/bin/pip install homeassistant

# systemd service
cat > /etc/systemd/system/home-assistant.service <<'EOF'
[Unit]
Description=Home Assistant
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
User=homeassistant
ExecStart=/opt/homeassistant/venv/bin/hass -c /var/lib/homeassistant
Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable home-assistant
systemctl start home-assistant

IP="$(hostname -I | awk '{print $1}')"
echo ""
echo "Home Assistant is starting (first start takes a few minutes)."
echo "Open:  http://localhost:8123   or   http://${IP}:8123"
echo "Create your account on the welcome screen - it is yours; no password was set for you."
echo "Useful:  systemctl status home-assistant   |   journalctl -u home-assistant -f"
