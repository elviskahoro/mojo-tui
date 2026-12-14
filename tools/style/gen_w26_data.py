#!/usr/bin/env python3
"""Generate the W2.6 border/layout test data for tui (task W2.6, spec 01
§4.11-§4.13).

Source of truth: the lipgloss goldens committed under
`tests/goldens/lipgloss/` (see tests/goldens/README.md; generated from the
pinned upstream Go libraries, decision D16). This script transcribes the
in-scope golden cases — every golden whose MANIFEST row pins one of
STY-135..STY-147, STY-150..STY-154, STY-160 or STY-161, minus the files
already consumed by W2.5's generator (rows pinning STY-100..STY-117 or
STY-120..STY-129: padding/one..bg, margin/one, align/left|center|right_width,
align/center_multiline_nowidth, align/center_bg, align/both_center,
box/padding_margin, box/width_center, box/height_bottom, box/all_colors,
color/colorwhitespace_false, color/reverse_fill, size/height_*,
size/width_wrap_padding), minus `blend/one_is_fg` (pins only STY-064, W2.4)
and minus `profile/writer/border_blend.*` (primary IDs STY-048/STY-050,
W2.3's colour-profile writer) — into `tests/w26_border_layout_data.mojo`:
one `RenderCase` per .golden file, one `PresetCase` per row of
`border/presets.json` (STY-135/STY-145) and one `AlignCase` per row of the
internal-API tables `layout/align_text_vertical.json` (STY-161) and
`layout/align_text_horizontal.json` (STY-160).
`tests/test_w26_border_layout.mojo` maps each render case name to the style
construction and the render arguments (the embedded-ANSI inputs of the
align tables are carried in the data itself).

Regenerate in place (then reformat):
    python3 tools/style/gen_w26_data.py && pixi run format

Never hand-write a golden: if a scenario is missing, extend the generator
in SanhedrinTech/bristol-ventures (goldens/gen/cmd/lipgloss) instead.
"""

from __future__ import annotations

import json
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parent.parent
GOLDENS = REPO / "tests" / "goldens" / "lipgloss"
OUT = REPO / "tests" / "w26_border_layout_data.mojo"

HW = "Hello\nWorld!"
WIDE = "こんにちは\n👩‍💻 ok\né"

PRESETS = [
    "normal",
    "rounded",
    "block",
    "outer_half_block",
    "inner_half_block",
    "thick",
    "double",
    "hidden",
    "markdown",
    "ascii",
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


def esc_str(s: str) -> str:
    return esc(s.encode("utf-8"))


def f64(v: float) -> str:
    """A Mojo Float64 literal for a JSON number."""
    text = repr(float(v))
    if "e" in text or "E" in text:
        text = f"{float(v)!r}"
    if "." not in text and "e" not in text and "E" not in text:
        text += ".0"
    return text


# In-scope golden scenarios (upstream goldens/gen/cmd/lipgloss border.go /
# layout.go), transcribed. (area, name, reqs)
CASES: list[tuple[str, str, str]] = []

# -- Border preset x side matrix (border.go) --
for p in PRESETS:
    for m in range(16):
        t, r, bo, l = m & 8 != 0, m & 4 != 0, m & 2 != 0, m & 1 != 0
        CASES.append(
            (
                "border",
                f"sides/{p}/t{int(t)}r{int(r)}b{int(bo)}l{int(l)}",
                "STY-135,STY-137,STY-139,STY-140,STY-141,STY-144",
            ),
        )
    CASES.append(("border", f"default_sides/{p}", "STY-136"))
    CASES.append(("border", f"wide_content/{p}", "STY-138,STY-176"))

# -- Border colours (STY-142) --
CASES += [
    ("border", "color/fg_all", "STY-063,STY-142"),
    ("border", "color/fg_2", "STY-063,STY-142"),
    ("border", "color/fg_3", "STY-063,STY-142"),
    ("border", "color/fg_4", "STY-063,STY-142"),
    ("border", "color/bg_all", "STY-063,STY-142"),
    ("border", "color/fg_bg_per_side", "STY-142"),
    ("border", "color/fg_indexed_basic", "STY-142"),
    ("border", "color/content_bg_border_none", "STY-142"),
]

# -- Border blend (STY-143) --
CASES += [
    ("border", "blend/two", "STY-064,STY-143"),
    ("border", "blend/three", "STY-143"),
    ("border", "blend/offset_5", "STY-143"),
    ("border", "blend/offset_neg3", "STY-143"),
    ("border", "blend/offset_100", "STY-143"),
    ("border", "blend/overrides_fg", "STY-143"),
    ("border", "blend/top_bottom_only", "STY-143"),
    ("border", "blend/left_only", "STY-143"),
    ("border", "blend/width_padding", "STY-143"),
    ("border", "blend/wide_content", "STY-143"),
    ("border", "blend/empty", "STY-143"),
]

# -- Custom borders (STY-139, STY-140, STY-145, STY-146, STY-147) --
CASES += [
    ("border", "custom/multi_rune_top", "STY-140,STY-147"),
    ("border", "custom/wide_glyphs", "STY-140,STY-145,STY-147"),
    ("border", "custom/wide_glyphs_even", "STY-140,STY-147"),
    ("border", "custom/emoji", "STY-146,STY-147"),
    ("border", "custom/empty_glyphs", "STY-138,STY-139,STY-140"),
    ("border", "custom/multi_rune_corners", "STY-139"),
    ("border", "custom/zero_border", "STY-137"),
    ("border", "custom/combining_glyph", "STY-146"),
    ("border", "custom/top_only_corner_dropped", "STY-139"),
    ("border", "custom/left_top", "STY-139"),
]

# -- Margin background box (STY-152, STY-153) --
CASES.append(("border", "box/margin_bg", "STY-152,STY-153"))

# -- Padding (layout.go; STY-150, STY-151) --
CASES += [
    ("layout", "padding/char_x", "STY-150"),
    ("layout", "padding/char_wide", "STY-150"),
    ("layout", "padding/wrapped_lines", "STY-151"),
]

# -- Margins (layout.go; STY-152, STY-153) --
CASES += [
    ("layout", "margin/bg_vertical", "STY-153"),
    ("layout", "margin/bg_all", "STY-152,STY-153"),
    ("layout", "margin/char", "STY-152,STY-153"),
    ("layout", "margin/char_bg", "STY-152,STY-153"),
    ("layout", "margin/fg_not_applied", "STY-152"),
    ("layout", "margin/bg_from_background", "STY-090,STY-152"),
    ("layout", "margin/uneven_lines", "STY-152,STY-153"),
]

# -- Alignment through Render (layout.go; STY-160) --
CASES += [
    ("layout", "align/quarter_width", "STY-160"),
    ("layout", "align/center_wide", "STY-160,STY-176"),
    ("layout", "align/right_emoji", "STY-160,STY-176"),
]

# -- ColorWhitespace(false) fill cases (style.go; STY-154). These also pin
# STY-128 (W2.5) but STY-154 is W2.6-primary, so they are carried here too
# to keep the ID in a W2.6 test name.
CASES += [
    ("style", "color/colorwhitespace_false", "STY-128,STY-154"),
    ("style", "color/reverse_fill", "STY-128,STY-154"),
]

W26_IDS = (
    {f"STY-{n}" for n in range(135, 148)}
    | {f"STY-{n}" for n in range(150, 155)}
    | {"STY-160", "STY-161"}
)


def manifest_pins(rel: str) -> list[str]:
    rows = [
        r.split("\t")
        for r in (GOLDENS / "MANIFEST.tsv").read_text().splitlines()[1:]
        if r.split("\t")[0] == rel
    ]
    return rows[0][1].split(",") if rows else []


def check_scope(rel: str) -> None:
    if not (GOLDENS / rel).is_file():
        raise SystemExit(f"missing golden {GOLDENS / rel}")
    pinned = manifest_pins(rel)
    if not (set(pinned) & W26_IDS):
        raise SystemExit(f"{rel} pins no W2.6 requirement (pinned: {pinned})")


def main() -> None:
    lines = [
        '"""W2.6 border/layout golden data (generated — do not edit by hand).',
        "",
        "Task W2.6 (spec 01 §4.11-§4.13, goldens tests/goldens/lipgloss).",
        "Generated by tools/style/gen_w26_data.py from the committed lipgloss",
        "goldens: one `RenderCase` per in-scope .golden file (every golden",
        "whose MANIFEST row pins STY-135..STY-147, STY-150..STY-154,",
        "STY-160 or STY-161, minus the W2.5-consumed render goldens,",
        "`blend/one_is_fg` [STY-064 only, W2.4] and profile/writer/*",
        "[W2.3 colour-profile writer]), one `PresetCase` per border preset",
        "(border/presets.json) and one `AlignCase` per row of the internal",
        "alignment tables (layout/align_text_{vertical,horizontal}.json).",
        "`tests/test_w26_border_layout.mojo` maps each render case name to",
        "the style construction; this file carries the expected bytes.",
        '"""',
        "",
        "from std.collections import List",
        "",
        "",
        "@fieldwise_init",
        "struct RenderCase(Copyable, Movable):",
        "    var name: String",
        "    var reqs: String",
        "    var expected: String",
        "",
        "",
        "@fieldwise_init",
        "struct PresetCase(Copyable, Movable):",
        "    var name: String",
        "    var top: String",
        "    var bottom: String",
        "    var left: String",
        "    var right: String",
        "    var top_left: String",
        "    var top_right: String",
        "    var bottom_left: String",
        "    var bottom_right: String",
        "    var middle_left: String",
        "    var middle_right: String",
        "    var middle: String",
        "    var middle_top: String",
        "    var middle_bottom: String",
        "    var top_size: Int",
        "    var right_size: Int",
        "    var bottom_size: Int",
        "    var left_size: Int",
        "",
        "",
        "@fieldwise_init",
        "struct AlignCase(Copyable, Movable):",
        "    var input: String",
        "    var pos: Float64",
        "    var size: Int",
        "    var output: String",
        "",
        "",
        "def render_cases() raises -> List[RenderCase]:",
        '    """One case per in-scope lipgloss border/layout golden."""',
        "    var cases = List[RenderCase]()",
    ]
    seen: set[str] = set()
    for area, name, reqs in CASES:
        rel = f"{area}/{name}.golden"
        if rel in seen:
            raise SystemExit(f"duplicate case {rel}")
        seen.add(rel)
        check_scope(rel)
        expected = esc((GOLDENS / rel).read_bytes())
        lines.append("    cases.append(")
        lines.append(f'        RenderCase("{name}", "{reqs}",')
        lines.append(f'            "{expected}",')
        lines.append("        )")
        lines.append("    )")
    lines.append("    return cases^")
    lines.append("")

    # -- Presets (border/presets.json) --
    presets = json.loads((GOLDENS / "border" / "presets.json").read_text())
    lines += [
        "",
        "def preset_cases() raises -> List[PresetCase]:",
        '    """One case per border preset: the 13 glyphs and the edge sizes."""',
        "    var cases = List[PresetCase]()",
    ]
    for p in presets:
        g = p["glyphs"]
        sizes = p["sizes_trbl"]
        fields = ", ".join(
            f'"{esc_str(g[k])}"'
            for k in (
                "Top",
                "Bottom",
                "Left",
                "Right",
                "TopLeft",
                "TopRight",
                "BottomLeft",
                "BottomRight",
                "MiddleLeft",
                "MiddleRight",
                "Middle",
                "MiddleTop",
                "MiddleBottom",
            )
        )
        lines.append("    cases.append(")
        lines.append(
            f'        PresetCase("{p["name"]}", {fields},'
            f" {sizes[0]}, {sizes[1]}, {sizes[2]}, {sizes[3]},",
        )
        lines.append("        )")
        lines.append("    )")
    lines.append("    return cases^")
    lines.append("")

    # -- Internal alignment tables --
    for fn, func, struct in (
        ("align_text_vertical.json", "align_vertical_cases", "STY-161"),
        ("align_text_horizontal.json", "align_horizontal_cases", "STY-160"),
    ):
        rows = json.loads((GOLDENS / "layout" / fn).read_text())
        lines += [
            "",
            f"def {func}() raises -> List[AlignCase]:",
            f'    """The internal-API {fn.split(".")[0]} table ({struct})."""',
            "    var cases = List[AlignCase]()",
        ]
        for r in rows:
            lines.append("    cases.append(")
            lines.append(
                f'        AlignCase("{esc_str(r["input"])}",'
                f" {f64(r['pos'])}, {int(r['size'])},",
            )
            lines.append(f'            "{esc_str(r["output"])}",')
            lines.append("        )")
            lines.append("    )")
        lines.append("    return cases^")
    lines.append("")

    OUT.write_text("\n".join(lines), encoding="utf-8")
    print(
        f"wrote {OUT} with {len(CASES)} render cases, "
        f"{len(presets)} presets, "
        f"{len(json.loads((GOLDENS / 'layout' / 'align_text_vertical.json').read_text()))}"
        f" vertical + "
        f"{len(json.loads((GOLDENS / 'layout' / 'align_text_horizontal.json').read_text()))}"
        f" horizontal align cases",
    )


if __name__ == "__main__":
    main()
