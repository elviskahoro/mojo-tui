"""Embed the huh default key map golden into tests/huh_keymap_data.mojo.

Source: tests/goldens/huh/keymap/default.json (huh@ffb6a97).
Run: python3 -I tools/huh/gen_keymap_data.py
"""

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
SOURCE = ROOT / "tests" / "goldens" / "huh" / "keymap" / "default.json"


def lit(text: str) -> str:
    """Render text as a Mojo string literal."""
    return '"' + text.replace("\\", "\\\\").replace('"', '\\"') + '"'


def main() -> None:
    """Write flat rows: section, name, keys joined by `|`, help key/desc, enabled."""
    sections = json.loads(SOURCE.read_text(encoding="utf-8"))
    lines = [
        '"""GENERATED FILE - do not edit by hand.',
        "",
        "Default key map golden (tests/goldens/huh/keymap/default.json).",
        'Regenerate with `python3 -I tools/huh/gen_keymap_data.py`."""',
        "",
        "from std.collections import List",
        "",
        "",
        "def keymap_rows() -> List[String]:",
        "    var o = List[String]()",
    ]
    for section in sections:
        for b in section["bindings"]:
            row = [
                section["section"],
                b["name"],
                "|".join(b["keys"]),
                b["help_key"],
                b["help_desc"],
                "1" if b["enabled"] else "0",
            ]
            lines.extend(f"    o.append({lit(v)})" for v in row)
    lines.extend(["    return o^", ""])
    (ROOT / "tests" / "huh_keymap_data.mojo").write_text("\n".join(lines))


if __name__ == "__main__":
    main()
