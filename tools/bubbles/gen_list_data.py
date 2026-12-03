"""Embed the list goldens into tests/bubbles_list_data.mojo.

Plain (ANSI-stripped) view goldens plus the step tables. Source:
tests/goldens/bubbles/list (charmbracelet/bubbles@1deada9, D16).
Run: python3 -I tools/bubbles/gen_list_data.py
"""

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
LIST = ROOT / "tests" / "goldens" / "bubbles" / "list"
ESCAPES = {"\\": "\\\\", '"': '\\"', "\n": "\\n", "\t": "\\t", "\r": "\\r"}
SPACE = 0x20
DEL = 0x7F
STEP_TABLES = ["navigation_finite", "navigation_infinite", "filter_flow"]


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
    """Write tests/bubbles_list_data.mojo."""
    lines = [
        '"""GENERATED FILE - do not edit by hand.',
        "",
        "Textinput goldens (tests/goldens/bubbles/list, bubbles@1deada9, D16).",
        'Regenerate with `python3 -I tools/bubbles/gen_list_data.py`."""',
        "",
        "from std.collections import List",
        "",
        "",
    ]
    plain: list[str] = []
    for path in sorted(LIST.glob("*.plain.golden")):
        plain += [
            path.name[: -len(".plain.golden")],
            path.read_text(encoding="utf-8"),
        ]
    lines.extend(func("plain_views", plain))
    for name in STEP_TABLES:
        values: list[str] = []
        for step in json.loads((LIST / f"{name}.json").read_text("utf-8")):
            values += [
                step["step"],
                step["filter_state"],
                step["filter_value"],
                str(step["index"]),
                str(step["page"]),
                str(step["visible_items"]),
                step["view_plain"],
            ]
        lines.extend(func(f"{name}_steps", values))
    (ROOT / "tests" / "bubbles_list_data.mojo").write_text("\n".join(lines))


if __name__ == "__main__":
    main()
