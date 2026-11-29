#!/usr/bin/env bash
# Voice Studio launcher for macOS / Linux. Run:  bash start.sh
cd "$(dirname "$0")" || exit 1
have() { command -v "$1" >/dev/null 2>&1; }

if ! have node || ! node -e 'const [a,b]=process.versions.node.split(".").map(Number);process.exit(a>22||(a===22&&b>=5)?0:1)'; then
  echo "Node.js 22.5 or newer is required."
  if have brew; then echo "Installing with Homebrew..."; brew install node || exit 1
  else echo "Install it from https://nodejs.org (or your package manager) and run this again."; exit 1; fi
fi
if ! have ffmpeg || ! have ffprobe; then
  echo "ffmpeg is required."
  if have brew; then echo "Installing with Homebrew..."; brew install ffmpeg || exit 1
  elif have apt-get; then echo "Run:  sudo apt-get install -y ffmpeg   then start again."; exit 1
  else echo "Install ffmpeg from https://ffmpeg.org/download.html and run this again."; exit 1; fi
fi
[ -d node_modules/express ] || npm install --no-fund --no-audit --omit=dev || exit 1

URL="http://localhost:${PORT:-3000}"
echo "Starting Voice Studio at $URL  (Ctrl+C to stop)"
( sleep 4; if have open; then open "$URL"; elif have xdg-open; then xdg-open "$URL"; fi ) >/dev/null 2>&1 &
exec node --disable-warning=ExperimentalWarning server/server.js
