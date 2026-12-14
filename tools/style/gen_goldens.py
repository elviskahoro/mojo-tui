#!/usr/bin/env python3
"""Generate the W2.4 style test data for tui (task W2.4, spec 01 §4.6-§4.8).

Source of truth: the lipgloss goldens committed under
`tests/goldens/lipgloss/` (getters/getters.json and inherit/getters.json,
see tests/goldens/README.md; generated from the pinned upstream Go
libraries, decision D16). This script transcribes them into
`tests/w24_style_data.mojo` as one flat `StyleExpect` struct per case
(every getter the goldens record) so `tests/test_w24_style.mojo` can
assert against them without a JSON parser. The test file maps each case
name to the style construction; this file only carries the expectations.

Regenerate in place (then reformat):
    python3 tools/style/gen_goldens.py && pixi run format

Never hand-write a golden: if a scenario is missing, extend the generator
in SanhedrinTech/bristol-ventures (goldens/gen/cmd/lipgloss) instead.
"""

from __future__ import annotations

import json
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parent.parent
GOLDENS = REPO / "tests" / "goldens" / "lipgloss"
OUT = REPO / "tests" / "w24_style_data.mojo"

KIND = {
    "NoColor": 0,
    "BasicColor": 1,
    "IndexedColor": 2,
    "RGBA": 3,
    "RGBColor": 3,
}

# StyleExpect field order (see the struct in the header below).
BOOL_FIELDS = [
    "bold",
    "italic",
    "underline",
    "strikethrough",
    "reverse",
    "blink",
    "faint",
    "underline_spaces",
    "strikethrough_spaces",
    "color_whitespace",
    "inline",
    "has_transform",
    "border_top",
    "border_right",
    "border_bottom",
    "border_left",
]
INT_FIELDS = [
    "width",
    "height",
    "max_width",
    "max_height",
    "tab_width",
    "blend_offset",
    "underline_style",
    "padding_top",
    "padding_right",
    "padding_bottom",
    "padding_left",
    "padding_char",
    "margin_top",
    "margin_right",
    "margin_bottom",
    "margin_left",
    "margin_char",
    "border_top_size",
    "border_right_size",
    "border_bottom_size",
    "border_left_size",
    "border_top_width",
    "horizontal_border_size",
    "vertical_border_size",
    "horizontal_padding",
    "vertical_padding",
    "horizontal_margins",
    "vertical_margins",
    "horizontal_frame_size",
    "vertical_frame_size",
    "frame_x",
    "frame_y",
]
FLOAT_FIELDS = ["align_h", "align_v"]
COLOR_FIELDS = [
    "foreground",
    "background",
    "underline_color",
    "border_top_fg",
    "border_right_fg",
    "border_bottom_fg",
    "border_left_fg",
    "border_top_bg",
    "border_right_bg",
    "border_bottom_bg",
    "border_left_bg",
]
STRING_FIELDS = [
    "value",
    "link",
    "link_params",
    "border_top_s",
    "border_bottom_s",
    "border_left_s",
    "border_right_s",
    "border_top_left_s",
    "border_top_right_s",
    "border_bottom_left_s",
    "border_bottom_right_s",
    "border_middle_left_s",
    "border_middle_right_s",
    "border_middle_s",
    "border_middle_top_s",
    "border_middle_bottom_s",
]

GETTER_TO_FIELD = {
    "Bold": "bold",
    "Italic": "italic",
    "Underline": "underline",
    "Strikethrough": "strikethrough",
    "Reverse": "reverse",
    "Blink": "blink",
    "Faint": "faint",
    "UnderlineSpaces": "underline_spaces",
    "StrikethroughSpaces": "strikethrough_spaces",
    "ColorWhitespace": "color_whitespace",
    "Inline": "inline",
    "HasTransform": "has_transform",
    "BorderTop": "border_top",
    "BorderRight": "border_right",
    "BorderBottom": "border_bottom",
    "BorderLeft": "border_left",
    "Width": "width",
    "Height": "height",
    "MaxWidth": "max_width",
    "MaxHeight": "max_height",
    "TabWidth": "tab_width",
    "BorderForegroundBlendOffset": "blend_offset",
    "UnderlineStyle": "underline_style",
    "Padding": None,  # expanded below
    "PaddingChar": "padding_char",
    "Margin": None,
    "MarginChar": "margin_char",
    "BorderTopSize": "border_top_size",
    "BorderRightSize": "border_right_size",
    "BorderBottomSize": "border_bottom_size",
    "BorderLeftSize": "border_left_size",
    "BorderTopWidth": "border_top_width",
    "HorizontalBorderSize": "horizontal_border_size",
    "VerticalBorderSize": "vertical_border_size",
    "HorizontalPadding": "horizontal_padding",
    "VerticalPadding": "vertical_padding",
    "HorizontalMargins": "horizontal_margins",
    "VerticalMargins": "vertical_margins",
    "HorizontalFrameSize": "horizontal_frame_size",
    "VerticalFrameSize": "vertical_frame_size",
    "FrameSize": None,  # (x, y)
    "Align": "align_h",
    "AlignHorizontal": "align_h",
    "AlignVertical": "align_v",
    "Foreground": "foreground",
    "Background": "background",
    "UnderlineColor": "underline_color",
    "BorderTopForeground": "border_top_fg",
    "BorderRightForeground": "border_right_fg",
    "BorderBottomForeground": "border_bottom_fg",
    "BorderLeftForeground": "border_left_fg",
    "BorderTopBackground": "border_top_bg",
    "BorderRightBackground": "border_right_bg",
    "BorderBottomBackground": "border_bottom_bg",
    "BorderLeftBackground": "border_left_bg",
    "Value": "value",
    "Hyperlink": None,  # (link, params)
    "Border": None,  # 13 glyph strings (same as BorderStyle)
    "BorderStyle": None,
    "BorderFlags": None,  # [top, right, bottom, left]
    "BorderForegroundBlend": None,  # list of GoldenColor
}

BORDER_JSON_TO_FIELD = {
    "Top": "border_top_s",
    "Bottom": "border_bottom_s",
    "Left": "border_left_s",
    "Right": "border_right_s",
    "TopLeft": "border_top_left_s",
    "TopRight": "border_top_right_s",
    "BottomLeft": "border_bottom_left_s",
    "BottomRight": "border_bottom_right_s",
    "MiddleLeft": "border_middle_left_s",
    "MiddleRight": "border_middle_right_s",
    "Middle": "border_middle_s",
    "MiddleTop": "border_middle_top_s",
    "MiddleBottom": "border_middle_bottom_s",
}


def color_args(entry: dict) -> str:
    kind = KIND[entry["type"]]
    index = entry.get("index", 0)
    fields = entry.get("fields", [0, 0, 0, 255])
    r16, g16, b16, a16 = entry["rgba16"]
    return (
        f"GoldenColor({kind}, {index}, "
        f"{fields[0]}, {fields[1]}, {fields[2]}, {fields[3]}, "
        f"{r16}, {g16}, {b16}, {a16})"
    )


def case_args(case: dict) -> list[str]:
    g = case["getters"]
    vals: dict[str, str] = {}

    for key, value in g.items():
        field = GETTER_TO_FIELD[key]
        if key in ("PaddingChar", "MarginChar"):
            if isinstance(value, str):
                vals[field] = str(ord(value))
            else:
                vals[field] = str(value)
        elif key == "Padding":
            (
                vals["padding_top"],
                vals["padding_right"],
                vals["padding_bottom"],
                vals["padding_left"],
            ) = [str(v) for v in value]
        elif key == "Margin":
            (
                vals["margin_top"],
                vals["margin_right"],
                vals["margin_bottom"],
                vals["margin_left"],
            ) = [str(v) for v in value]
        elif key == "FrameSize":
            vals["frame_x"], vals["frame_y"] = [str(v) for v in value]
        elif key == "Hyperlink":
            vals["link"] = f'"{value[0]}"'
            vals["link_params"] = f'"{value[1]}"'
        elif key == "BorderFlags":
            (
                vals["border_top"],
                vals["border_right"],
                vals["border_bottom"],
                vals["border_left"],
            ) = ["True" if v else "False" for v in value]
        elif key in ("Border", "BorderStyle"):
            for jk, jf in BORDER_JSON_TO_FIELD.items():
                vals[jf] = f'"{value[jk]}"'
        elif key == "BorderForegroundBlend":
            vals["_blend"] = "[" + ", ".join(color_args(c) for c in value) + "]"
        elif field in FLOAT_FIELDS:
            vals[field] = repr(float(value))
        elif field in COLOR_FIELDS:
            vals[field] = color_args(value)
        elif field in STRING_FIELDS:
            vals[field] = f'"{value}"'
        elif field in BOOL_FIELDS:
            vals[field] = "True" if value else "False"
        else:
            vals[field] = str(value)

    ordered = [f'"{case["name"]}"']
    for f in BOOL_FIELDS:
        ordered.append(vals.get(f, "False"))
    for f in INT_FIELDS:
        ordered.append(vals.get(f, "0"))
    for f in FLOAT_FIELDS:
        ordered.append(vals.get(f, "0.0"))
    for f in COLOR_FIELDS:
        ordered.append(
            vals.get(f, "GoldenColor(0, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535)"),
        )
    for f in STRING_FIELDS:
        ordered.append(vals.get(f, '""'))
    ordered.append(vals.get("_blend", "[]"))
    return ordered


def emit_cases(fn_name: str, cases: list[dict], doc: str) -> str:
    lines = [f"def {fn_name}() raises -> List[StyleExpect]:"]
    lines.append(f'    """{doc}"""')
    lines.append("    var cases = List[StyleExpect]()")
    for case in cases:
        args = case_args(case)
        lines.append("    cases.append(")
        lines.append("        StyleExpect(")
        for i in range(0, len(args), 4):
            chunk = ", ".join(args[i : i + 4])
            sep = "," if i + 4 < len(args) else ","
            lines.append(f"            {chunk}{sep}")
        lines.append("        )")
        lines.append("    )")
    lines.append("    return cases^")
    lines.append("")
    return "\n".join(lines)


HEADER = '''"""W2.4 style golden data (generated — do not edit by hand).

Task W2.4 (spec 01 §4.6-§4.8, goldens tests/goldens/lipgloss). Generated by
tools/style/gen_goldens.py from getters/getters.json and
inherit/getters.json: one `StyleExpect` per case, carrying every getter
value the goldens record (61 getters per case). `tests/test_w24_style.mojo`
maps each case name to the style construction and asserts all of them.

`GoldenColor` mirrors the W2.2 data convention: kind 0 none, 1 basic,
2 indexed, 3 rgb, with the 8-bit fields and the Go `RGBA()` 16-bit
observation channels.
"""

from std.collections import List


@fieldwise_init
struct GoldenColor(Copyable, ImplicitlyCopyable, Movable):
    var kind: Int
    var index: Int
    var r: Int
    var g: Int
    var b: Int
    var a: Int
    var r16: Int
    var g16: Int
    var b16: Int
    var a16: Int


@fieldwise_init
struct StyleExpect(Copyable, Movable):
    """Expected getter values for one golden case, in fixed field order
    (name, 16 bools, 32 ints, 2 floats, 11 colours, 16 strings, blend)."""

    var name: String
    var bold: Bool
    var italic: Bool
    var underline: Bool
    var strikethrough: Bool
    var reverse: Bool
    var blink: Bool
    var faint: Bool
    var underline_spaces: Bool
    var strikethrough_spaces: Bool
    var color_whitespace: Bool
    var inline: Bool
    var has_transform: Bool
    var border_top: Bool
    var border_right: Bool
    var border_bottom: Bool
    var border_left: Bool
    var width: Int
    var height: Int
    var max_width: Int
    var max_height: Int
    var tab_width: Int
    var blend_offset: Int
    var underline_style: Int
    var padding_top: Int
    var padding_right: Int
    var padding_bottom: Int
    var padding_left: Int
    var padding_char: Int
    var margin_top: Int
    var margin_right: Int
    var margin_bottom: Int
    var margin_left: Int
    var margin_char: Int
    var border_top_size: Int
    var border_right_size: Int
    var border_bottom_size: Int
    var border_left_size: Int
    var border_top_width: Int
    var horizontal_border_size: Int
    var vertical_border_size: Int
    var horizontal_padding: Int
    var vertical_padding: Int
    var horizontal_margins: Int
    var vertical_margins: Int
    var horizontal_frame_size: Int
    var vertical_frame_size: Int
    var frame_x: Int
    var frame_y: Int
    var align_h: Float64
    var align_v: Float64
    var foreground: GoldenColor
    var background: GoldenColor
    var underline_color: GoldenColor
    var border_top_fg: GoldenColor
    var border_right_fg: GoldenColor
    var border_bottom_fg: GoldenColor
    var border_left_fg: GoldenColor
    var border_top_bg: GoldenColor
    var border_right_bg: GoldenColor
    var border_bottom_bg: GoldenColor
    var border_left_bg: GoldenColor
    var value: String
    var link: String
    var link_params: String
    var border_top_s: String
    var border_bottom_s: String
    var border_left_s: String
    var border_right_s: String
    var border_top_left_s: String
    var border_top_right_s: String
    var border_bottom_left_s: String
    var border_bottom_right_s: String
    var border_middle_left_s: String
    var border_middle_right_s: String
    var border_middle_s: String
    var border_middle_top_s: String
    var border_middle_bottom_s: String
    var blend: List[GoldenColor]
'''


def main() -> None:
    getter_cases = json.loads((GOLDENS / "getters" / "getters.json").read_text())
    inherit_cases = json.loads((GOLDENS / "inherit" / "getters.json").read_text())

    parts = [HEADER, ""]
    parts.append(
        emit_cases(
            "getter_cases",
            getter_cases,
            "Expectations for tests/goldens/lipgloss/getters/getters.json.",
        ),
    )
    parts.append(
        emit_cases(
            "inherit_cases",
            inherit_cases,
            "Expectations for tests/goldens/lipgloss/inherit/getters.json.",
        ),
    )
    OUT.write_text("\n".join(parts))
    print(
        f"wrote {OUT} ({len(getter_cases)} getter cases, {len(inherit_cases)} inherit cases)",
    )


if __name__ == "__main__":
    main()
