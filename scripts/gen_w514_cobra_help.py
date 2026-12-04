#!/usr/bin/env python3
"""Generate tests/w514_cobra_help_data.mojo from the cobra help/usage goldens.

Rows are flat 4-tuples: kind ("usage" | "help"), fixture, command slug,
expected text. Source: tests/goldens/cobra/{usage,help}/<fixture>/<slug>.golden.
Regenerate: python3 scripts/gen_w514_cobra_help.py
"""

from __future__ import annotations

from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GOLDEN = ROOT / "tests" / "goldens" / "cobra"
ESCAPES = {"\\": "\\\\", '"': '\\"', "\n": "\\n", "\t": "\\t", "\r": "\\r"}


def lit(text: str) -> str:
    """Render text as a Mojo string literal."""
    out = []
    for ch in text:
        if ch in ESCAPES:
            out.append(ESCAPES[ch])
        elif ord(ch) < 0x20:
            out.append("\\x%02x" % ord(ch))
        else:
            out.append(ch)
    return '"' + "".join(out) + '"'


def main() -> None:
    """Write the data module."""
    lines = [
        '"""GENERATED FILE - do not edit by hand.',
        "",
        "Cobra help/usage goldens (tests/goldens/cobra/{usage,help}).",
        'Regenerate with `python3 scripts/gen_w514_cobra_help.py`."""',
        "",
        "from std.collections import List",
        "",
        "",
        "def w514_cases() -> List[String]:",
        "    var o = List[String]()",
    ]
    for kind in ("usage", "help"):
        for path in sorted((GOLDEN / kind).glob("*/*.golden")):
            row = [kind, path.parent.name, path.stem, path.read_text(encoding="utf-8")]
            lines.extend(f"    o.append({lit(v)})" for v in row)
    lines.extend(["    return o^", ""])
    (ROOT / "tests" / "w514_cobra_help_data.mojo").write_text("\n".join(lines))


if __name__ == "__main__":
    main()
