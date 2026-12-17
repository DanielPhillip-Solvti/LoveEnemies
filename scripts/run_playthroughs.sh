#!/usr/bin/env bash
# Runs every built-in level through the autoplayer in a normal LÖVE window.
# Extra flags are forwarded to the game, e.g. --autoplay-speed 4.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if [[ -n "${LOVE_BIN:-}" ]]; then
  LOVE="$LOVE_BIN"
elif [[ -x "/Applications/love.app/Contents/MacOS/love" ]]; then
  LOVE="/Applications/love.app/Contents/MacOS/love"
elif command -v love >/dev/null 2>&1; then
  LOVE="love"
else
  echo "Could not find LÖVE 11.5 (set LOVE_BIN or install love)." >&2
  exit 1
fi

echo "Running automated playthroughs for all built-in levels (non-headless)..." >&2
exec "$LOVE" "$ROOT" --autoplay-all "$@"
