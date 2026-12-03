"""Embed the fuzzy filter goldens into tests/bubbles_fuzzy_data.mojo.

Source: tests/goldens/bubbles/list/fuzzy_filter_ranks.json (sahilm/fuzzy
v0.1.3 via charmbracelet/bubbles@1deada9, decision D16).
Run: python3 -I tools/bubbles/gen_fuzzy_data.py
"""

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
SOURCE = ROOT / "tests" / "goldens" / "bubbles" / "list" / "fuzzy_filter_ranks.json"
ESCAPES = {"\\": "\\\\", '"': '\\"', "\n": "\\n", "\t": "\\t", "\r": "\\r"}


def lit(text: str) -> str:
    """Render text as a Mojo string literal."""
    return '"' + "".join(ESCAPES.get(ch, ch) for ch in text) + '"'


def ranks(rows: list[dict]) -> str:
    """`index:m1,m2;index:m1` encoding of a rank list."""
    return ";".join(
        f"{r['Index']}:" + ",".join(str(m) for m in r["MatchedIndexes"]) for r in rows
    )


def func(name: str, values: list[str]) -> list[str]:
    """One generated function returning a flat list of strings."""
    lines = [f"def {name}() -> List[String]:", "    var o = List[String]()"]
    lines.extend(f"    o.append({lit(v)})" for v in values)
    lines.extend(["    return o^", ""])
    return lines


def main() -> None:
    """Write tests/bubbles_fuzzy_data.mojo."""
    data = json.loads(SOURCE.read_text(encoding="utf-8"))
    lines = [
        '"""GENERATED FILE - do not edit by hand.',
        "",
        "Fuzzy goldens (tests/goldens/bubbles/list, sahilm/fuzzy v0.1.3, D16).",
        'Regenerate with `python3 -I tools/bubbles/gen_fuzzy_data.py`."""',
        "",
        "from std.collections import List",
        "",
        "",
    ]
    lines.extend(func("fuzzy_targets", data["targets"]))
    cases: list[str] = []
    for case in data["cases"]:
        cases += [
            case["term"],
            ranks(case["default_filter"]),
            ranks(case["unsorted_filter"]),
        ]
    lines.extend(func("fuzzy_cases", cases))
    (ROOT / "tests" / "bubbles_fuzzy_data.mojo").write_text("\n".join(lines))


if __name__ == "__main__":
    main()
