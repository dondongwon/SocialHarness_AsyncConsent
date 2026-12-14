#!/bin/bash
# Rebuild this demo from the tablet app source (SRIRACHA/tablet/frontend) in its built-in demo mode:
# VITE_DEMO=1 answers every backend call with canned replies (src/demoApi.js), skips tablet pairing,
# and nothing is recorded or sent anywhere. BASE puts it under this repo's GitHub Pages path.
#   scripts/build_demo.sh [path/to/SRIRACHA/tablet/frontend]
# Needs Node 20+, or Docker (then it builds in a node:20 container).
set -euo pipefail
SRC=$(cd "${1:-$HOME/SRIRACHA/tablet/frontend}" && pwd)
OUT=$(cd "$(dirname "$0")/.." && pwd)
BASE=/SocialHarness_AsyncConsent/
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

BUILD="npx vite build --outDir $WORK/dist --emptyOutDir"
if command -v node >/dev/null && [ "$(node -p 'process.versions.node.split(".")[0]')" -ge 20 ]; then
    (cd "$SRC" && VITE_DEMO=1 BASE=$BASE $BUILD >/dev/null)
else
    docker run --rm --user "$(id -u):$(id -g)" -e HOME=/tmp -e VITE_DEMO=1 -e BASE=$BASE \
        -v "$SRC:/app" -v "$WORK:$WORK" -w /app node:20.18.1-alpine sh -c "$BUILD >/dev/null"
fi

rm -rf "$OUT/assets"
cp -R "$WORK/dist/assets" "$OUT/assets"
cp "$WORK/dist/index.html" "$OUT/index.html"
[ -f "$WORK/dist/jibo.jpeg" ] && cp "$WORK/dist/jibo.jpeg" "$OUT/jibo.jpeg"
echo "demo built into $OUT from $SRC ($(git -C "$SRC" rev-parse --short HEAD 2>/dev/null || echo 'no git'))"
