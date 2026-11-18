#!/usr/bin/env python3
"""Generate the W2.2 colour test data for tui (task W2.2, spec 01 §4.1-§4.3).

Source of truth: the lipgloss goldens committed under
`tests/goldens/lipgloss/` (color/ and blend/, see tests/goldens/README.md;
generated from the pinned upstream Go libraries, decision D16). This script
transcribes them into `tests/w22_color_data.mojo` as plain Mojo structs so
`tests/test_w22_color.mojo` can assert against them without a JSON parser.

Regenerate in place (then reformat, since the formatter reflows the long
append lines):
    python3 tools/color/gen_goldens.py && pixi run format

Never hand-write a golden: if a scenario is missing, extend the generator in
SanhedrinTech/bristol-ventures (goldens/gen/cmd/lipgloss) instead.
"""

from __future__ import annotations

import json
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parent.parent
GOLDENS = REPO / "tests" / "goldens" / "lipgloss"
OUT = REPO / "tests" / "w22_color_data.mojo"

KIND = {
    "NoColor": 0,
    "BasicColor": 1,
    "IndexedColor": 2,
    "RGBA": 3,
    "RGBColor": 3,
    "colorful.Color": 3,
}
PROFILE = {
    "notty": 0,
    "ascii": 1,
    "ansi": 2,
    "ansi256": 3,
    "truecolor": 4,
    "unknown": 5,
}


def moj(s: str) -> str:
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'


def f64(v) -> str:
    f = float(v)
    if f == int(f):
        return f"{int(f)}.0"
    return repr(f)


def expect_from_color(c: dict | None) -> tuple[str, dict]:
    """Returns (ctor-args-tail, info) for ColorExpect from a golden colorJSON."""
    if c is None:
        return "True, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535", {}
    t = c["type"]
    kind = KIND[t]
    index = c.get("index", 0)
    if "fields" in c:
        fields = c["fields"]
    elif kind == 3:
        # colorful.Color results carry no raw fields; take them from the hex.
        h = c["hex"].lstrip("#")
        fields = [int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255]
    else:
        fields = [0, 0, 0, 255]
    r16, g16, b16, a16 = c["rgba16"]
    return (
        f"False, {kind}, {index}, {fields[0]}, {fields[1]}, {fields[2]}, {fields[3]},"
        f" {r16}, {g16}, {b16}, {a16}"
    ), {"type": t}


def input_from_color(c: dict | None) -> str:
    """ColorInput ctor args for a golden colorJSON input."""
    if c is None:
        return "0, '', 0, 0, 0, 0"
    t = c["type"]
    if t in ("RGBA", "RGBColor"):
        f = c.get("fields") or [0, 0, 0, 255]
        return f"2, '', {f[0]}, {f[1]}, {f[2]}, {f[3]}"
    if t in ("BasicColor", "IndexedColor"):
        return f"1, '{c['index']}', 0, 0, 0, 0"
    if t == "NoColor":
        return "3, '', 0, 0, 0, 0"
    raise ValueError(f"unknown golden color type {t}")


def load(name: str):
    return json.loads((GOLDENS / name).read_text(encoding="utf-8"))


def gen() -> str:
    parse = load("color/parse.json")
    consts = load("color/constants.json")
    palette = load("color/palette256.json")
    rgbc = load("color/rgbcolor.json")
    alpha = load("color/alpha.json")
    darken = load("color/darken.json")
    lighten = load("color/lighten.json")
    comp = load("color/complementary.json")
    isdark = load("color/is_dark.json")
    lightdark = load("color/light_dark.json")
    complete = load("color/complete.json")
    b1 = load("blend/blend1d.json")
    b2 = load("blend/blend2d.json")

    lines: list[str] = []
    w = lines.append

    w('"""GENERATED FILE — do not edit by hand.')
    w("")
    w("Test data for tests/test_w22_color.mojo (task W2.2, spec 01")
    w("§4.1-§4.3). Source of truth: tests/goldens/lipgloss/color/*.json and")
    w("blend/*.json, transcribed verbatim (values only). Regenerate with")
    w("`python3 tools/color/gen_goldens.py`.")
    w('"""')
    w("")
    w("from std.collections import List")
    w("")
    w("# ColorInput tags: 0 = Go nil colour, 1 = parse this string with")
    w("# tui.style.color.color(), 2 = straight Color.rgba(r,g,b,a) fields,")
    w("# 3 = Color.none() (Go NoColor{}).")
    w("comptime IN_NIL = 0")
    w("comptime IN_STR = 1")
    w("comptime IN_RGBA = 2")
    w("comptime IN_NONE = 3")
    w("")
    w("")
    w("struct ColorInput(Copyable, Movable, ImplicitlyCopyable):")
    w("    var tag: Int")
    w("    var text: String")
    w("    var r: Int")
    w("    var g: Int")
    w("    var b: Int")
    w("    var a: Int")
    w("")
    w(
        "    def __init__(out self, tag: Int, text: String, r: Int, g: Int, b: Int, a: Int):",
    )
    w("        self.tag = tag")
    w("        self.text = text")
    w("        self.r = r")
    w("        self.g = g")
    w("        self.b = b")
    w("        self.a = a")
    w("")
    w("")
    w("# ColorExpect: the observable shape of one colour. `is_nil` is Go's nil")
    w("# colour (Optional None); otherwise kind 0 none / 1 basic / 2 indexed /")
    w("# 3 rgb, `index`, straight rgb fields, and the golden rgba16 quad.")
    w("struct ColorExpect(Copyable, Movable, ImplicitlyCopyable):")
    w("    var is_nil: Bool")
    w("    var kind: Int")
    w("    var index: Int")
    w("    var r: Int")
    w("    var g: Int")
    w("    var b: Int")
    w("    var a: Int")
    w("    var r16: Int")
    w("    var g16: Int")
    w("    var b16: Int")
    w("    var a16: Int")
    w("")
    w("    def __init__(")
    w("        out self,")
    w("        is_nil: Bool,")
    w("        kind: Int,")
    w("        index: Int,")
    w("        r: Int,")
    w("        g: Int,")
    w("        b: Int,")
    w("        a: Int,")
    w("        r16: Int,")
    w("        g16: Int,")
    w("        b16: Int,")
    w("        a16: Int,")
    w("    ):")
    w("        self.is_nil = is_nil")
    w("        self.kind = kind")
    w("        self.index = index")
    w("        self.r = r")
    w("        self.g = g")
    w("        self.b = b")
    w("        self.a = a")
    w("        self.r16 = r16")
    w("        self.g16 = g16")
    w("        self.b16 = b16")
    w("        self.a16 = a16")
    w("")
    w("")
    w("struct ParseCase(Copyable, Movable, ImplicitlyCopyable):")
    w("    var text: String")
    w("    var expect: ColorExpect")
    w("")
    w("    def __init__(out self, text: String, expect: ColorExpect):")
    w("        self.text = text")
    w("        self.expect = expect")
    w("")
    w("")
    w("struct NamedCase(Copyable, Movable, ImplicitlyCopyable):")
    w("    var name: String")
    w("    var expect: ColorExpect")
    w("")
    w("    def __init__(out self, name: String, expect: ColorExpect):")
    w("        self.name = name")
    w("        self.expect = expect")
    w("")
    w("")
    w("struct PaletteCase(Copyable, Movable, ImplicitlyCopyable):")
    w("    var index: Int")
    w("    var expect: ColorExpect")
    w("")
    w("    def __init__(out self, index: Int, expect: ColorExpect):")
    w("        self.index = index")
    w("        self.expect = expect")
    w("")
    w("")
    w("struct RgbColorCase(Copyable, Movable, ImplicitlyCopyable):")
    w("    var r: Int")
    w("    var g: Int")
    w("    var b: Int")
    w("    var expect: ColorExpect")
    w("")
    w("    def __init__(out self, r: Int, g: Int, b: Int, expect: ColorExpect):")
    w("        self.r = r")
    w("        self.g = g")
    w("        self.b = b")
    w("        self.expect = expect")
    w("")
    w("")
    w("struct UtilCase(Copyable, Movable, ImplicitlyCopyable):")
    w("    var input: ColorInput")
    w("    var param: Float64")
    w("    var expect: ColorExpect")
    w("")
    w(
        "    def __init__(out self, input: ColorInput, param: Float64, expect: ColorExpect):",
    )
    w("        self.input = input")
    w("        self.param = param")
    w("        self.expect = expect")
    w("")
    w("")
    w("struct IsDarkCase(Copyable, Movable, ImplicitlyCopyable):")
    w("    var text: String")
    w("    var dark: Bool")
    w("")
    w("    def __init__(out self, text: String, dark: Bool):")
    w("        self.text = text")
    w("        self.dark = dark")
    w("")
    w("")
    w("struct LightDarkCase(Copyable, Movable, ImplicitlyCopyable):")
    w("    var is_dark: Bool")
    w("    var expect: ColorExpect")
    w("")
    w("    def __init__(out self, is_dark: Bool, expect: ColorExpect):")
    w("        self.is_dark = is_dark")
    w("        self.expect = expect")
    w("")
    w("")
    w("struct CompleteCase(Copyable, Movable, ImplicitlyCopyable):")
    w("    var profile: Int")
    w("    var expect: ColorExpect")
    w("")
    w("    def __init__(out self, profile: Int, expect: ColorExpect):")
    w("        self.profile = profile")
    w("        self.expect = expect")
    w("")
    w("")
    w("struct BlendStop(Copyable, Movable, ImplicitlyCopyable):")
    w("    var tag: Int")
    w("    var text: String")
    w("    var r: Int")
    w("    var g: Int")
    w("    var b: Int")
    w("    var a: Int")
    w("")
    w(
        "    def __init__(out self, tag: Int, text: String, r: Int, g: Int, b: Int, a: Int):",
    )
    w("        self.tag = tag")
    w("        self.text = text")
    w("        self.r = r")
    w("        self.g = g")
    w("        self.b = b")
    w("        self.a = a")
    w("")
    w("")
    w("struct BlendCell(Copyable, Movable, ImplicitlyCopyable):")
    w("    var is_nil: Bool")
    w("    var r: Int")
    w("    var g: Int")
    w("    var b: Int")
    w("")
    w("    def __init__(out self, is_nil: Bool, r: Int, g: Int, b: Int):")
    w("        self.is_nil = is_nil")
    w("        self.r = r")
    w("        self.g = g")
    w("        self.b = b")
    w("")
    w("")
    w("struct Blend1Case:")
    w("    var steps: Int")
    w("    var stops: List[BlendStop]")
    w("    var expect_nil: Bool")
    w("    var expect: List[BlendCell]")
    w("")
    w("    def __init__(")
    w("        out self,")
    w("        steps: Int,")
    w("        var stops: List[BlendStop],")
    w("        expect_nil: Bool,")
    w("        var expect: List[BlendCell],")
    w("    ):")
    w("        self.steps = steps")
    w("        self.stops = stops^")
    w("        self.expect_nil = expect_nil")
    w("        self.expect = expect^")
    w("")
    w("")
    w("struct Blend2Case:")
    w("    var width: Int")
    w("    var height: Int")
    w("    var angle: Float64")
    w("    var stops: List[BlendStop]")
    w("    var expect_nil: Bool")
    w("    var expect: List[BlendCell]")
    w("")
    w("    def __init__(")
    w("        out self,")
    w("        width: Int,")
    w("        height: Int,")
    w("        angle: Float64,")
    w("        var stops: List[BlendStop],")
    w("        expect_nil: Bool,")
    w("        var expect: List[BlendCell],")
    w("    ):")
    w("        self.width = width")
    w("        self.height = height")
    w("        self.angle = angle")
    w("        self.stops = stops^")
    w("        self.expect_nil = expect_nil")
    w("        self.expect = expect^")

    def stops_of(stop_list: list[str]) -> str:
        parts = []
        for s in stop_list:
            if s == "nil":
                parts.append("BlendStop(0, '', 0, 0, 0, 0)")
            elif s == "#FF000000":
                # Go color.RGBA{R:255, A:0}: transparent red, straight fields.
                parts.append("BlendStop(2, '', 255, 0, 0, 0)")
            else:
                parts.append(f"BlendStop(1, {moj(s)}, 0, 0, 0, 0)")
        inner = ", ".join(parts)
        return f"List[BlendStop]([{inner}])" if inner else "List[BlendStop]()"

    def cells_of(result: list[str] | None) -> tuple[bool, str]:
        if result is None:
            return True, "List[BlendCell]()"
        parts = []
        for s in result:
            if s == "nil":
                parts.append("BlendCell(True, 0, 0, 0)")
            else:
                h = s.lstrip("#")
                parts.append(
                    f"BlendCell(False, {int(h[0:2], 16)}, {int(h[2:4], 16)}, {int(h[4:6], 16)})",
                )
        inner = ", ".join(parts)
        return False, f"List[BlendCell]([{inner}])" if inner else "List[BlendCell]()"

    # -- color/parse.json (STY-001..STY-007)
    w("")
    w("")
    w("def parse_cases() raises -> List[ParseCase]:")
    w("    var cases = List[ParseCase]()")
    for e in parse:
        args, _ = expect_from_color(e["color"])
        w(f"    cases.append(ParseCase({moj(e['input'])}, ColorExpect({args})))")
    w("    return cases^")
    w("")
    w("")
    w("def constants_cases() raises -> List[NamedCase]:")
    w("    var cases = List[NamedCase]()")
    for i, e in enumerate(consts):
        args, _ = expect_from_color(e["color"])
        # index 0..15 = the basic constant, 16 = NoColor{}
        w(f"    cases.append(NamedCase({moj(e['name'])}, ColorExpect({args})))")
    w("    return cases^")
    w("")
    w("")
    w("def palette_cases() raises -> List[PaletteCase]:")
    w("    var cases = List[PaletteCase]()")
    for e in palette:
        args, _ = expect_from_color(e["color"])
        w(f"    cases.append(PaletteCase({int(e['name'])}, ColorExpect({args})))")
    w("    return cases^")
    w("")
    w("")
    w("def rgbcolor_cases() raises -> List[RgbColorCase]:")
    w("    var cases = List[RgbColorCase]()")
    for e in rgbc:
        args, _ = expect_from_color(e["color"])
        f = e["color"]["fields"]
        w(
            f"    cases.append(RgbColorCase({f[0]}, {f[1]}, {f[2]}, ColorExpect({args})))",
        )
    w("    return cases^")

    for fn, data in (
        ("alpha_cases", alpha),
        ("darken_cases", darken),
        ("lighten_cases", lighten),
    ):
        w("")
        w("")
        w(f"def {fn}() raises -> List[UtilCase]:")
        w("    var cases = List[UtilCase]()")
        for e in data:
            inp = input_from_color(e["input"])
            args, _ = expect_from_color(e["result"])
            w(
                f"    cases.append(UtilCase(ColorInput({inp}), {f64(e['param'])},"
                f" ColorExpect({args})))",
            )
        w("    return cases^")

    w("")
    w("")
    w("def complementary_cases() raises -> List[UtilCase]:")
    w("    var cases = List[UtilCase]()")
    for e in comp:
        inp = input_from_color(e["input"])
        args, _ = expect_from_color(e["result"])
        w(f"    cases.append(UtilCase(ColorInput({inp}), 0.0, ColorExpect({args})))")
    w("    return cases^")
    w("")
    w("")
    w("def is_dark_cases() raises -> List[IsDarkCase]:")
    w("    var cases = List[IsDarkCase]()")
    for e in isdark:
        w(f"    cases.append(IsDarkCase({moj(e['input'])}, {str(e['dark'])}))")
    w("    return cases^")
    w("")
    w("")
    w("def light_dark_cases() raises -> List[LightDarkCase]:")
    w("    var cases = List[LightDarkCase]()")
    for e in lightdark:
        args, _ = expect_from_color(e["result"])
        w(f"    cases.append(LightDarkCase({str(e['is_dark'])}, ColorExpect({args})))")
    w("    return cases^")
    w("")
    w("")
    w("def complete_cases() raises -> List[CompleteCase]:")
    w("    var cases = List[CompleteCase]()")
    for e in complete:
        args, _ = expect_from_color(e["result"])
        w(
            f"    cases.append(CompleteCase({PROFILE[e['profile']]}, ColorExpect({args})))",
        )
    w("    return cases^")
    w("")
    w("")
    w("def blend1d_cases() raises -> List[Blend1Case]:")
    w("    var cases = List[Blend1Case]()")
    for e in b1:
        expect_nil, cells = cells_of(e["result"])
        w(
            f"    cases.append(Blend1Case({e['steps']}, {stops_of(e['stops'])},"
            f" {str(expect_nil)}, {cells}))",
        )
    w("    return cases^")
    w("")
    w("")
    w("def blend2d_cases() raises -> List[Blend2Case]:")
    w("    var cases = List[Blend2Case]()")
    for e in b2:
        expect_nil, cells = cells_of(e["result"])
        w(
            f"    cases.append(Blend2Case({e['width']}, {e['height']}, {f64(e['angle'])},"
            f" {stops_of(e['stops'])}, {str(expect_nil)}, {cells}))",
        )
    w("    return cases^")
    w("")

    return "\n".join(lines)


def main() -> int:
    text = gen()
    OUT.write_text(text, encoding="utf-8")
    print(f"wrote {OUT} ({len(text.splitlines())} lines)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
