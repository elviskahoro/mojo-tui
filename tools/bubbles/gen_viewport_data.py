"""Embed the viewport state-step goldens into tests/bubbles_viewport_data.mojo.

Sources: tests/goldens/bubbles/viewport/{scroll_keys_mouse,horizontal_wide_chars,
zero_sizes,set_content_lines_crlf,set_content_single_empty}.json
(charmbracelet/bubbles@1deada9, decision D16).
Run: python3 -I tools/bubbles/gen_viewport_data.py
"""

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
VIEWPORT = ROOT / "tests" / "goldens" / "bubbles" / "viewport"
ESCAPES = {"\\": "\\\\", '"': '\\"', "\n": "\\n", "\t": "\\t", "\r": "\\r"}
SPACE = 0x20
DEL = 0x7F
STEP_FIELDS = (
    "step",
    "y_offset",
    "x_offset",
    "at_top",
    "at_bottom",
    "past_bottom",
    "scroll_percent",
    "horizontal_scroll_percent",
    "total_line_count",
    "visible_line_count",
    "view",
)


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


def load(name: str) -> object:
    """Read one golden JSON file."""
    return json.loads((VIEWPORT / f"{name}.json").read_text(encoding="utf-8"))


def func(name: str, values: list[str]) -> list[str]:
    """One generated function returning a flat list of strings."""
    lines = [f"def {name}() -> List[String]:", "    var o = List[String]()"]
    lines.extend(f"    o.append({lit(v)})" for v in values)
    lines.extend(["    return o^", ""])
    return lines


def main() -> None:
    """Write tests/bubbles_viewport_data.mojo."""
    lines = [
        '"""GENERATED FILE - do not edit by hand.',
        "",
        "Viewport goldens (tests/goldens/bubbles/viewport, bubbles@1deada9, D16).",
        'Regenerate with `python3 -I tools/bubbles/gen_viewport_data.py`."""',
        "",
        "from std.collections import List",
        "",
        "",
    ]
    for name in ("scroll_keys_mouse", "horizontal_wide_chars", "softwrap_gutter"):
        values = []
        for step in load(name):
            for field in STEP_FIELDS:
                value = step[field]
                if isinstance(value, bool):
                    value = "1" if value else "0"
                values.append(str(value))
        lines.extend(func(f"{name}_steps", values))
    zero = []
    for row in load("zero_sizes"):
        zero += [
            str(row["width"]),
            str(row["height"]),
            "1" if row["soft_wrap"] else "0",
            row["view"],
            str(row["visible"]),
        ]
    lines.extend(func("zero_sizes_rows", zero))
    crlf = load("set_content_lines_crlf")
    empty = load("set_content_single_empty")
    lines.extend(
        func(
            "set_content_rows",
            [
                crlf["content"],
                str(crlf["total"]),
                crlf["view"],
                empty["content"],
                str(empty["total"]),
                empty["view"],
            ],
        ),
    )
    style = (VIEWPORT / "style_line_func.golden").read_text(encoding="utf-8")
    lines.extend(func("style_line_func_golden", [style]))
    (ROOT / "tests" / "bubbles_viewport_data.mojo").write_text("\n".join(lines))


if __name__ == "__main__":
    main()
