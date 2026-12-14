#!/usr/bin/env python3
"""Run the W5.12 cobra process goldens against build/cobraproc.

Task W5.12 (issue #63, 09-cobra §4.3/§4.10/§4.20): the default-writers
exec golden (deprecation notice → process stderr, run output → process
stdout) needs a real process — the in-process corpus in
tests/test_w512_cobra_core.mojo always sets writer buffers. This drives
cmd/cobraproc and compares process stdout/stderr byte for byte against
tests/goldens/cobra/exec/deprecated/deprecated_cmd_default_writers.json.

A second mode runs the same fixture WITHOUT SetArgs, so `execute` reads
the process argument list (COB-416) — same expected bytes.

Usage: python3 scripts/run_w512_process_goldens.py <cobraproc-binary>
"""

from __future__ import annotations

import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GOLDEN = ROOT / "tests" / "goldens" / "cobra"

RUN_CASES = [
    # (label, argv after the binary, golden path)
    (
        "default-writers",
        ["default-writers"],
        "exec/deprecated/deprecated_cmd_default_writers.json",
    ),
    (
        "argv-fallback-cob416",
        ["olds"],
        "exec/deprecated/deprecated_cmd_default_writers.json",
    ),
]


def main() -> int:
    if len(sys.argv) != 2:
        print(f"usage: {sys.argv[0]} <cobraproc-binary>", file=sys.stderr)
        return 2
    proc = Path(sys.argv[1])
    if not proc.is_file():
        print(f"cobraproc binary not found: {proc}", file=sys.stderr)
        return 2

    failures: list[str] = []
    for label, argv, golden_rel in RUN_CASES:
        case = json.loads((GOLDEN / golden_rel).read_text(encoding="utf-8"))
        got = subprocess.run(
            [str(proc), *argv],
            check=False,
            capture_output=True,
            text=True,
        )
        for what, got_value, want in (
            ("exit_code", got.returncode, 0),
            ("stdout", got.stdout, case["process_stdout"]),
            ("stderr", got.stderr, case["process_stderr"]),
        ):
            if got_value != want:
                failures.append(
                    f"{golden_rel} [{label}]: {what} mismatch: "
                    f"got {got_value!r}, want {want!r}",
                )

    for line in failures:
        print(line, file=sys.stderr)
    if failures:
        print(
            f"cobra process goldens: {len(failures)} mismatch(es)",
            file=sys.stderr,
        )
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
