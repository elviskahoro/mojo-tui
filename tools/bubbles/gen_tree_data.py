"""Embed the tree goldens into tests/bubbles_tree_data.mojo.

Plain (ANSI-stripped) view goldens plus the step tables. Source:
tests/goldens/bubbles/tree (charmbracelet/bubbles@1deada9, D16).
Run: python3 -I tools/bubbles/gen_tree_data.py
"""

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
TREE = ROOT / "tests" / "goldens" / "bubbles" / "tree"
ESCAPES = {"\\": "\\\\", '"': '\\"', "\n": "\\n", "\t": "\\t", "\r": "\\r"}
SPACE = 0x20
DEL = 0x7F
RAW_VIEWS = ["charm_explicit_styles", "charm_explicit_styles_selected_parent"]
STEP_TABLES = ["navigation_scrolloff", "toggle_open_close", "multiline_nodes"]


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
    """Write tests/bubbles_tree_data.mojo."""
    lines = [
        '"""GENERATED FILE - do not edit by hand.',
        "",
        "Textinput goldens (tests/goldens/bubbles/tree, bubbles@1deada9, D16).",
        'Regenerate with `python3 -I tools/bubbles/gen_tree_data.py`."""',
        "",
        "from std.collections import List",
        "",
        "",
    ]
    plain: list[str] = []
    for path in sorted(TREE.glob("*.plain.golden")):
        plain += [
            path.name[: -len(".plain.golden")],
            path.read_text(encoding="utf-8"),
        ]
    lines.extend(func("plain_views", plain))
    raw: list[str] = []
    for name in RAW_VIEWS:
        raw += [name, (TREE / f"{name}.golden").read_text(encoding="utf-8")]
    lines.extend(func("raw_views", raw))
    for name in STEP_TABLES:
        values: list[str] = []
        for step in json.loads((TREE / f"{name}.json").read_text("utf-8")):
            values += [
                step["step"],
                str(step["y_offset"]),
                step["selected_value"],
                str(step["selected_line_offset"]),
                str(step["viewport_y_offset"]),
                str(step["root_size"]),
                step["view_plain"],
            ]
        lines.extend(func(f"{name}_steps", values))
    (ROOT / "tests" / "bubbles_tree_data.mojo").write_text("\n".join(lines))


if __name__ == "__main__":
    main()
