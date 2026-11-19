#!/usr/bin/env python3
"""Generate the W2.7 join/place test data for tui (task W2.7, spec 01 §4.14).

Source of truth: the lipgloss layout goldens committed under
`tests/goldens/lipgloss/` (see tests/goldens/README.md; generated from the
pinned upstream Go libraries, decision D16). This script transcribes the
in-scope golden cases — every golden whose MANIFEST row pins one of
STY-165..STY-170 or STY-180 (`join/*.json`, `join/boxes_*.golden`,
`place/place.json`, the nine `place/*.golden` whitespace scenarios and the
four `style/max/width_*.golden` MaxWidth truncation scenarios, which pin
STY-180 alongside W2.5's STY-113) — into `tests/w27_layout_data.mojo`:
one `JoinCase`/`PlaceCase` per JSON row (with the exact inputs, positions
and expected bytes) and one `GoldenCase` per raw golden (expected bytes;
the input and whitespace construction lives in
`tests/test_w27_join_place.mojo`, mirroring the upstream generator).

Regenerate in place (then reformat):
    python3 tools/style/gen_w27_layout_data.py && pixi run format

Never hand-write a golden: if a scenario is missing, extend the generator
in SanhedrinTech/bristol-ventures (goldens/gen/cmd/lipgloss) instead.
"""

from __future__ import annotations

import json
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parent.parent
GOLDENS = REPO / "tests" / "goldens" / "lipgloss"
OUT = REPO / "tests" / "w27_layout_data.mojo"

W27_IDS = ("STY-165", "STY-166", "STY-167", "STY-168", "STY-169", "STY-170", "STY-180")


def esc(data: bytes) -> str:
    """Escape raw golden bytes into a Mojo string literal body.

    ASCII escapes use Mojo escape sequences; UTF-8 payload bytes pass
    through unchanged (the emitted source is UTF-8, so multi-byte
    sequences must not be re-encoded).
    """
    out = bytearray()
    for byte in data:
        if byte == 0x5C:  # backslash
            out += b"\\\\"
        elif byte == 0x22:  # double quote
            out += b'\\"'
        elif byte == 0x1B:
            out += b"\\x1b"
        elif byte == 0x0A:
            out += b"\\n"
        elif byte == 0x0D:
            out += b"\\r"
        elif byte == 0x09:
            out += b"\\t"
        elif byte < 0x20 or byte == 0x7F:
            out += f"\\x{byte:02x}".encode()
        else:
            out.append(byte)
    return out.decode("utf-8")


def manifest_reqs(rel: str) -> str:
    """The MANIFEST.tsv requirement_ids for one golden file."""
    for row in (GOLDENS / "MANIFEST.tsv").read_text().splitlines()[1:]:
        cols = row.split("\t")
        if cols[0] == rel:
            return cols[1]
    raise SystemExit(f"{rel} is not in the MANIFEST")


def check_w27(rel: str) -> str:
    reqs = manifest_reqs(rel)
    pinned = reqs.split(",")
    if not any(i in pinned for i in W27_IDS):
        raise SystemExit(f"{rel} pins no W2.7 requirement (pinned: {reqs})")
    return reqs


def fnum(x: float) -> str:
    """A Mojo Float64 literal for a JSON number."""
    return repr(float(x))


# ---------------------------------------------------------------------------
# JSON tables


def join_cases() -> list[str]:
    lines: list[str] = []

    def emit_table(kind: str, rel: str, tag: str) -> None:
        reqs = check_w27(rel)
        data = json.loads((GOLDENS / rel).read_text())
        # The rows are position-major; give each distinct input set a
        # stable index (its first-appearance order) so case names stay
        # addressable per input set across every position.
        input_index: dict[str, int] = {}
        for case in data:
            pos = case["pos"]
            inputs = case["inputs"]
            key = json.dumps(inputs, ensure_ascii=False)
            if key not in input_index:
                input_index[key] = len(input_index)
            i = input_index[key]
            name = f"{kind}/{fnum(pos)}/{i}"
            inits = ", ".join(f'"{esc(s.encode())}"' for s in inputs)
            lines.append("    cases.append(")
            lines.append(
                f'        JoinCase("{name}", "{reqs}", {fnum(pos)},'
            )
            lines.append(f"            [{inits}],")
            lines.append(f'            "{esc(case["output"].encode())}",')
            lines.append("        )")
            lines.append("    )")

    emit_table("join_horizontal", "join/horizontal.json", "h")
    emit_table("join_vertical", "join/vertical.json", "v")
    return lines


def place_cases() -> list[str]:
    lines: list[str] = []
    reqs = check_w27("place/place.json")
    data = json.loads((GOLDENS / "place/place.json").read_text())
    input_tags = {"x": "x", "ab\ncde": "ab_cde", "你好": "nihao"}
    for case in data:
        tag = input_tags[case["input"]]
        name = (
            f"place/{case['width']}x{case['height']}"
            f"/{fnum(case['hpos'])}/{fnum(case['vpos'])}/{tag}"
        )
        lines.append("    cases.append(")
        lines.append(
            f'        PlaceCase("{name}", "{reqs}", {case["width"]},'
            f' {case["height"]},'
        )
        lines.append(
            f"            {fnum(case['hpos'])}, {fnum(case['vpos'])},"
        )
        lines.append(f'            "{esc(case["input"].encode())}",')
        lines.append(f'            "{esc(case["output"].encode())}",')
        lines.append("        )")
        lines.append("    )")
    return lines


# ---------------------------------------------------------------------------
# Raw goldens (inputs and whitespace options are built in the test)


GOLDENS_RAW: list[tuple[str, str]] = [
    # (relative path, case name)
    ("join/boxes_horizontal_center.golden", "join/boxes_horizontal_center"),
    ("join/boxes_vertical_right.golden", "join/boxes_vertical_right"),
    ("place/chars_cycle.golden", "place/chars_cycle"),
    ("place/chars_dots.golden", "place/chars_dots"),
    ("place/chars_tab.golden", "place/chars_tab"),
    ("place/chars_wide.golden", "place/chars_wide"),
    ("place/chars_zwj.golden", "place/chars_zwj"),
    ("place/style_and_chars.golden", "place/style_and_chars"),
    ("place/style_bg.golden", "place/style_bg"),
    ("place/styled_block.golden", "place/styled_block"),
    ("place/vertical_only.golden", "place/vertical_only"),
    ("style/max/width_emoji.golden", "style/max/width_emoji"),
    ("style/max/width_styled.golden", "style/max/width_styled"),
    ("style/max/width_wide.golden", "style/max/width_wide"),
    ("style/max/width_wide_odd.golden", "style/max/width_wide_odd"),
]


def golden_cases() -> list[str]:
    lines: list[str] = []
    seen: set[str] = set()
    for rel, name in GOLDENS_RAW:
        if rel in seen:
            raise SystemExit(f"duplicate golden {rel}")
        seen.add(rel)
        path = GOLDENS / rel
        if not path.is_file():
            raise SystemExit(f"missing golden {path}")
        reqs = check_w27(rel)
        lines.append("    cases.append(")
        lines.append(f'        GoldenCase("{name}", "{reqs}",')
        lines.append(f'            "{esc(path.read_bytes())}",')
        lines.append("        )")
        lines.append("    )")
    return lines


def emit(fn_name: str, struct: str, doc: str, body: list[str], out: list[str]):
    out.append("")
    out.append(f"def {fn_name}() raises -> List[{struct}]:")
    out.append(f'    """{doc}"""')
    out.append("    var cases = List[" + struct + "]()")
    out.extend(body)
    out.append("    return cases^")
    out.append("")


def main() -> None:
    out = [
        '"""W2.7 join/place golden data (generated — do not edit by hand).',
        "",
        "Task W2.7 (spec 01 §4.14/§4.15, goldens tests/goldens/lipgloss).",
        "Generated by tools/style/gen_w27_layout_data.py from the committed",
        "lipgloss layout goldens: every golden whose MANIFEST row pins",
        "STY-165..STY-170 or STY-180 — join/horizontal.json,",
        "join/vertical.json, join/boxes_*.golden, place/place.json, the",
        "nine place/*.golden whitespace scenarios and the four",
        "style/max/width_*.golden MaxWidth scenarios (STY-180, shared with",
        "W2.5's STY-113). `tests/test_w27_join_place.mojo` builds the",
        "constructions for the raw goldens; this file carries the JSON",
        "table cases and the expected bytes.",
        '"""',
        "",
        "from std.collections import List",
        "",
        "",
        "@fieldwise_init",
        "struct JoinCase(Copyable, Movable):",
        "    var name: String",
        "    var reqs: String",
        "    var pos: Float64",
        "    var inputs: List[String]",
        "    var expected: String",
        "",
        "",
        "@fieldwise_init",
        "struct PlaceCase(Copyable, Movable):",
        "    var name: String",
        "    var reqs: String",
        "    var width: Int",
        "    var height: Int",
        "    var hpos: Float64",
        "    var vpos: Float64",
        "    var input: String",
        "    var expected: String",
        "",
        "",
        "@fieldwise_init",
        "struct GoldenCase(Copyable, Movable):",
        "    var name: String",
        "    var reqs: String",
        "    var expected: String",
    ]
    emit(
        "join_cases",
        "JoinCase",
        "One case per join/horizontal.json and join/vertical.json row.",
        join_cases(),
        out,
    )
    emit(
        "place_cases",
        "PlaceCase",
        "One case per place/place.json row (default whitespace).",
        place_cases(),
        out,
    )
    emit(
        "layout_goldens",
        "GoldenCase",
        "One case per raw join/place/max golden (raw bytes).",
        golden_cases(),
        out,
    )
    OUT.write_text("\n".join(out) + "\n", encoding="utf-8")
    print(f"wrote {OUT}")


if __name__ == "__main__":
    main()
