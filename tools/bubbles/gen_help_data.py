"""Embed the help goldens into tests/bubbles_help_data.mojo.

Sources: tests/goldens/bubbles/help/*.golden
(charmbracelet/bubbles@1deada9, decision D16).
Run: python3 -I tools/bubbles/gen_help_data.py
"""

from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
HELP = ROOT / "tests" / "goldens" / "bubbles" / "help"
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
    """Write tests/bubbles_help_data.mojo."""
    lines = [
        '"""GENERATED FILE - do not edit by hand.',
        "",
        "Progress goldens (tests/goldens/bubbles/help, bubbles@1deada9, D16).",
        'Regenerate with `python3 -I tools/bubbles/gen_help_data.py`."""',
        "",
        "from std.collections import List",
        "",
        "",
        "def help_goldens() -> List[String]:",
        "    var o = List[String]()",
    ]
    for path in sorted(HELP.glob("*.golden")):
        key = path.name[: -len(".golden")]
        lines.append(f"    o.append({lit(key)})")
        lines.append(f"    o.append({lit(path.read_text(encoding='utf-8'))})")
    lines.extend(["    return o^", ""])
    (ROOT / "tests" / "bubbles_help_data.mojo").write_text("\n".join(lines))


if __name__ == "__main__":
    main()
