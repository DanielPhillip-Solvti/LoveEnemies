#!/usr/bin/env bash
# Headless single-level autoplayer trace (see scripts/trace_level/main.lua).
# Usage: ./scripts/trace_level.sh <level_id> [--max s] [--every frames] [--seed n] [--quiet]
#        ./scripts/trace_level.sh --list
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

exec "$LOVE" "$ROOT/scripts/trace_level" "$@"
