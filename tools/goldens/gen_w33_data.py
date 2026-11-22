#!/usr/bin/env python3
"""Generate the W3.3 golden and its Mojo data module (task W3.3, RT-161).

Runs tools/goldens/w33_dump.mojo (the shared demo scenario from
tests/w33_demo_app.mojo) via pixi, extracts the captured output bytes
between the BEGIN/END sentinels, writes them to
tests/goldens/tea/harness/counter_frames.golden, and emits
tests/w33_golden_data.mojo - the data module tests/test_w33_headless_harness.mojo
asserts against, byte for byte.

Run from the repo root: python3 tools/goldens/gen_w33_data.py
"""

import subprocess
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
GOLDEN = REPO / "tests" / "goldens" / "tea" / "harness" / "counter_frames.golden"
DATA_MODULE = REPO / "tests" / "w33_golden_data.mojo"
DUMP = REPO / "tools" / "goldens" / "w33_dump.mojo"

BEGIN = "===W33-BEGIN==="
END = "===W33-END==="

HEADER = '"""GENERATED FILE - do not edit by hand.\n\nGoldens for the W3.3 headless-harness tests (task W3.3, spec 02\nsection 4.15), generated from tests/goldens/tea/harness/\ncounter_frames.golden (tui\'s own harness reference output, not\nupstream). Regenerate both with `python3 tools/goldens/gen_w33_data.py`\n(see its docstring for provenance).\n"""\n\n'


def mojo_escape(text: str) -> str:
    out = []
    for ch in text:
        if ch == "\\":
            out.append("\\\\")
        elif ch == '"':
            out.append('\\"')
        elif ch == "\n":
            out.append("\\n")
        elif ch == "\t":
            out.append("\\t")
        elif ch == "\r":
            out.append("\\r")
        elif 0x20 <= ord(ch) < 0x7F:
            out.append(ch)
        else:
            raise SystemExit(f"non-ASCII byte in golden: {ch!r} - regenerate by hand")
    return '"' + "".join(out) + '"'


def main() -> int:
    proc = subprocess.run(
        ["pixi", "run", "mojo", "run", "-I", "build", "-I", ".", str(DUMP)],
        cwd=REPO,
        capture_output=True,
        text=True,
        check=False,
    )
    if proc.returncode != 0:
        sys.stderr.write(proc.stdout + proc.stderr)
        raise SystemExit("w33_dump.mojo failed")
    lines = proc.stdout.splitlines()
    try:
        begin = lines.index(BEGIN)
        end = lines.index(END)
    except ValueError:
        raise SystemExit("sentinels not found in w33_dump.mojo output")
    # print(buffer) appends its own newline, which splitlines surfaces as
    # one trailing empty element before the END sentinel; the joined lines
    # before it (plus the frames' own trailing newline) reconstruct the
    # captured bytes exactly - write_frame guarantees the buffer ends in
    # exactly one newline.
    parts = lines[begin + 1 : end]
    if not parts or parts[-1] != "":
        raise SystemExit(
            "dump output shape unexpected: no print-newline element before END"
        )
    captured = "\n".join(parts[:-1]) + "\n"

    GOLDEN.parent.mkdir(parents=True, exist_ok=True)
    GOLDEN.write_bytes(captured.encode("ascii"))
    print(f"wrote {GOLDEN.relative_to(REPO)} ({len(captured.encode('ascii'))} bytes)")

    DATA_MODULE.write_text(
        HEADER + f"comptime W33_COUNTER_FRAMES = {mojo_escape(captured)}\n",
        encoding="ascii",
    )
    print(f"wrote {DATA_MODULE.relative_to(REPO)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
