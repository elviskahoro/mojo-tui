"""Embed the pflag usage goldens into tests/pflag_usage_data.mojo.

Every case except those that need parsed arguments (print_defaults, covered by
its own test) is embedded; each flag row has ten fields (the last two carry the
explicit NoOptDefVal). Run: python3 -I tools/pflag/gen_usage_data.py
"""

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
USAGE = ROOT / "tests" / "goldens" / "pflag" / "usage"
SKIP = {"print_defaults"}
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


def case_lines(path: Path) -> list[str]:
    """Rows: header, flags, then one (width, golden) pair per width."""
    data = json.loads(path.read_text(encoding="utf-8"))
    flags = data["input"]["flags"]
    name = data["input"]["name"]
    if name in SKIP:
        return []
    fields = [
        name,
        "1" if data["input"]["set"]["sort_flags"] else "0",
        str(len(flags)),
    ]
    for f in flags:
        fields += [
            f["kind"],
            f["name"],
            f.get("short", ""),
            f.get("default", ""),
            f["usage"],
            "1" if f.get("hidden") else "0",
            f.get("deprecated", ""),
            f.get("shorthand_deprecated", ""),
            "1" if "no_opt_def_val" in f else "0",
            f.get("no_opt_def_val", ""),
        ]
    fields.append(str(len(data["widths"])))
    for width in data["widths"]:
        golden = (USAGE / f"{name}.w{width}.golden").read_text(encoding="utf-8")
        fields += [str(width), golden]
    return [f"    o.append({lit(v)})" for v in fields]


def main() -> None:
    """Write tests/pflag_usage_data.mojo."""
    lines = [
        '"""GENERATED FILE - do not edit by hand.',
        "",
        "Usage-formatting goldens for the pflag usage tests",
        "(tests/goldens/pflag/usage, spf13/pflag@d77ebfa, decision D16).",
        'Regenerate with `python3 -I tools/pflag/gen_usage_data.py`."""',
        "",
        "from std.collections import List",
        "",
        "",
        "def usage_cases() -> List[String]:",
        "    var o = List[String]()",
    ]
    count = 0
    for path in sorted(USAGE.glob("*.input.json")):
        rows = case_lines(path)
        if rows:
            lines.extend(rows)
            count += 1
    lines.extend(["    return o^", ""])
    (ROOT / "tests" / "pflag_usage_data.mojo").write_text("\n".join(lines))


if __name__ == "__main__":
    main()
