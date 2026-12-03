"""Embed the tui.log goldens into tests/log_golden_data.mojo.

The Mojo test runner has no JSON or raw-bytes file reader, so the goldens under
tests/goldens/log/{record,styles,profiles,sublogger} are embedded as Mojo source.
Run: python3 -I tools/log/gen_golden_data.py
"""

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
GOLDENS = ROOT / "tests" / "goldens" / "log"
AREAS = ["record", "styles", "profiles", "sublogger", "slog"]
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


def stdlog_lines() -> list[str]:
    """Emit `goldens_stdlog`: rows of (key, input, bytes written, output)."""
    lines = ["def goldens_stdlog() -> List[String]:", "    var o = List[String]()"]
    for path in sorted((GOLDENS / "stdlog").glob("*.json")):
        key = f"stdlog/{path.name[: -len('.json')]}"
        for row in json.loads(path.read_text()):
            lines.append(f"    o.append({lit(key.encode())})")
            lines.append(f"    o.append({lit(row['input'].encode())})")
            lines.append(f"    o.append({lit(str(row['n']).encode())})")
            lines.append(f"    o.append({lit(row['output'].encode())})")
    lines.extend(["    return o^", ""])
    return lines


def timelayout_lines() -> list[str]:
    """Emit `goldens_timelayouts`: rows of (zone, input, layout, formatted)."""
    data = json.loads((GOLDENS / "time" / "layouts.json").read_text())
    lines = [
        "def goldens_timelayouts() -> List[String]:",
        "    var o = List[String]()",
    ]
    for case in data["cases"]:
        for zone, formatted in case["formatted"].items():
            fields = (zone, data["inputs"][zone], case["layout"], formatted)
            lines.extend(f"    o.append({lit(f.encode())})" for f in fields)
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
    lines.extend(stdlog_lines())
    lines.extend(timelayout_lines())
    (ROOT / "tests" / "log_golden_data.mojo").write_text("\n".join(lines))
    print("skipped (not valid UTF-8):", skipped)  # noqa: T201


if __name__ == "__main__":
    main()
