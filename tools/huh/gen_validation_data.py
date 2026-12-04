"""Embed the huh validator goldens into tests/huh_validation_data.mojo.

Source: tests/goldens/huh/validation/helpers.json (huh@ffb6a97).
Run: python3 -I tools/huh/gen_validation_data.py
"""

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
SOURCE = ROOT / "tests" / "goldens" / "huh" / "validation" / "helpers.json"
ESCAPES = {"\\": "\\\\", '"': '\\"', "\n": "\\n", "\t": "\\t", "\r": "\\r"}


def lit(text: str) -> str:
    """Render text as a Mojo string literal."""
    return '"' + "".join(ESCAPES.get(ch, ch) for ch in text) + '"'


def main() -> None:
    """Write tests/huh_validation_data.mojo (flat validator/input/error triples)."""
    rows = json.loads(SOURCE.read_text(encoding="utf-8"))
    lines = [
        '"""GENERATED FILE - do not edit by hand.',
        "",
        "Validator goldens (tests/goldens/huh/validation/helpers.json).",
        'Regenerate with `python3 -I tools/huh/gen_validation_data.py`."""',
        "",
        "from std.collections import List",
        "",
        "",
        "def validation_cases() -> List[String]:",
        "    var o = List[String]()",
    ]
    for row in rows:
        error = row["error"] if row["error"] is not None else ""
        lines.extend(
            f"    o.append({lit(v)})" for v in (row["validator"], row["input"], error)
        )
    lines.extend(["    return o^", ""])
    (ROOT / "tests" / "huh_validation_data.mojo").write_text("\n".join(lines))


if __name__ == "__main__":
    main()
