"""Embed the pflag differential fuzz rows into tests/pflag_fuzz_data.mojo.

Layout of `fuzz_rows()`: per file `name, unknown, interspersed, nrows`, then per
row `nargv, argv..., error, kind, nargs, args..., dash, nchanged, (k, v)...,
output`. Run: python3 -I tools/pflag/gen_fuzz_data.py
"""

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
FUZZ = ROOT / "tests" / "goldens" / "pflag" / "fuzz"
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


def file_fields(path: Path) -> list[str]:
    """Flatten one fuzz file."""
    data = json.loads(path.read_text(encoding="utf-8"))
    cfg = data["set"]
    fields = [
        path.stem,
        cfg["unknown_flags"],
        "1" if cfg["interspersed"] else "0",
        str(len(data["rows"])),
    ]
    for row in data["rows"]:
        fields.append(str(len(row["argv"])))
        fields += row["argv"]
        fields.append(row["error"] or "")
        fields.append(row.get("error_kind") or "")
        fields.append(str(len(row["args"])))
        fields += row["args"]
        fields.append(str(row["args_len_at_dash"]))
        fields.append(str(len(row["changed"])))
        for key in sorted(row["changed"]):
            fields += [key, row["changed"][key]]
        fields.append(row["output"])
    return fields


def main() -> None:
    """Write tests/pflag_fuzz_data.mojo, one function per fuzz file."""
    lines = [
        '"""GENERATED FILE - do not edit by hand.',
        "",
        "Differential fuzz rows of tests/goldens/pflag/fuzz (spf13/pflag@d77ebfa).",
        'Regenerate with `python3 -I tools/pflag/gen_fuzz_data.py`."""',
        "",
        "from std.collections import List",
        "",
    ]
    paths = [p for p in sorted(FUZZ.glob("*.json")) if p.stem != "flagset"]
    for n, path in enumerate(paths):
        lines += ["", f"def fuzz_file_{n}() -> List[String]:"]
        lines.append("    var o = List[String]()")
        lines.extend(f"    o.append({lit(v)})" for v in file_fields(path))
        lines.extend(["    return o^", ""])
    lines += [
        "",
        f"comptime FUZZ_FILES = {len(paths)}",
        "",
        "",
        "def fuzz_file(i: Int) -> List[String]:",
    ]
    for n in range(len(paths)):
        lines.append(f"    if i == {n}:")
        lines.append(f"        return fuzz_file_{n}()")
    lines.extend(["    return List[String]()", ""])
    (ROOT / "tests" / "pflag_fuzz_data.mojo").write_text("\n".join(lines))


if __name__ == "__main__":
    main()
