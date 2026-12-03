"""Embed the textarea goldens into tests/bubbles_textarea_data.mojo.

Step tables. Source:
tests/goldens/bubbles/textarea (charmbracelet/bubbles@1deada9, D16).
Run: python3 -I tools/bubbles/gen_textarea_data.py
"""

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
TEXTAREA = ROOT / "tests" / "goldens" / "bubbles" / "textarea"
ESCAPES = {"\\": "\\\\", '"': '\\"', "\n": "\\n", "\t": "\\t", "\r": "\\r"}
SPACE = 0x20
DEL = 0x7F
STEP_TABLES = [
    "edit_word_case",
    "edit_transpose",
    "edit_delete_merge_lines",
    "edit_delete_before_cursor",
    "edit_word_delete",
    "edit_word_motion",
    "edit_vertical_memory",
    "edit_char_wrap_across_lines",
    "insert_sanitize_limit",
    "dynamic_height",
    "max_content_height",
]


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
    """Write tests/bubbles_textarea_data.mojo."""
    lines = [
        '"""GENERATED FILE - do not edit by hand.',
        "",
        "Textinput goldens (tests/goldens/bubbles/textarea, bubbles@1deada9, D16).",
        'Regenerate with `python3 -I tools/bubbles/gen_textarea_data.py`."""',
        "",
        "from std.collections import List",
        "",
        "",
    ]
    for name in STEP_TABLES:
        values: list[str] = []
        for step in json.loads((TEXTAREA / f"{name}.json").read_text("utf-8")):
            values += [
                step["step"],
                step["value"],
                str(step["line"]),
                str(step["column"]),
                str(step["height"]),
                str(step["scroll_y_offset"]),
                step["view_plain"],
            ]
        lines.extend(func(f"{name}_steps", values))
    plain: list[str] = []
    for path in sorted(TEXTAREA.glob("placeholder_*.plain.golden")):
        plain += [path.name[: -len(".plain.golden")], path.read_text("utf-8")]
    lines.extend(func("plain_views", plain))
    sel: list[str] = []
    for step in json.loads((TEXTAREA / "selection_keys.json").read_text("utf-8")):
        sel += [
            step["step"],
            step["value"],
            str(step["line"]),
            str(step["column"]),
            step["selected_text"],
        ]
    lines.extend(func("selection_keys_steps", sel))
    (ROOT / "tests" / "bubbles_textarea_data.mojo").write_text("\n".join(lines))


if __name__ == "__main__":
    main()
