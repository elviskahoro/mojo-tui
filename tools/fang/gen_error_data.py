"""Embed the fang plain-profile error goldens into tests/fang_error_data.mojo.

Source: tests/goldens/fang/MANIFEST.tsv rows whose description says
`returns error "<message>"` plus the matching plain/**/err*.golden or
error.golden files (fang@e4b230d, spec CLI-190..195).
Run: python3 -I tools/fang/gen_error_data.py
"""

import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
GOLDEN = ROOT / "tests" / "goldens" / "fang"
ESCAPES = {"\\": "\\\\", '"': '\\"', "\n": "\\n", "\t": "\\t", "\r": "\\r"}
DEFAULT_WIDTH = 120


def lit(text: str) -> str:
    """Render text as a Mojo string literal."""
    return '"' + "".join(ESCAPES.get(ch, ch) for ch in text) + '"'


def main() -> None:
    """Write flat rows: source, width, message, expected."""
    lines = [
        '"""GENERATED FILE - do not edit by hand.',
        "",
        "Fang error goldens. Regenerate with `python3 -I tools/fang/gen_error_data.py`.",
        '"""',
        "",
        "from std.collections import List",
        "",
        "",
        "def error_rows() -> List[String]:",
        "    var o = List[String]()",
    ]
    manifest = (GOLDEN / "MANIFEST.tsv").read_text(encoding="utf-8").splitlines()[1:]
    for row in manifest:
        name, _ids, desc = row.split("\t")[:3]
        is_err = "/plain/" in name and (
            "/err" in name or name.endswith("/error.golden")
        )
        if not is_err:
            continue
        msg = re.search(r'returns error (".*")\s*$', desc)
        if not msg:
            continue
        width = re.search(r"__FANG_TEST_WIDTH=(\w+)", desc)
        if width:
            w = int(width.group(1)) if width.group(1).isdigit() else 0
        else:
            w = DEFAULT_WIDTH
        text = (GOLDEN / name).read_text(encoding="utf-8")
        for v in (name, str(w), json.loads(msg.group(1)), text):
            lines.append(f"    o.append({lit(v)})")
    lines.extend(["    return o^", ""])
    (ROOT / "tests" / "fang_error_data.mojo").write_text("\n".join(lines))


if __name__ == "__main__":
    main()
