"""Embed the textinput goldens into tests/bubbles_textinput_data.mojo.

Plain (ANSI-stripped) view goldens plus the step tables. Source:
tests/goldens/bubbles/textinput (charmbracelet/bubbles@1deada9, D16).
Run: python3 -I tools/bubbles/gen_textinput_data.py
"""

import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
TEXTINPUT = ROOT / "tests" / "goldens" / "bubbles" / "textinput"
ESCAPES = {"\\": "\\\\", '"': '\\"', "\n": "\\n", "\t": "\\t", "\r": "\\r"}
SPACE = 0x20
DEL = 0x7F
STEP_TABLES = [
    "overflow_window",
    "char_limit",
    "typing_and_paste",
    "edit_delete_char",
    "edit_word_motion",
    "edit_delete_word_backward",
    "edit_delete_word_forward",
    "edit_delete_before_after",
    "edit_delete_before_mid",
    "edit_line_start_end",
    "edit_tab_without_suggestion",
    "edit_password_word_ops",
    "edit_password_delete_word_forward",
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
    """Write tests/bubbles_textinput_data.mojo."""
    lines = [
        '"""GENERATED FILE - do not edit by hand.',
        "",
        "Textinput goldens (tests/goldens/bubbles/textinput, bubbles@1deada9, D16).",
        'Regenerate with `python3 -I tools/bubbles/gen_textinput_data.py`."""',
        "",
        "from std.collections import List",
        "",
        "",
    ]
    plain: list[str] = []
    for path in sorted(TEXTINPUT.glob("*.plain.golden")):
        plain += [
            path.name[: -len(".plain.golden")],
            path.read_text(encoding="utf-8"),
        ]
    lines.extend(func("plain_views", plain))
    for name in STEP_TABLES:
        values: list[str] = []
        for step in json.loads((TEXTINPUT / f"{name}.json").read_text("utf-8")):
            values += [
                step["step"],
                step["value"],
                str(step["position"]),
                step["err"],
                step["view_plain"],
            ]
        lines.extend(func(f"{name}_steps", values))
    sug: list[str] = []
    ansi = re.compile(r"\x1b\[[0-9;]*m")
    for step in json.loads((TEXTINPUT / "suggestions.json").read_text("utf-8")):
        sug += [
            step["step"],
            step["value"],
            "|".join(step["matched"]),
            str(step["index"]),
            step["current"],
            ansi.sub("", step["view"]),
        ]
    lines.extend(func("suggestions_steps", sug))
    (ROOT / "tests" / "bubbles_textinput_data.mojo").write_text("\n".join(lines))


if __name__ == "__main__":
    main()
