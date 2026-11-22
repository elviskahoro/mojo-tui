#!/usr/bin/env python3
"""Run the W5.9 pflag process goldens against build/pflagproc.

Task W5.9 (issue #60, 10-pflag §4.10/§4.12): the exit/panic error modes
(FLG-134, FLG-135, and FLG-132's usage-before-message ordering) end the
process inside FlagSet.parse, so scripts/test.sh drives them as real
subprocesses and compares exit code, stdout and stderr byte for byte
against tests/goldens/pflag/process/*.json.

Deferred rows (docs/decisions/w5-9-pflag-parser.md): exit_custom_usage_*
need a storable usage callback (W5.8 adaptation #1, W5.10) and global_*
need the process-global CommandLine set (W5.11).

Usage: python3 scripts/run_w59_process_goldens.py <pflagproc-binary>
"""

from __future__ import annotations

import json
import os
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PROCESS = ROOT / "tests" / "goldens" / "pflag" / "process"

# Golden rows whose mode cmd/pflagproc implements today. The rest of
# process/*.json is deferred (see module docstring).
RUN_CASES = [
    "exit_h.json",
    "exit_help.json",
    "exit_name.json",
    "exit_n_x.json",
    "exit_nope.json",
    "exit_v_a__b.json",
    "global_help.json",
    "global_name_x_rest.json",
    "global_nope.json",
    "panic_help.json",
    "panic_nope.json",
]


def main() -> int:
    if len(sys.argv) != 2:
        print(f"usage: {sys.argv[0]} <pflagproc-binary>", file=sys.stderr)
        return 2
    proc = Path(sys.argv[1])
    if not proc.is_file():
        print(f"pflagproc binary not found: {proc}", file=sys.stderr)
        return 2

    failures: list[str] = []
    for name in RUN_CASES:
        path = PROCESS / name
        case = json.loads(path.read_text(encoding="utf-8"))
        env = {**os.environ, "PFLAGPROC_MODE": case["mode"]}
        # Exec as `prog`: the global set is named argv[0] (FLG-260) and the
        # goldens pin "Usage of prog:"; exit/panic modes hardcode "prog".
        argv = ["prog", *case["argv"]]
        got = subprocess.run(argv, executable=str(proc), capture_output=True, text=True, env=env)
        for what, got_value, want in (
            ("exit_code", got.returncode, case["exit_code"]),
            ("stdout", got.stdout, case["stdout"]),
            ("stderr", got.stderr, case["stderr"]),
        ):
            if got_value != want:
                failures.append(
                    f"{name}: {what} mismatch: got {got_value!r}, want {want!r}"
                )

    for line in failures:
        print(line, file=sys.stderr)
    if failures:
        print(
            f"pflag process goldens: {len(failures)} mismatch(es)", file=sys.stderr
        )
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
