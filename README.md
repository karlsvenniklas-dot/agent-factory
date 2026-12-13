# AI Music Video Studio

A tool for building music videos: create a project, upload a song, and the app
converts it to WAV, runs spectral beat analysis (bass / mid / high onsets),
extracts time-stamped lyrics with whisper.cpp, and analyses mood & style via
OpenRouter (`google/gemini-3.5-flash`). You then cut, trim and arrange media on a
horizontal NLE timeline with a synced vertical lyric column and a live preview.

> Step 1 scope: projects, song upload + analysis, media library, timeline with
> cut/trim, synced lyrics, live preview. Effects come next.

## Architecture
- **backend/** — FastAPI (port 8100). SQLite + filesystem under `backend/data/`.
  Shells out to `ffmpeg`/`ffprobe` and `whisper-cli`; spectral analysis on
  numpy/scipy; mood via OpenRouter.
- **frontend/** — React + Vite + TypeScript + Tailwind + Zustand (port 5200).

See `docs/CONTRACT.md` for the full interface contract.

## Prerequisites
- `ffmpeg` / `ffprobe` on PATH
- Python 3.11+ and Node 18+
- Optional: an [OpenRouter](https://openrouter.ai) API key for mood analysis,
  AI chat, image/video generation and filter vibe-coding
- Optional: whisper.cpp for lyrics (see below)

## Setup
```bash
./setup.sh          # backend venv + deps, backend/.env, frontend deps
```
Then put your `OPENROUTER_API_KEY` in `backend/.env`.

### Lyrics (optional)
```bash
scripts/install_whisper.sh          # builds whisper.cpp + large-v3-turbo model (~1.6 GB)
scripts/install_whisper.sh base     # smaller/faster model (~150 MB)
```
This installs into `backend/tools/whisper.cpp`, which the backend finds
automatically; an existing `whisper-cli` on PATH also works, or set
`WHISPER_CLI` / `WHISPER_MODEL` in `backend/.env`.

### What works without the optional parts
| Missing | Effect |
|---------|--------|
| OpenRouter key | Mood falls back to audio features; chat and filter chat say a key is needed |
| whisper.cpp | Songs analyse fine, the lyric column stays empty |

`GET /api/health` reports `whisper_model_ready`.

## Run
```bash
./run.sh            # starts backend (8100) + frontend (5200)
# or separately:
cd backend && ./run.sh
cd frontend && npm run dev
```
Open http://localhost:5200
