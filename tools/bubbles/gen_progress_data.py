"""Embed the progress goldens into tests/bubbles_progress_data.mojo.

Sources: tests/goldens/bubbles/progress/*.golden and animate_*.json
(charmbracelet/bubbles@1deada9, decision D16).
Run: python3 -I tools/bubbles/gen_progress_data.py
"""

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
PROGRESS = ROOT / "tests" / "goldens" / "bubbles" / "progress"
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
    """Write tests/bubbles_progress_data.mojo."""
    lines = [
        '"""GENERATED FILE - do not edit by hand.',
        "",
        "Progress goldens (tests/goldens/bubbles/progress, bubbles@1deada9, D16).",
        'Regenerate with `python3 -I tools/bubbles/gen_progress_data.py`."""',
        "",
        "from std.collections import List",
        "",
        "",
        "def progress_goldens() -> List[String]:",
        "    var o = List[String]()",
    ]
    for path in sorted(PROGRESS.glob("*.golden")):
        key = path.name[: -len(".golden")]
        lines.append(f"    o.append({lit(key)})")
        lines.append(f"    o.append({lit(path.read_text(encoding='utf-8'))})")
    lines.extend(["    return o^", ""])
    for name in ("animate_0_to_1", "animate_1_to_0p25"):
        frames = json.loads((PROGRESS / f"{name}.json").read_text(encoding="utf-8"))
        lines.extend([f"def {name}() -> List[String]:", "    var o = List[String]()"])
        for fr in frames:
            lines.append(f"    o.append({lit(fr['view'])})")
            lines.append(f"    o.append({lit('1' if fr['is_animating'] else '0')})")
        lines.extend(["    return o^", ""])
    (ROOT / "tests" / "bubbles_progress_data.mojo").write_text("\n".join(lines))


if __name__ == "__main__":
    main()
