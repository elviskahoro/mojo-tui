"""Embed the tui.log goldens into tests/log_golden_data.mojo.

The Mojo test runner has no JSON or raw-bytes file reader, so the goldens under
tests/goldens/log/{record,styles,profiles,sublogger} are embedded as Mojo source.
Run: python3 -I tools/log/gen_golden_data.py
"""

from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
GOLDENS = ROOT / "tests" / "goldens" / "log"
AREAS = ["record", "styles", "profiles", "sublogger"]
ESCAPES = {"\\": "\\\\", '"': '\\"', "\n": "\\n", "\t": "\\t", "\r": "\\r"}
DEL = 0x7F
SPACE = 0x20


def lit(raw: bytes) -> str:
    """Render bytes as a Mojo string literal (raises on invalid UTF-8)."""
    out = []
    for ch in raw.decode("utf-8"):
        code = ord(ch)
        if ch in ESCAPES:
            out.append(ESCAPES[ch])
        elif code < SPACE or code == DEL:
            out.append(f"\\x{code:02x}")
        else:
            out.append(ch)
    return '"' + "".join(out) + '"'


def area_lines(area: str, skipped: list[str]) -> list[str]:
    """Emit one `goldens_<area>` function."""
    lines = [f"def goldens_{area}() -> List[String]:", "    var o = List[String]()"]
    for case in sorted((GOLDENS / area).iterdir()):
        if not case.is_dir():
            continue
        for golden in sorted(case.glob("*.golden")):
            try:
                value = lit(golden.read_bytes())
            except UnicodeDecodeError:
                skipped.append(f"{area}/{case.name}/{golden.name}")
                continue
            key = f"{area}/{case.name}/{golden.stem}"
            lines.append(f"    o.append({lit(key.encode())})")
            lines.append(f"    o.append({value})")
    lines.extend(["    return o^", ""])
    return lines


def main() -> None:
    """Write tests/log_golden_data.mojo."""
    lines = [
        '"""GENERATED FILE - do not edit by hand.',
        "",
        "Golden outputs for the tui.log tests (tests/goldens/log, upstream",
        "charmbracelet/log@394fd9b, decision D16). Regenerate with",
        '`python3 -I tools/log/gen_golden_data.py`."""',
        "",
        "from std.collections import List",
        "",
    ]
    skipped: list[str] = []
    for area in AREAS:
        lines.extend(area_lines(area, skipped))
    (ROOT / "tests" / "log_golden_data.mojo").write_text("\n".join(lines))
    print("skipped (not valid UTF-8):", skipped)  # noqa: T201


if __name__ == "__main__":
    main()
