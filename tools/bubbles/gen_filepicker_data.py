"""Embed the filepicker goldens into tests/bubbles_filepicker_data.mojo.

Plain (ANSI-stripped) view goldens plus the step tables. Source:
tests/goldens/bubbles/filepicker (charmbracelet/bubbles@1deada9, D16).
Run: python3 -I tools/bubbles/gen_filepicker_data.py
"""

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
FILEPICKER = ROOT / "tests" / "goldens" / "bubbles" / "filepicker"
ESCAPES = {"\\": "\\\\", '"': '\\"', "\n": "\\n", "\t": "\\t", "\r": "\\r"}
SPACE = 0x20
DEL = 0x7F
STEP_TABLES = ["navigation", "no_window_size"]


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


def func(name: str, values: list[str]) -> list[str]:
    """One generated function returning a flat list of strings."""
    lines = [f"def {name}() -> List[String]:", "    var o = List[String]()"]
    lines.extend(f"    o.append({lit(v)})" for v in values)
    lines.extend(["    return o^", ""])
    return lines


def main() -> None:
    """Write tests/bubbles_filepicker_data.mojo."""
    lines = [
        '"""GENERATED FILE - do not edit by hand.',
        "",
        "Textinput goldens (tests/goldens/bubbles/filepicker, bubbles@1deada9, D16).",
        'Regenerate with `python3 -I tools/bubbles/gen_filepicker_data.py`."""',
        "",
        "from std.collections import List",
        "",
        "",
    ]
    plain: list[str] = []
    for path in sorted(FILEPICKER.glob("*.plain.golden")):
        plain += [
            path.name[: -len(".plain.golden")],
            path.read_text(encoding="utf-8"),
        ]
    lines.extend(func("plain_views", plain))
    for name in STEP_TABLES:
        values: list[str] = []
        for step in json.loads((FILEPICKER / f"{name}.json").read_text("utf-8")):
            values += [
                step["step"],
                step["current_directory"],
                step["highlighted_path"],
                step["path"],
                "1" if step["did_select_file"] else "0",
                step["did_select_path"],
                "1" if step["did_select_disabled_file"] else "0",
                str(step["height"]),
                step["view_plain"],
            ]
        lines.extend(func(f"{name}_steps", values))
    (ROOT / "tests" / "bubbles_filepicker_data.mojo").write_text("\n".join(lines))


if __name__ == "__main__":
    main()
