#!/usr/bin/env bash
# Build the tui_ext Python extension (#84) into python/out/.
# Run from packages/mojo-tui:  bash python/build.sh
# Needs Mojo on PATH (or pixi run mojo ... via MOJO_CMD override).
set -euo pipefail
cd "$(dirname "$0")/.."

MOJO_CMD="${MOJO_CMD:-}"
if [ -z "${MOJO_CMD}" ]; then
  if command -v pixi >/dev/null 2>&1; then
    MOJO_CMD="pixi run mojo"
  else
    MOJO_CMD="mojo"
  fi
fi
mkdir -p build python/out
ln -sfn ../src build/tui
# Intentional word-splitting: MOJO_CMD may be "pixi run mojo".
# shellcheck disable=SC2086
${MOJO_CMD} build -O3 --emit shared-lib -I build \
  python/ext/tui_ext.mojo -o python/out/tui_ext.so
echo "built python/out/tui_ext.so"
