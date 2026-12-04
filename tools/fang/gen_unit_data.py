"""Embed the fang unit goldens into tests/fang_unit_data.mojo.

Sources: tests/goldens/fang/unit/{color_schemes,is_usage_error}.json
(fang@e4b230d). Run: python3 -I tools/fang/gen_unit_data.py
"""

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
UNIT = ROOT / "tests" / "goldens" / "fang" / "unit"
ESCAPES = {"\\": "\\\\", '"': '\\"', "\n": "\\n", "\t": "\\t", "\r": "\\r"}


def lit(text: str) -> str:
    """Render text as a Mojo string literal."""
    return '"' + "".join(ESCAPES.get(ch, ch) for ch in text) + '"'


def func(name: str, values: list[str]) -> list[str]:
    """One generated function returning a flat list of strings."""
    lines = [f"def {name}() -> List[String]:", "    var o = List[String]()"]
    lines.extend(f"    o.append({lit(v)})" for v in values)
    lines.extend(["    return o^", ""])
    return lines


def main() -> None:
    """Write the data module."""
    schemes = json.loads((UNIT / "color_schemes.json").read_text(encoding="utf-8"))
    usage = json.loads((UNIT / "is_usage_error.json").read_text(encoding="utf-8"))
    flat: list[str] = []
    for sc in schemes:
        flat += [sc["name"], "dark" if sc["is_dark"] else "light"]
        flat += [f"{s['slot']}={s['color'] or ''}" for s in sc["slots"]]
        flat.append("--")
    rows = []
    for row in usage:
        rows += [row["message"], "1" if row["is_usage_error"] else "0"]
    lines = [
        '"""GENERATED FILE - do not edit by hand.',
        "",
        "Fang unit goldens. Regenerate with `python3 -I tools/fang/gen_unit_data.py`.",
        '"""',
        "",
        "from std.collections import List",
        "",
        "",
    ]
    lines += func("color_scheme_rows", flat)
    lines += func("usage_error_rows", rows)
    (ROOT / "tests" / "fang_unit_data.mojo").write_text("\n".join(lines))


if __name__ == "__main__":
    main()
