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

# pflag process golden checks (task W5.9): FLG-134 (ExitOnError) and FLG-135
# (PanicOnError) exit inside FlagSet.parse, so they run as a subprocess through
# cmd/pflagproc against tests/goldens/pflag/process/*.json — exit code, stdout
# and stderr compared byte for byte. exit_custom_usage_* need a storable usage
# callback (W5.8 adaptation #1, returns with W5.10) and global_* need the
# process-global set (W5.11): both deferred, see
# docs/decisions/w5-9-pflag-parser.md.
echo "==> mojo build -I build cmd/pflagproc/main.mojo -o build/pflagproc"
mojo build -I build cmd/pflagproc/main.mojo -o build/pflagproc
python3 scripts/run_w59_process_goldens.py build/pflagproc
echo "pflag process golden checks: 8 file(s) compared"

# W3.5 panic/cleanup (RT-082, D7): the atexit tty-restore hook cannot be
# observed from inside a Mojo test process (a test cannot inspect termios
# after its own exit), so cmd/teaexit runs as a real subprocess under a
# fresh pty and scripts/run_w35_pty_checks.py asserts the hook restored
# the terminal (mirrors the W5.9 subprocess-golden pattern above).
echo "==> mojo build -I build cmd/teaexit/main.mojo -o build/teaexit"
mojo build -I build cmd/teaexit/main.mojo -o build/teaexit
python3 scripts/run_w35_pty_checks.py build/teaexit
