#!/usr/bin/env bash
# Run every Mojo test file in tests/. Each test_*.mojo file is a self-contained
# TestSuite module executed with `mojo run`; an empty tests/ directory is a
# valid (empty) suite that exits 0.
set -euo pipefail

shopt -s nullglob

# Mojo source lives in src/; expose it as the `tui` package via build/tui so imports stay
# `from tui import ...` (D14).
mkdir -p build
ln -sfn ../src build/tui

ran=0
for test_file in tests/test_*.mojo; do
    ran=$((ran + 1))
    echo "==> mojo run -I build -I . ${test_file}"
    mojo run -I build -I . "$test_file"
done

echo "tui test suite: ${ran} file(s) run"

# charmtone CLI (task W2.1): build and byte-compare css/scss/vim stdout against
# the committed goldens (decision D16; TONE-060, TONE-061). The palette guide
# (TONE-062) is deferred to elviskahoro/tui#74, blocked on tui.style.
echo "==> mojo build -I build cmd/charmtone/main.mojo -o build/charmtone"
mojo build -I build cmd/charmtone/main.mojo -o build/charmtone
for format in css scss vim; do
    echo "==> build/charmtone $format | cmp tests/goldens/tone/cli/$format.golden"
    build/charmtone "$format" | cmp - "tests/goldens/tone/cli/$format.golden"
done
echo "charmtone golden checks: 3 format(s) compared"
