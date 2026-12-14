#!/usr/bin/env python3
"""Generate the W2.8 canvas/layer test data for tui (task W2.8, spec 01 §4.16).

Source of truth: the lipgloss canvas and layer goldens committed under
`tests/goldens/lipgloss/` (see tests/goldens/README.md; generated from the
pinned upstream Go libraries, decision D16). This script transcribes the
in-scope golden cases — every golden whose MANIFEST row pins one of
STY-185..STY-195 (`canvas/*.golden`, `layer/*.golden` and `layer/hit.json`)
— into `tests/w28_canvas_data.mojo` (one `W28CanvasGolden` per raw canvas
golden) and `tests/w28_layer_data.mojo` (one `W28LayerGolden` per raw layer
scene, the 56-row `hit.json` hit grid as `W28Hit` rows, the five
`layerInfo` observations as `W28LayerInfo` rows, and the scalar
`hit.json` extras as one `W28HitExtras` value). `tests/test_w28_canvas.mojo`
and `tests/test_w28_layer.mojo` map each case name to the canvas/layer/
compositor construction, mirroring the upstream generator
(goldens/gen/cmd/lipgloss/canvas.go).

The two D6 deviation files are already replaced in the golden tree before
this script runs (`layer/mixed_z_many.golden` holds the fixed stable-sort
expectation "M", `layer/hit.json`'s `mixed_z_many_hit_0_0` holds "M38");
this script transcribes them like any other golden.

Regenerate in place (then reformat):
    python3 tools/style/gen_w28_data.py && pixi run format

Never hand-write a golden: if a scenario is missing, extend the generator
in SanhedrinTech/bristol-ventures (goldens/gen/cmd/lipgloss) instead.
"""

from __future__ import annotations

import json
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parent.parent
GOLDENS = REPO / "tests" / "goldens" / "lipgloss"
OUT_CANVAS = REPO / "tests" / "w28_canvas_data.mojo"
OUT_LAYER = REPO / "tests" / "w28_layer_data.mojo"

W28_IDS = tuple(f"STY-18{i}" for i in (5, 6, 7, 8, 9)) + tuple(
    f"STY-19{i}" for i in range(6)
)

CANVAS_FILES = [
    "canvas/empty.golden",
    "canvas/render_dots.golden",
    "canvas/render_trailing_spaces.golden",
    "canvas/compose_styled.golden",
    "canvas/compose_wide_clip.golden",
    "canvas/compose_later_on_top.golden",
    "canvas/resize.golden",
    "canvas/clear.golden",
    "canvas/set_cell_wide.golden",
]

LAYER_FILES = [
    "layer/single.golden",
    "layer/overlap_z.golden",
    "layer/overlap_z_reversed.golden",
    "layer/children_offsets.golden",
    "layer/negative_offset.golden",
    "layer/only_negative.golden",
    "layer/wide_overlap.golden",
    "layer/styled_overlap.golden",
    "layer/transparent_spaces.golden",
    "layer/positive_offset_only.golden",
    "layer/equal_z_many.golden",
    "layer/mixed_z_many.golden",
    "layer/hit_scene.golden",
    "layer/refresh.golden",
]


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


def check_w28(rel: str) -> str:
    reqs = manifest_reqs(rel)
    pinned = reqs.split(",")
    if not any(i in pinned for i in W28_IDS):
        raise SystemExit(f"{rel} pins no W2.8 requirement (pinned: {reqs})")
    return reqs


def case_name(rel: str) -> str:
    return rel.split("/", 1)[1].removesuffix(".golden")


def golden_cases(files: list[str], struct: str) -> list[str]:
    body = []
    for rel in files:
        reqs = check_w28(rel)
        data = (GOLDENS / rel).read_bytes()
        body.append("    cases.append(")
        body.append(f'        {struct}("{case_name(rel)}", "{reqs}",')
        body.append(f'            "{esc(data)}"')
        body.append("        )")
        body.append("    )")
    return body


def hit_rows() -> list[str]:
    hit = json.loads((GOLDENS / "layer/hit.json").read_text())
    body = []
    for h in hit["hits"]:
        body.append("    cases.append(")
        body.append(
            "        W28Hit("
            f'{h["X"]}, {h["Y"]}, "{esc(h["ID"].encode())}", '
            f"{'False' if h['Empty'] else 'True'}, "
            f"{h['Bounds'][0]}, {h['Bounds'][1]}, {h['Bounds'][2]}, {h['Bounds'][3]}"
            ")",
        )
        body.append("    )")
    return body


def layer_info_rows() -> list[str]:
    hit = json.loads((GOLDENS / "layer/hit.json").read_text())
    body = []
    for l in hit["layers"]:
        body.append("    cases.append(")
        body.append(
            "        W28LayerInfo("
            f'"{esc(l["ID"].encode())}", {l["Width"]}, {l["Height"]}, '
            f"{l['X']}, {l['Y']}, {l['Z']}, {l['MaxZ']}"
            ")",
        )
        body.append("    )")
    return body


def hit_extras() -> list[str]:
    hit = json.loads((GOLDENS / "layer/hit.json").read_text())
    b = hit["bounds"]
    fields = [
        f"{b[0]}, {b[1]}, {b[2]}, {b[3]}",
        f'"{hit["root_get_layer_child"]}"',
        f'"{hit["root_get_layer_empty"]}"',
        f'"{hit["root_get_layer_none"]}"',
        f'"{hit["comp_get_layer_b"]}"',
        f'"{hit["comp_get_layer_empty"]}"',
        f'"{esc(hit["add_nil_layer_panic"].encode())}"',
        f'"{hit["equal_z_many_hit_0_0"]}"',
        f'"{hit["equal_z_many_render"]}"',
        f'"{hit["mixed_z_many_hit_0_0"]}"',
        f'"{hit["mixed_z_many_stable_expectation"]}"',
    ]
    return [
        "    return W28HitExtras(",
        f"        {fields[0]},",
        *[f"        {f}," for f in fields[1:]],
        "    )",
    ]


def emit(fn_name: str, struct: str, doc: str, body: list[str], out: list[str]) -> None:
    out.append("")
    out.append(f"def {fn_name}() raises -> List[{struct}]:")
    out.append(f'    """{doc}"""')
    out.append(f"    var cases = List[{struct}]()")
    out.extend(body)
    out.append("    return cases^")
    out.append("")


def main() -> None:
    # -- canvas data module ----------------------------------------------
    out = [
        '"""W2.8 canvas golden data (generated — do not edit by hand).',
        "",
        "Task W2.8 (spec 01 §4.16, goldens tests/goldens/lipgloss).",
        "Generated by tools/style/gen_w28_data.py from the committed",
        "lipgloss canvas goldens: every golden whose MANIFEST row pins",
        "STY-185..STY-187 (canvas/*). tests/test_w28_canvas.mojo maps",
        "each case name to the canvas construction, mirroring the",
        "upstream generator (goldens/gen/cmd/lipgloss/canvas.go).",
        '"""',
        "",
        "from std.collections import List",
        "",
        "",
        "@fieldwise_init",
        "struct W28CanvasGolden(Copyable, Movable):",
        "    var name: String",
        "    var reqs: String",
        "    var expected: String",
        "",
    ]
    emit(
        "w28_canvas_goldens",
        "W28CanvasGolden",
        "One case per raw canvas golden (byte-exact expected render).",
        golden_cases(CANVAS_FILES, "W28CanvasGolden"),
        out,
    )
    OUT_CANVAS.write_text("\n".join(out) + "\n", encoding="utf-8")
    print(f"wrote {OUT_CANVAS}")

    # -- layer data module -------------------------------------------------
    out = [
        '"""W2.8 layer/compositor golden data (generated — do not edit).',
        "",
        "Task W2.8 (spec 01 §4.16, goldens tests/goldens/lipgloss).",
        "Generated by tools/style/gen_w28_data.py from the committed",
        "lipgloss layer goldens: every golden whose MANIFEST row pins",
        "STY-188..STY-195 (layer/*), plus the layer/hit.json hit grid,",
        "layerInfo observations and scalar extras. The two D6 deviation",
        "files (layer/mixed_z_many.golden, layer/hit.json's",
        "mixed_z_many_hit_0_0) hold the fixed stable-sort expectations",
        "already; they are transcribed like any other golden.",
        "tests/test_w28_layer.mojo maps each case name to the",
        "layer/compositor construction, mirroring the upstream generator",
        "(goldens/gen/cmd/lipgloss/canvas.go).",
        '"""',
        "",
        "from std.collections import List",
        "",
        "",
        "@fieldwise_init",
        "struct W28LayerGolden(Copyable, Movable):",
        "    var name: String",
        "    var reqs: String",
        "    var expected: String",
        "",
        "",
        "@fieldwise_init",
        "struct W28Hit(Copyable, Movable):",
        "    var x: Int",
        "    var y: Int",
        "    var id: String",
        "    var non_empty: Bool",
        "    var b0: Int",
        "    var b1: Int",
        "    var b2: Int",
        "    var b3: Int",
        "",
        "",
        "@fieldwise_init",
        "struct W28LayerInfo(Copyable, Movable):",
        "    var id: String",
        "    var width: Int",
        "    var height: Int",
        "    var x: Int",
        "    var y: Int",
        "    var z: Int",
        "    var max_z: Int",
        "",
        "",
        "@fieldwise_init",
        "struct W28HitExtras(Copyable, Movable):",
        "    var bounds_x0: Int",
        "    var bounds_y0: Int",
        "    var bounds_x1: Int",
        "    var bounds_y1: Int",
        "    var root_get_layer_child: String",
        "    var root_get_layer_empty: String",
        "    var root_get_layer_none: String",
        "    var comp_get_layer_b: String",
        "    var comp_get_layer_empty: String",
        "    var add_nil_panic: String",
        "    var equal_z_hit: String",
        "    var equal_z_render: String",
        "    var mixed_z_hit: String",
        "    var mixed_z_stable: String",
        "",
    ]
    emit(
        "w28_layer_goldens",
        "W28LayerGolden",
        "One case per raw layer/compositor scene (byte-exact render).",
        golden_cases(LAYER_FILES, "W28LayerGolden"),
        out,
    )
    emit(
        "w28_hit_cases",
        "W28Hit",
        "One case per layer/hit.json grid point (56 rows, y-major).",
        hit_rows(),
        out,
    )
    emit(
        "w28_layer_infos",
        "W28LayerInfo",
        "One case per layer/hit.json layerInfo observation.",
        layer_info_rows(),
        out,
    )
    out.append("")
    out.append("def w28_hit_extras() raises -> W28HitExtras:")
    out.append(
        '    """The scalar layer/hit.json expectations (bounds, lookups,'
        ' panic, many-layer hits)."""',
    )
    out.extend(hit_extras())
    out.append("")
    OUT_LAYER.write_text("\n".join(out) + "\n", encoding="utf-8")
    print(f"wrote {OUT_LAYER}")


if __name__ == "__main__":
    main()
