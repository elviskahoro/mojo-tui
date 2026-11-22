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

# pflag process golden checks (tasks W5.9/W5.11): FLG-134 (ExitOnError) and
# FLG-135 (PanicOnError) exit inside FlagSet.parse, and the W5.11 global_*
# rows (FLG-260) exercise the process-global CommandLine set, so they run as
# subprocesses through cmd/pflagproc against tests/goldens/pflag/process/*.json
# — exit code, stdout and stderr compared byte for byte. exit_custom_usage_*
# still need a storable usage callback (W5.8 adaptation #1, blocked on the
# toolchain): deferred, see docs/decisions/w5-9-pflag-parser.md.
echo "==> mojo build -I build cmd/pflagproc/main.mojo -o build/pflagproc"
mojo build -I build cmd/pflagproc/main.mojo -o build/pflagproc
python3 scripts/run_w59_process_goldens.py build/pflagproc
echo "pflag process golden checks: 11 file(s) compared"
