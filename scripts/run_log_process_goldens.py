"""Run the tui.log fatal process goldens against build/logproc.

LOG-013 and LOG-175: `fatal` writes the record (if not filtered) and exits with
status 1, so each scenario runs as a subprocess and its stdout and exit code
are compared with tests/goldens/log/fatal/<scenario>.json.

Usage: python3 scripts/run_log_process_goldens.py <logproc-binary>
"""

import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FATAL = ROOT / "tests" / "goldens" / "log" / "fatal"
SCENARIOS = ["fatal", "fatal_filtered", "fatalf", "fatal_global", "fatalf_global"]
USAGE_EXIT = 2


def main() -> int:
    """Return 0 when every scenario matches its golden."""
    if len(sys.argv) != USAGE_EXIT:
        sys.stderr.write(f"usage: {sys.argv[0]} <logproc-binary>\n")
        return USAGE_EXIT
    proc = Path(sys.argv[1])
    if not proc.is_file():
        sys.stderr.write(f"logproc binary not found: {proc}\n")
        return USAGE_EXIT
    failures: list[str] = []
    for name in SCENARIOS:
        case = json.loads((FATAL / f"{name}.json").read_text(encoding="utf-8"))
        got = subprocess.run(  # noqa: S603
            [str(proc), name],
            capture_output=True,
            text=True,
            check=False,
        )
        for what, have, want in (
            ("exit_code", got.returncode, case["exit_code"]),
            ("stdout", got.stdout, case["stdout"]),
        ):
            if have != want:
                failures.append(f"{name}: {what}: got {have!r}, want {want!r}")
    for failure in failures:
        sys.stderr.write(failure + "\n")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
