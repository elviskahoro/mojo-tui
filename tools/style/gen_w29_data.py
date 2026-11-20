#!/usr/bin/env python3
"""Generate the W2.9 table/list/tree test data for tui (task W2.9).

Source of truth: the lipgloss container goldens committed under
`tests/goldens/lipgloss/` (see tests/goldens/README.md; generated from
the pinned upstream Go libraries, decision D16). This script transcribes
the in-scope golden cases — every golden under `table/`, `list/` and
`tree/` whose MANIFEST row pins one of STY-TBL-*, STY-LST-*,
STY-TREE-* (plus the STY-176 wide-character scenarios), and every
upstream test golden under `upstream/{table,list,tree}/testdata/` —
into `tests/w29_containers_data.mojo`: one `GoldenCase` per golden file
(expected bytes; the constructions live in the `tests/test_w29_*.mojo`
files, mirroring the upstream generator and upstream Go tests 1:1), one
`HeightCase` per `table/height/visible_rows.json` row (render inputs
plus the post-render visibility fields), one `EnumRow` per
`list/enumerators.json` row, and one `AtRow` per
`table/data/string_data_at.json` row (with the STY-TBL-020 D6 fix:
`<panic>` becomes the port's fixed `""` expectation, flagged by
`deviation`).

Regenerate in place (then reformat):
    python3 tools/style/gen_w29_data.py && pixi run format

Never hand-write a golden: if a scenario is missing, extend the generator
in SanhedrinTech/bristol-ventures (goldens/gen/cmd/lipgloss) instead.
"""

from __future__ import annotations

import json
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parent.parent
GOLDENS = REPO / "tests" / "goldens" / "lipgloss"
OUT = REPO / "tests" / "w29_containers_data.mojo"

LIBS = ("table", "list", "tree")
W29_PREFIXES = ("STY-TBL-", "STY-LST-", "STY-TREE-")

# Upstream testdata files with no corresponding test at the pinned commit
# a79c946 (historical leftovers in charmbracelet/lipgloss's testdata):
# TestTableMarginAndRightAlignment was removed and TestTableRowSeparators
# lost its no_overflow/with_overflow subtests before the pin. There is no
# test body to port 1:1, so they are skipped (and listed in the generated
# file) rather than faked — see docs/decisions/w2-9-table-list-tree.md.
STALE_UPSTREAM = {
    "upstream/table/testdata/TestTableMarginAndRightAlignment.golden",
    "upstream/table/testdata/TestTableRowSeparators/no_overflow.golden",
    "upstream/table/testdata/TestTableRowSeparators/with_overflow.golden",
}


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


def manifest() -> dict[str, str]:
    rows: dict[str, str] = {}
    for row in (GOLDENS / "MANIFEST.tsv").read_text().splitlines()[1:]:
        cols = row.split("\t")
        if len(cols) >= 2:
            rows[cols[0]] = cols[1]
    return rows


def reqs_for(rel: str, man: dict[str, str]) -> str:
    if rel in man:
        return man[rel]
    raise SystemExit(f"{rel} is not in the MANIFEST")


def golden_cases(lib: str, man: dict[str, str]) -> list[str]:
    """One GoldenCase per .golden file under `<lib>/` (generated) and
    `<lib>/upstream/testdata/` (upstream test goldens, names prefixed
    `upstream/`)."""
    lines: list[str] = []
    roots = [
        (GOLDENS / lib, ""),
        (GOLDENS / "upstream" / lib / "testdata", "upstream/"),
    ]
    seen: set[str] = set()
    for root, prefix in roots:
        for path in sorted(root.rglob("*.golden")):
            rel = path.relative_to(GOLDENS).as_posix()
            if rel in STALE_UPSTREAM:
                lines.append(f"    # skipped stale upstream golden: {rel}")
                continue
            name = prefix + path.relative_to(root).with_suffix("").as_posix()
            reqs = reqs_for(rel, man)
            seen.add(rel)
            lines.append("    cases.append(")
            lines.append(f'        GoldenCase("{name}", "{reqs}",')
            expected = esc(path.read_bytes())
            lines.append(f'            "{expected}",')
            lines.append("        )")
            lines.append("    )")
    # Cross-check: every MANIFEST row under `<lib>/` that pins a W2.9
    # requirement and is a .golden file must have been emitted.
    for rel, reqs in man.items():
        if not rel.startswith(lib + "/"):
            continue
        pinned = reqs.split(",")
        if not any(r.startswith(W29_PREFIXES) or r == "STY-176" for r in pinned):
            continue
        if rel.endswith(".golden") and rel not in seen:
            raise SystemExit(f"MANIFEST row {rel} has no emitted golden case")
    return lines


def height_cases() -> list[str]:
    """One HeightCase per table/height/visible_rows.json row: the render
    inputs (Height -1 = never called) plus First/Last/Visible/Offset
    after the render (STY-TBL-016, STY-TBL-018)."""
    reqs = reqs_for("table/height/visible_rows.json", manifest())
    data = json.loads((GOLDENS / "table/height/visible_rows.json").read_text())
    lines: list[str] = []
    for row in data:
        h = row["Height"]
        hname = "hunset" if h < 0 else f"h{h}"
        name = f"height/{hname}_off{row['YOffset']}_row{row['BorderRow']}"
        lines.append("    cases.append(")
        lines.append(
            f'        HeightCase("{name}", "{reqs}", {h},'
            f' {row["YOffset"]}, {bool(row["BorderRow"])},'
        )
        lines.append(
            f"            {row['First']}, {row['Last']},"
            f" {row['Visible']}, {row['Offset']},"
        )
        lines.append("        )")
        lines.append("    )")
    return lines


def enum_rows() -> list[str]:
    """One EnumRow per list/enumerators.json row (STY-LST-003)."""
    reqs = reqs_for("list/enumerators.json", manifest())
    data = json.loads((GOLDENS / "list/enumerators.json").read_text())
    lines: list[str] = []
    for row in data:
        lines.append("    cases.append(")
        lines.append(
            f'        EnumRow("{reqs}", {row["Index"]},'
            f' "{row["Alphabet"]}", "{row["Arabic"]}",'
            f' "{row["Roman"]}",'
        )
        lines.append(
            f'            "{row["Bullet"]}", "{row["Asterisk"]}",'
            f' "{row["Dash"]}",'
        )
        lines.append("        )")
        lines.append("    )")
    return lines


def at_rows() -> list[str]:
    """One AtRow per table/data/string_data_at.json row. `<panic>` marks
    the negative indices where upstream panics; the port fixes that
    (STY-TBL-020 D6 deviation) and expects `""`, so the emitted row
    carries the fixed value and `deviation=True`."""
    reqs = reqs_for("table/data/string_data_at.json", manifest())
    data = json.loads((GOLDENS / "table/data/string_data_at.json").read_text())
    lines: list[str] = []
    for row in data["at"]:
        golden = row["Value"]
        deviation = golden == "<panic>"
        value = "" if deviation else golden
        lines.append("    cases.append(")
        lines.append(
            f'        AtRow("{reqs}", {row["Row"]}, {row["Col"]},'
            f' "{esc(value.encode())}", {str(deviation).capitalize()},'
        )
        lines.append("        )")
        lines.append("    )")
    return lines


def node_children_rows() -> list[str]:
    """One NodeRow per tree/node_children.json key (STY-TREE-014,
    STY-TREE-015): NodeChildren Remove/At out of range plus nil Leaf/Tree
    values and the int root, as pinned by the golden."""
    reqs = reqs_for("tree/node_children.json", manifest())
    data = json.loads((GOLDENS / "tree" / "node_children.json").read_text())
    lines: list[str] = []
    for key in data:
        lines.append("    cases.append(")
        lines.append(
            f'        NodeRow("{reqs}", "{key}",'
            f' "{esc(str(data[key]).encode())}",'
        )
        lines.append("        )")
        lines.append("    )")
    return lines


def emit(fn_name: str, struct: str, doc: str, body: list[str]) -> list[str]:
    out: list[str] = []
    out.append(f"def {fn_name}() raises -> List[{struct}]:")
    out.append(f'    """{doc}"""')
    out.append("    var cases = List[%s]()" % struct)
    out.extend(body)
    out.append("    return cases^")
    out.append("")
    return out


def main() -> None:
    man = manifest()
    parts: list[str] = []
    parts.append(
        '''"""W2.9 table/list/tree golden data (generated — do not edit by hand).

Task W2.9 (spec 01 §4.17/§4.18/§4.19, goldens tests/goldens/lipgloss).
Generated by tools/style/gen_w29_data.py from the committed lipgloss
container goldens: every golden under `table/`, `list/` and `tree/`
pinning STY-TBL-*/STY-LST-*/STY-TREE-* (plus the STY-176 wide-character
scenarios) and every upstream test golden under
`upstream/{table,list,tree}/testdata/` (STY-TBL-023, STY-LST-006,
STY-TREE-016). The `tests/test_w29_*.mojo` files build the
constructions; this file carries the expected bytes and the JSON table
cases (`visible_rows.json`, `enumerators.json`, `string_data_at.json`).
"""

from std.collections import List


@fieldwise_init
struct GoldenCase(Copyable, Movable):
    var name: String
    var reqs: String
    var expected: String


@fieldwise_init
struct HeightCase(Copyable, Movable):
    var name: String
    var reqs: String
    var height: Int
    var y_offset: Int
    var border_row: Bool
    var first: Int
    var last: Int
    var visible: Int
    var offset: Int


@fieldwise_init
struct EnumRow(Copyable, Movable):
    var reqs: String
    var index: Int
    var alphabet: String
    var arabic: String
    var roman: String
    var bullet: String
    var asterisk: String
    var dash: String


@fieldwise_init
struct AtRow(Copyable, Movable):
    var reqs: String
    var row: Int
    var col: Int
    var value: String
    var deviation: Bool


@fieldwise_init
struct AtMeta(Copyable, Movable):
    var reqs: String
    var columns: Int
    var rows: Int


@fieldwise_init
struct NodeRow(Copyable, Movable):
    var reqs: String
    var key: String
    var value: String


'''
    )
    parts.extend(
        emit(
            "table_goldens",
            "GoldenCase",
            "One case per table golden (generated `table/**` and upstream"
            " `upstream/table/testdata/**`).",
            golden_cases("table", man),
        )
    )
    parts.extend(
        emit(
            "list_goldens",
            "GoldenCase",
            "One case per list golden (generated `list/**` and upstream"
            " `upstream/list/testdata/**`).",
            golden_cases("list", man),
        )
    )
    parts.extend(
        emit(
            "tree_goldens",
            "GoldenCase",
            "One case per tree golden (generated `tree/**` and upstream"
            " `upstream/tree/testdata/**`).",
            golden_cases("tree", man),
        )
    )
    parts.extend(
        emit(
            "node_children_rows",
            "NodeRow",
            "One case per tree/node_children.json key.",
            node_children_rows(),
        )
    )
    parts.extend(
        emit(
            "height_cases",
            "HeightCase",
            "One case per table/height/visible_rows.json row.",
            height_cases(),
        )
    )
    parts.extend(
        emit(
            "enum_rows",
            "EnumRow",
            "One case per list/enumerators.json row.",
            enum_rows(),
        )
    )
    # at_rows() also defines the at_meta local; emit it as its own function.
    parts.append("def at_rows() raises -> List[AtRow]:")
    parts.append(
        '    """One case per table/data/string_data_at.json row; the'
        " `<panic>`"
    )
    parts.append(
        "    negatives carry the port's fixed `\\\"\\\"` expectation"
        " (STY-TBL-020 D6).\"\"\""
    )
    parts.append("    var cases = List[AtRow]()")
    parts.extend(at_rows())
    parts.append("    return cases^")
    parts.append("")
    parts.append("def at_meta() raises -> AtMeta:")
    parts.append('    """The columns/rows counts of string_data_at.json."""')
    parts.append("    return AtMeta(")
    meta_reqs = reqs_for("table/data/string_data_at.json", man)
    data = json.loads((GOLDENS / "table/data/string_data_at.json").read_text())
    parts.append(f'        "{meta_reqs}", {data["columns"]}, {data["rows"]}')
    parts.append("    )")
    parts.append("")

    OUT.write_text("\n".join(parts) + "\n")
    print(f"wrote {OUT} ({OUT.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
