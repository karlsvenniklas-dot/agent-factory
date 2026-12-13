#!/usr/bin/env bash
# One-time setup: backend venv + deps, backend/.env, frontend deps.
# Safe to re-run. Lyrics (whisper.cpp) are optional: scripts/install_whisper.sh
set -euo pipefail
cd "$(dirname "$0")"

missing=0
for tool in python3 node npm ffmpeg ffprobe; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    echo "✗ $tool not found on PATH"
    missing=1
  fi
done
if [ "$missing" -ne 0 ]; then
  echo
  echo "Install the missing tools first, for example:"
  echo "  macOS:          brew install python node ffmpeg"
  echo "  Debian/Ubuntu:  sudo apt-get install python3 python3-venv nodejs npm ffmpeg"
  exit 1
fi

echo "→ backend: Python virtualenv + dependencies"
(
  cd backend
  [ -d venv ] || python3 -m venv venv
  ./venv/bin/pip install --quiet --upgrade pip
  ./venv/bin/pip install --quiet -r requirements.txt
  if [ ! -f .env ]; then
    cp .env.example .env
    echo "  created backend/.env (add OPENROUTER_API_KEY for the AI features)"
  fi
)

echo "→ frontend: npm dependencies"
( cd frontend && npm install --no-fund --no-audit --loglevel=error )

echo
echo "✓ Setup done. Start the app with ./run.sh and open http://localhost:5200"
