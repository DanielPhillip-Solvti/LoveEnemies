#!/usr/bin/env bash
# Builds a browser build of the game with love.js (LÖVE 11.5 -> WebAssembly).
# The result is a static site in dist/web (override with --output).
# The threaded build is used because the love.js compat build crashes at
# startup in current Chromium; the host must send COOP/COEP headers.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOVEJS_PKG="@jeduden-love2d/love.js@11.5.1"

OUT="${OUT_DIR:-$ROOT/dist/web}"
TITLE="Enemies"
MEMORY=67108864
COMPAT=0
SERVE=0

usage() {
  cat <<EOF
Usage: scripts/build_web.sh [options]

Options:
  -o, --output <dir>    output directory (default: dist/web or \$OUT_DIR)
  -t, --title <title>   page title (default: Enemies)
  -m, --memory <bytes>  initial WASM memory (default: 67108864)
      --compat          use the single-threaded compat build (needs no COOP/COEP
                        headers, but currently crashes at startup in Chromium)
      --serve           after building, serve the output on http://localhost:8000
  -h, --help            show this help
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -o|--output)
      [[ $# -ge 2 ]] || { echo "Missing value for $1" >&2; exit 2; }
      OUT="$2"; shift 2 ;;
    -t|--title)
      [[ $# -ge 2 ]] || { echo "Missing value for $1" >&2; exit 2; }
      TITLE="$2"; shift 2 ;;
    -m|--memory)
      [[ $# -ge 2 ]] || { echo "Missing value for $1" >&2; exit 2; }
      MEMORY="$2"; shift 2 ;;
    --compat)
      COMPAT=1; shift ;;
    --serve)
      SERVE=1; shift ;;
    -h|--help)
      usage; exit 0 ;;
    *)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 2 ;;
  esac
done

for tool in node npm npx zip; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    echo "Missing required tool: $tool (need Node.js/npm and zip)." >&2
    exit 1
  fi
done

if [[ "$OUT" != /* ]]; then
  OUT="$PWD/$OUT"
fi

STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT

LOVE_FILE="$STAGE/enemies.love"
( cd "$ROOT" && zip -9 -qr "$LOVE_FILE" main.lua conf.lua src data -x '*.DS_Store' )

ARGS=(-t "$TITLE" -m "$MEMORY")
if [[ $COMPAT -eq 1 ]]; then
  ARGS+=(-c)
fi
BUILD="$STAGE/web"

echo "Packaged ${LOVE_FILE#$STAGE/} ($(du -h "$LOVE_FILE" | cut -f1 | tr -d ' '))" >&2
echo "Building web bundle with $LOVEJS_PKG ..." >&2

npx --yes "$LOVEJS_PKG" "${ARGS[@]}" "$LOVE_FILE" "$BUILD"

# Replace love.js's resizing shell (which resizes the LÖVE window to the CSS
# box) with one that keeps the fixed 1280x720 canvas and scales only its CSS box.
# sw.js adds COOP/COEP headers on hosts (like GitHub Pages) that cannot set them.
cp "$ROOT/scripts/web/sw.js" "$BUILD/sw.js"
node -e '
const fs = require("fs");
const [tpl, out, title, memory] = process.argv.slice(1);
let html = fs.readFileSync(tpl, "utf8");
html = html.replace(/\{\{title\}\}/g, () => title).replace(/\{\{memory\}\}/g, () => memory);
fs.writeFileSync(out, html);
' "$ROOT/scripts/web/index.html" "$BUILD/index.html" "$TITLE" "$MEMORY"

rm -rf "$OUT"
mkdir -p "$(dirname "$OUT")"
cp -R "$BUILD" "$OUT"

if [[ $SERVE -eq 1 ]]; then
  echo "Web build written to $OUT; serving on http://localhost:${PORT:-8000} (Ctrl+C to stop)"
  exec node "$ROOT/scripts/web/serve.cjs" "$OUT" "${PORT:-8000}"
fi

echo "Web build written to $OUT ($(du -sh "$OUT" | cut -f1 | tr -d ' '))"
if [[ $COMPAT -eq 1 ]]; then
  echo "Compat build: serve the folder with any static file server."
else
  echo "Serve it with these HTTP response headers, or the game will fail to start:"
  echo "  Cross-Origin-Opener-Policy: same-origin"
  echo "  Cross-Origin-Embedder-Policy: require-corp"
  echo "For a local preview: scripts/build_web.sh --serve"
fi
