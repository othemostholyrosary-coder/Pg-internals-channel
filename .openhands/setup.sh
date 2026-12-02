#!/usr/bin/env bash
set -euo pipefail

echo "=== [1/6] Updating apt & core utilities ==="
sudo apt-get update -qq
sudo apt-get install -y -qq curl wget ca-certificates gnupg lsb-release ffmpeg jq zip unzip git python3 python3-pip python3-venv chromium

echo "=== [2/6] Installing PostgreSQL 19 ==="
if ! command -v psql >/dev/null 2>&1 || ! psql --version | grep -q "19\."; then
  sudo install -d /usr/share/postgresql-common/pgdg
  sudo curl -fsSL https://postgresql.org -o /usr/share/postgresql-common/pgdg/apt.postgresql.org.asc
  echo "deb [signed-by=/usr/share/postgresql-common/pgdg/apt.postgresql.org.asc] https://postgresql.org $(lsb_release -cs)-pgdg main" | sudo tee /etc/apt/sources.list.d/pgdg.list >/dev/null
  sudo apt-get update -qq
  sudo apt-get install -y -qq postgresql-19 postgresql-client-19
fi

# Configure local trust auth so psql never hangs on password prompts
PG_HBA=$(find /etc/postgresql -name pg_hba.conf | head -n 1)
if [ -n "$PG_HBA" ]; then
  sudo sed -i 's/peer/trust/g; s/scram-sha-256/trust/g; s/md5/trust/g' "$PG_HBA"
fi
sudo service postgresql start || sudo service postgresql restart
pg_isready -U postgres

echo "=== [3/6] Installing Node.js 22 LTS (for Remotion) ==="
if ! command -v node >/dev/null 2>&1; then
  curl -fsSL https://nodesource.com | sudo -E bash -
  sudo apt-get install -y -qq nodejs
fi

echo "=== [4/6] Installing VHS & ttyd (Terminal Video Recorder) ==="
if ! command -v vhs >/dev/null 2>&1; then
  sudo mkdir -p /etc/apt/keyrings
  curl -fsSL https://charm.sh | sudo gpg --dearmor -o /etc/apt/keyrings/charm.gpg
  echo "deb [signed-by=/etc/apt/keyrings/charm.gpg] https://charm.sh * *" | sudo tee /etc/apt/sources.list.d/charm.list >/dev/null
  sudo apt-get update -qq
  sudo apt-get install -y -qq vhs ttyd
fi

echo "=== [5/6] Installing Piper TTS & en_US-ryan-high Voice Model ==="
pip install --quiet --break-system-packages piper-tts pathvalidate google-api-python-client google-auth-oauthlib requests beautifulsoup4

sudo mkdir -p /opt/piper
if [ ! -f /opt/piper/en_US-ryan-high.onnx ]; then
  sudo curl -fsSL "https://huggingface.co" -o /opt/piper/en_US-ryan-high.onnx
  sudo curl -fsSL "https://huggingface.co.json" -o /opt/piper/en_US-ryan-high.onnx.json
fi

echo "=== [6/6] Verifying All Toolchain Binaries ==="
psql --version
ffmpeg -version | head -n 1
vhs --version
node --version
piper --help >/dev/null && echo "Piper TTS OK: /opt/piper/en_US-ryan-high.onnx"
echo "=== Setup Complete ==="
