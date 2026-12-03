"""Embed the table goldens into tests/bubbles_table_data.mojo.

Sources: tests/goldens/bubbles/table/*.golden
(charmbracelet/bubbles@1deada9, decision D16).
Run: python3 -I tools/bubbles/gen_table_data.py
"""

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
TABLE = ROOT / "tests" / "goldens" / "bubbles" / "table"
ESCAPES = {"\\": "\\\\", '"': '\\"', "\n": "\\n", "\t": "\\t", "\r": "\\r"}
SPACE = 0x20
DEL = 0x7F


def lit(text: str) -> str:
    """Render text as a Mojo string literal."""
    out = []
    for ch in text:
        code = ord(ch)
        if ch in ESCAPES:
            out.append(ESCAPES[ch])
        elif code < SPACE or code == DEL:
            out.append(f"\\x{code:02x}")
        else:
            out.append(ch)
    return '"' + "".join(out) + '"'


def main() -> None:
    """Write tests/bubbles_table_data.mojo."""
    lines = [
        '"""GENERATED FILE - do not edit by hand.',
        "",
        "Progress goldens (tests/goldens/bubbles/table, bubbles@1deada9, D16).",
        'Regenerate with `python3 -I tools/bubbles/gen_table_data.py`."""',
        "",
        "from std.collections import List",
        "",
        "",
        "def table_goldens() -> List[String]:",
        "    var o = List[String]()",
    ]
    for path in sorted(TABLE.glob("*.golden")):
        key = path.name[: -len(".golden")]
        lines.append(f"    o.append({lit(key)})")
        lines.append(f"    o.append({lit(path.read_text(encoding='utf-8'))})")
    lines.extend(["    return o^", ""])
    nav = json.loads((TABLE / "navigation.json").read_text(encoding="utf-8"))
    lines.extend(
        ["def navigation_rows() -> List[String]:", "    var o = List[String]()"],
    )
    for row in nav:
        lines.append(f"    o.append({lit(row['key'])})")
        lines.append(f"    o.append({lit(str(row['cursor']))})")
        lines.append(f"    o.append({lit(row['view_plain'])})")
    lines.extend(["    return o^", ""])
    empty = json.loads((TABLE / "empty_rows.json").read_text(encoding="utf-8"))
    zero = json.loads((TABLE / "zero_viewport_width.json").read_text(encoding="utf-8"))
    simple = [str(empty["cursor"]), empty["view"], zero["view"], str(zero["height"])]
    lines.extend(["def simple_rows() -> List[String]:", "    var o = List[String]()"])
    lines.extend(f"    o.append({lit(v)})" for v in simple)
    lines.extend(["    return o^", ""])
    (ROOT / "tests" / "bubbles_table_data.mojo").write_text("\n".join(lines))


if __name__ == "__main__":
    main()
