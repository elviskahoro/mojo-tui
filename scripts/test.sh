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
