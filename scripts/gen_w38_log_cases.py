#!/usr/bin/env python3
"""Generate tests/w38_log_data.mojo from the committed bubbletea log golden.

Task W3.8 (issue #40, 02-runtime §4.14): tests/goldens/bubbletea/
unit/log_to_file.json (MANIFEST row pins RT-156, RT-157, RT-158) holds the
prefix-spacing cases and the two-open append case the generator produced
from upstream's LogToFileWith. The Mojo test runner has no golden-file
reader (tests/tone_golden_data.mojo set this precedent), so the cases are
embedded as Mojo source. The file mode column is not embedded: it needs
stat(2), whose struct layout differs between macOS and Linux, so
scripts/run_w38_log_goldens.py checks it from Python against the same
golden.

Regenerate: python3 scripts/gen_w38_log_cases.py
"""

from __future__ import annotations

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GOLDEN = ROOT / "tests" / "goldens" / "bubbletea" / "unit" / "log_to_file.json"
OUT = ROOT / "tests" / "w38_log_data.mojo"


def moj_str(s: str) -> str:
    out = ['"']
    for ch in s:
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
        elif ord(ch) < 0x20:
            out.append("\\x%02x" % ord(ch))
        else:
            out.append(ch)
    out.append('"')
    return "".join(out)


def main() -> int:
    data = json.loads(GOLDEN.read_text(encoding="utf-8"))
    rows = []
    for case in data["prefix_cases"]:
        rows.append(
            "    W38PrefixCase(\n"
            "        prefix=%s,\n"
            "        logger_prefix=%s,\n"
            "        file_content=%s,\n"
            "    ),"
            % (
                moj_str(case["prefix"]),
                moj_str(case["logger_prefix"]),
                moj_str(case["file_content"]),
            )
        )
    append_content = "\n".join(data["append_two_opens"])
    src = '''"""GENERATED FILE — do not edit by hand.

W3.8 log golden cases, embedded as Mojo source because the Mojo test
runner has no golden-file reader (tests/tone_golden_data.mojo set this
precedent). Regenerate with `python3 scripts/gen_w38_log_cases.py`.

Source: tests/goldens/bubbletea/unit/log_to_file.json (MANIFEST row pins
RT-156, RT-157, RT-158) — prefix spacing through LogToFileWith with
`log.New(_, "", 0)`, plus the two-open append case. The file_mode column
(0600) is asserted in-process by tests/test_w38_tea_logging.mojo via
std.os.stat (which hides the macOS/Linux stat(2) layout difference).
"""

from std.collections import List


@fieldwise_init
struct W38PrefixCase(Copyable, Movable):
    var prefix: String
    var logger_prefix: String
    var file_content: String


def w38_prefix_cases() -> List[W38PrefixCase]:
    """The golden's prefix_cases rows, in file order."""
    var cases = List[W38PrefixCase]()
    cases.append(W38PrefixCase(prefix=PREFIX_PLACEHOLDER))
    return cases^


def w38_append_content() -> String:
    """The golden's append_two_opens file content (two LogToFileWith
    rounds with prefix "p", messages "first" then "second")."""
    return CONTENT_PLACEHOLDER
'''
    # Build the case list body (append per row).
    body = "\n".join(
        "    cases.append(\n"
        "        W38PrefixCase(\n"
        "            prefix=%s,\n"
        "            logger_prefix=%s,\n"
        "            file_content=%s,\n"
        "        )\n"
        "    )"
        % (
            moj_str(case["prefix"]),
            moj_str(case["logger_prefix"]),
            moj_str(case["file_content"]),
        )
        for case in data["prefix_cases"]
    )
    src = src.replace(
        "    cases.append(W38PrefixCase(prefix=PREFIX_PLACEHOLDER))",
        body,
    )
    src = src.replace("CONTENT_PLACEHOLDER", moj_str(append_content))
    OUT.write_text(src, encoding="utf-8")
    print(f"wrote {OUT} ({len(data['prefix_cases'])} prefix cases)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
