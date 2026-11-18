#!/usr/bin/env python3
"""Generate the W2.5 render test data for tui (task W2.5, spec 01 §4.9-§4.10).

Source of truth: the lipgloss render goldens committed under
`tests/goldens/lipgloss/` (see tests/goldens/README.md; generated from the
pinned upstream Go libraries, decision D16). This script transcribes the
in-scope golden cases — every golden whose MANIFEST row pins one of
STY-100..STY-117 or STY-120..STY-129, minus the `profile/writer/*` files
(primary IDs STY-048/STY-050, W2.3's colour-profile writer) and
`text/wrap.json` (the public `Wrap` API, W2.7) — into
`tests/w25_render_data.mojo` as one `RenderCase` per file: the expected
output bytes and the pinned requirement IDs. `tests/test_w25_render.mojo`
maps each case name to the style construction and the render arguments
(the two embedded-ANSI inputs are built with `render` itself, exactly like
the upstream generator composes them).

Regenerate in place (then reformat):
    python3 tools/style/gen_w25_data.py && pixi run format

Never hand-write a golden: if a scenario is missing, extend the generator
in SanhedrinTech/bristol-ventures (goldens/gen/cmd/lipgloss) instead.
"""

from __future__ import annotations

from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parent.parent
GOLDENS = REPO / "tests" / "goldens" / "lipgloss"
OUT = REPO / "tests" / "w25_render_data.mojo"

HW = "hello world"
AB_C = "ab c"
LONG_TEXT = (
    "Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do "
    "eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim "
    "ad minim veniam, quis nostrud exercitation ullamco laboris nisi ut "
    "aliquip ex ea commodo consequat."
)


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


# In-scope golden scenarios (upstream goldens/gen/cmd/lipgloss style.go /
# layout.go / border.go), transcribed. (area, name, reqs, [inputs])
CASES: list[tuple[str, str, str, list[str]]] = [
    # -- Attributes and SGR order (style.go) --
    ("style", "attr/bold", "STY-120,STY-122,STY-123", [HW]),
    ("style", "attr/italic", "STY-120,STY-122", [HW]),
    ("style", "attr/faint", "STY-120,STY-122", [HW]),
    ("style", "attr/blink", "STY-120,STY-122", [HW]),
    ("style", "attr/reverse", "STY-120,STY-122", [HW]),
    ("style", "attr/underline", "STY-120,STY-124,STY-125", [HW]),
    ("style", "attr/strikethrough", "STY-120,STY-124,STY-125", [HW]),
    ("style", "attr/bold_false", "STY-058,STY-122", [HW]),
    (
        "style",
        "attr/all_no_underline",
        "STY-120",
        ["hi"],
    ),
    ("style", "attr/all", "STY-120,STY-124,STY-126", ["a b"]),
    ("style", "attr/multiline_bold", "STY-108,STY-123", ["one\ntwo\nthree"]),
    ("style", "attr/empty_input_bold", "STY-122", [""]),
    ("style", "attr/no_props_tab", "STY-102", ["a\tb\r\nc"]),
    # -- Underline styles (TestUnderline/TestStrikethrough) --
    ("style", "underline/single", "STY-066,STY-120,STY-124", [AB_C]),
    ("style", "underline/double", "STY-120,STY-124", [AB_C]),
    ("style", "underline/curly", "STY-120,STY-124", [AB_C]),
    ("style", "underline/dotted", "STY-120,STY-124", [AB_C]),
    ("style", "underline/dashed", "STY-120,STY-124", [AB_C]),
    ("style", "underline/curly_red_color", "STY-120,STY-126", [AB_C]),
    ("style", "underline/color_only", "STY-120", [AB_C]),
    ("style", "underline/spaces_false", "STY-125", [AB_C]),
    ("style", "underline/spaces_true_only", "STY-125", [AB_C]),
    ("style", "underline/fg_bg", "STY-126", [AB_C]),
    ("style", "underline/wide_and_emoji", "STY-124", ["你好 👩‍💻 é"]),
    (
        "style",
        "underline/embedded_ansi",
        "STY-124,STY-127",
        ["EMBED:hi there"],
    ),
    ("style", "strikethrough/plain", "STY-124,STY-125", [AB_C]),
    (
        "style",
        "strikethrough/spaces_false",
        "STY-125",
        [AB_C],
    ),
    (
        "style",
        "strikethrough/spaces_true_only",
        "STY-125",
        [AB_C],
    ),
    ("style", "strikethrough/with_underline", "STY-124,STY-126", [AB_C]),
    # -- Colors --
    ("style", "color/fg_rgb", "STY-121", ["x"]),
    ("style", "color/bg_rgb", "STY-121", ["x"]),
    ("style", "color/fg_indexed", "STY-121", ["x"]),
    ("style", "color/bg_indexed", "STY-121", ["x"]),
    ("style", "color/fg_basic_1", "STY-121", ["x"]),
    ("style", "color/bg_basic_1", "STY-121", ["x"]),
    ("style", "color/fg_basic_9", "STY-121", ["x"]),
    ("style", "color/bg_basic_9", "STY-121", ["x"]),
    ("style", "color/fg_rgbcolor", "STY-121", ["x"]),
    ("style", "color/fg_nocolor", "STY-007,STY-122", ["x"]),
    ("style", "color/fg_alpha_half", "STY-018,STY-121", ["x"]),
    ("style", "color/bg_padding_width", "STY-109,STY-111,STY-128", ["ab"]),
    (
        "style",
        "color/colorwhitespace_false",
        "STY-128,STY-154",
        ["ab"],
    ),
    (
        "style",
        "color/reverse_fill",
        "STY-128,STY-154",
        ["ab"],
    ),
    # -- Hyperlinks --
    ("style", "hyperlink/plain", "STY-108,STY-129", ["link"]),
    ("style", "hyperlink/params", "STY-067,STY-129", ["link"]),
    ("style", "hyperlink/bold", "STY-129", ["link"]),
    (
        "style",
        "hyperlink/multiline_border",
        "STY-108,STY-129",
        ["a\nb"],
    ),
    # -- Value / SetString --
    ("style", "value/setstring_render", "STY-068,STY-100", ["foo"]),
    (
        "style",
        "value/setstring_multi",
        "STY-068,STY-100",
        ["c", "d"],
    ),
    ("style", "value/no_args", "STY-100", []),
    ("style", "value/margin_right", "STY-117", ["foo"]),
    ("style", "value/margin_left_empty", "STY-117", [""]),
    # -- Tabs --
    ("style", "tabs/default", "STY-103", ["[\t]"]),
    ("style", "tabs/width2", "STY-103", ["[\t]"]),
    ("style", "tabs/width0", "STY-103", ["[\t]"]),
    ("style", "tabs/width_minus1", "STY-060,STY-103", ["[\t]"]),
    ("style", "tabs/multiline", "STY-103", ["\ta\nb\t\tc"]),
    # -- Transform --
    ("style", "transform/upper", "STY-101", ["hello"]),
    (
        "style",
        "transform/upper_bold_width",
        "STY-101",
        ["hello world"],
    ),
    # -- Inline --
    ("style", "inline/newlines", "STY-105", ["a\n\nb"]),
    ("style", "inline/bold_newlines", "STY-105", ["hello\nworld"]),
    ("style", "inline/ignores_box", "STY-112", ["a\nb"]),
    ("style", "inline/width", "STY-106,STY-111", ["a\nb"]),
    # -- CR/LF --
    ("style", "crlf/crlf_bold", "STY-104", ["a\r\nb\r\n"]),
    ("style", "crlf/lf_bold", "STY-104", ["a\nb\n"]),
    ("style", "crlf/lone_cr", "STY-104", ["a\rb"]),
    ("style", "crlf/crlf_border", "STY-104,STY-177", ["ab\r\ncd"]),
    # -- Max width / height --
    ("style", "max/width", "STY-113", ["hello world\nhi"]),
    ("style", "max/width_styled", "STY-113,STY-180", ["hello"]),
    ("style", "max/width_border", "STY-113", ["hello"]),
    ("style", "max/height", "STY-114", ["a\nb\nc"]),
    ("style", "max/height_border", "STY-114", ["a\nb"]),
    (
        "style",
        "max/zero",
        "STY-113,STY-114",
        ["abc\ndef"],
    ),
    # -- Width / height sizing --
    ("style", "size/width_wrap", "STY-106,STY-107", [LONG_TEXT]),
    (
        "style",
        "size/width_wrap_padding",
        "STY-107,STY-151",
        ["The quick brown fox jumps"],
    ),
    (
        "style",
        "size/width_wrap_border",
        "STY-106",
        ["The quick brown fox jumps"],
    ),
    ("style", "size/width_long_word", "STY-107", ["abcdefghijkl"]),
    ("style", "size/width_wide_wrap", "STY-107,STY-176", ["こんにちは世界"]),
    (
        "style",
        "size/width_smaller_than_frame",
        "STY-106,STY-107",
        ["hello"],
    ),
    ("style", "size/height_top", "STY-110,STY-161", ["a\nb"]),
    (
        "style",
        "size/height_center",
        "STY-110,STY-161",
        ["a\nb"],
    ),
    (
        "style",
        "size/height_bottom_bg",
        "STY-110,STY-161",
        ["a"],
    ),
    ("style", "size/height_border", "STY-106", ["a"]),
    ("style", "size/zero", "STY-106", ["abc"]),
    # -- Embedded ANSI --
    (
        "style",
        "embedded/width_wrap_styled",
        "STY-107,STY-178",
        ["EMBED:bold words here and"],
    ),
    # -- TestWidth / TestHeight parity --
    ("style", "testwidth/padding", "STY-106,STY-115", [LONG_TEXT]),
    ("style", "testwidth/border", "STY-106,STY-115", [LONG_TEXT]),
    (
        "style",
        "testwidth/padding_border",
        "STY-106,STY-115",
        [LONG_TEXT],
    ),
    (
        "style",
        "testwidth/padding_border_tb",
        "STY-106,STY-115",
        [LONG_TEXT],
    ),
    (
        "style",
        "testwidth/padding_border_left",
        "STY-106,STY-115",
        [LONG_TEXT],
    ),
    ("style", "testheight/padding", "STY-106,STY-116", ["hello"]),
    ("style", "testheight/border", "STY-106,STY-116", ["hello"]),
    (
        "style",
        "testheight/padding_border",
        "STY-106,STY-116",
        ["hello"],
    ),
    (
        "style",
        "testheight/padding_border_tb",
        "STY-106,STY-116",
        ["hello"],
    ),
    (
        "style",
        "testheight/padding_border_left",
        "STY-106,STY-116",
        ["hello"],
    ),
    # -- Layout: padding (layout.go) --
    ("layout", "padding/one", "STY-061,STY-109", ["ab\ncd"]),
    ("layout", "padding/two", "STY-061,STY-109", ["ab\ncd"]),
    ("layout", "padding/three", "STY-061,STY-109", ["ab\ncd"]),
    ("layout", "padding/four", "STY-061,STY-109", ["ab\ncd"]),
    ("layout", "padding/bg", "STY-109,STY-128", ["ab"]),
    ("layout", "padding/bg_fg_bold", "STY-128", ["ab"]),
    ("layout", "padding/underline_bg", "STY-128", ["a b"]),
    # -- Layout: margins --
    ("layout", "margin/one", "STY-061,STY-112", ["ab\ncd"]),
    # -- Layout: alignment through Render --
    ("layout", "align/left_width", "STY-111,STY-160", ["a\nbbb\ncc"]),
    ("layout", "align/center_width", "STY-111,STY-160", ["a\nbbb\ncc"]),
    ("layout", "align/right_width", "STY-111,STY-160", ["a\nbbb\ncc"]),
    (
        "layout",
        "align/center_multiline_nowidth",
        "STY-111,STY-160",
        ["a\nbbbb\ncc"],
    ),
    ("layout", "align/center_bg", "STY-111,STY-128", ["ab"]),
    ("layout", "align/both_center", "STY-110,STY-111", ["x\nyyy"]),
    # -- Border boxes (border.go) --
    ("border", "box/padding_margin", "STY-109,STY-112,STY-144", ["box"]),
    ("border", "box/width_center", "STY-106,STY-111", ["hi\nthere"]),
    ("border", "box/height_bottom", "STY-110", ["hi"]),
    ("border", "box/all_colors", "STY-128,STY-142,STY-152", ["x"]),
]

def main() -> None:
    lines = [
        '"""W2.5 render golden data (generated — do not edit by hand).',
        "",
        "Task W2.5 (spec 01 §4.9-§4.10, goldens tests/goldens/lipgloss).",
        "Generated by tools/style/gen_w25_data.py from the committed lipgloss",
        "render goldens: one `RenderCase` per in-scope golden file (every",
        "golden whose MANIFEST row pins STY-100..STY-117 or STY-120..STY-129",
        "except profile/writer/* [W2.3 colour-profile writer] and",
        "text/wrap.json [the public Wrap API, W2.7]).",
        "`tests/test_w25_render.mojo` maps each case name to the style",
        "construction; this file carries the inputs and expected bytes.",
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
        "def render_cases() raises -> List[RenderCase]:",
        '    """One case per in-scope lipgloss render golden."""',
        "    var cases = List[RenderCase]()",
    ]
    seen: set[str] = set()
    for area, name, reqs, inputs in CASES:
        rel = f"{area}/{name}.golden"
        if rel in seen:
            raise SystemExit(f"duplicate case {rel}")
        seen.add(rel)
        path = GOLDENS / rel
        if not path.is_file():
            raise SystemExit(f"missing golden {path}")
        data = path.read_bytes()
        # Validate the manifest tags this file with at least one W2.5 ID.
        rows = [
            r.split("\t")
            for r in (GOLDENS / "MANIFEST.tsv").read_text().splitlines()[1:]
            if r.split("\t")[0] == rel
        ]
        pinned = rows[0][1] if rows else ""
        w25 = [
            i
            for i in pinned.split(",")
            if i.startswith("STY-1")
            and i[4:].isdigit()
            and 100 <= int(i[4:]) <= 129
        ]
        if not w25:
            raise SystemExit(f"{rel} pins no W2.5 requirement (pinned: {pinned})")
        del inputs  # inputs live in tests/test_w25_render.mojo
        expected = esc(data)
        lines.append("    cases.append(")
        lines.append(f'        RenderCase("{name}", "{reqs}",')
        lines.append(f'            "{expected}",')
        lines.append("        )")
        lines.append("    )")
    lines.append("    return cases^")
    lines.append("")
    OUT.write_text("\n".join(lines), encoding="utf-8")
    print(f"wrote {OUT} with {len(CASES)} cases")


if __name__ == "__main__":
    main()
