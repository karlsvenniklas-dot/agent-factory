#!/usr/bin/env bash
# Optional: build whisper.cpp and download a model for lyric extraction.
# Installs into backend/tools/whisper.cpp, where the backend finds it without
# any .env changes.
#
#   scripts/install_whisper.sh                 # large-v3-turbo (~1.6 GB, best)
#   scripts/install_whisper.sh base            # ~150 MB, faster, less accurate
set -euo pipefail
cd "$(dirname "$0")/.."

MODEL="${1:-large-v3-turbo}"
DEST="backend/tools/whisper.cpp"

for tool in git cmake make; do
  command -v "$tool" >/dev/null 2>&1 || { echo "✗ $tool is required"; exit 1; }
done
command -v c++ >/dev/null 2>&1 || command -v g++ >/dev/null 2>&1 || command -v clang++ >/dev/null 2>&1 \
  || { echo "✗ a C++ compiler is required"; exit 1; }

if [ ! -d "$DEST/.git" ]; then
  echo "→ cloning whisper.cpp"
  mkdir -p "$(dirname "$DEST")"
  git clone --depth 1 https://github.com/ggml-org/whisper.cpp "$DEST"
fi

echo "→ building whisper-cli"
cmake -S "$DEST" -B "$DEST/build" -DCMAKE_BUILD_TYPE=Release >/dev/null
cmake --build "$DEST/build" --config Release -j --target whisper-cli

echo "→ downloading model: $MODEL"
( cd "$DEST" && sh ./models/download-ggml-model.sh "$MODEL" )

if [ "$MODEL" != "large-v3-turbo" ]; then
  echo
  echo "Add this line to backend/.env so the backend uses this model:"
  echo "  WHISPER_MODEL=$(pwd)/$DEST/models/ggml-$MODEL.bin"
fi
echo "✓ whisper ready. Restart the backend; /api/health should report whisper_model_ready: true"
