#!/usr/bin/env bash
set -e

export DEBIAN_FRONTEND=noninteractive

# 1. Install FFmpeg, ttyd, and Chromium shared libraries for Remotion
sudo apt-get update -qq
sudo apt-get install -y -qq \
  curl wget gnupg lsb-release jq zip unzip ffmpeg ttyd \
  libnss3 libatk1.0-0 libatk-bridge2.0-0 libcups2 libdrm2 \
  libxkbcommon0 libxcomposite1 libxdamage1 libxfixes3 libxrandr2 \
  libgbm1 libasound2t64 libpango-1.0-0 libcairo2

# 2. Install PostgreSQL 19 from PGDG apt repo
if ! command -v psql >/dev/null 2>&1; then
  curl -fsSL https://postgresql.org | sudo gpg --dearmor -o /usr/share/keyrings/pgdg.gpg
  echo "deb [signed-by=/usr/share/keyrings/pgdg.gpg] http://postgresql.org $(lsb_release -cs)-pgdg main" | sudo tee /etc/apt/sources.list.d/pgdg.list >/dev/null
  sudo apt-get update -qq && sudo apt-get install -y -qq postgresql-19
fi

sudo service postgresql start || true
sudo su - postgres -c "psql -c \"ALTER USER postgres WITH PASSWORD 'postgres';\"" || true

# 3. Install Charmbracelet VHS
if ! command -v vhs >/dev/null 2>&1; then
  sudo mkdir -p /etc/apt/keyrings
  curl -fsSL https://charm.sh | sudo gpg --dearmor -o /etc/apt/keyrings/charm.gpg
  echo "deb [signed-by=/etc/apt/keyrings/charm.gpg] https://charm.sh * *" | sudo tee /etc/apt/sources.list.d/charm.list >/dev/null
  sudo apt-get update -qq && sudo apt-get install -y -qq vhs
fi

# 4. Install Piper TTS & Ryan High Voice Model
pip install -q piper-tts google-api-python-client google-auth-oauthlib requests
if [ ! -f "/opt/piper/en_US-ryan-high.onnx" ]; then
  sudo mkdir -p /opt/piper
  sudo wget -qO /opt/piper/en_US-ryan-high.onnx https://huggingface.co
  sudo wget -qO /opt/piper/en_US-ryan-high.onnx.json https://huggingface.co.json
fi
