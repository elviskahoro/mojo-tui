#!/usr/bin/env bash
# Run the pty-dependent test files under a real terminal. Uses the Python
# pty driver (scripts/test-pty.py): plain script(1) inherits a 0x0 window
# size when the parent has no controlling terminal, which the tests would
# wrongly pin. Run via `pixi run test-pty` or this script directly.
set -euo pipefail

cd "$(dirname "$0")/.."
exec python3 scripts/test-pty.py "$@"
