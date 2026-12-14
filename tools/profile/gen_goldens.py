#!/usr/bin/env python3
"""Generate the W2.3 profile/writer test data for tui (task W2.3, spec 01
§4.5).

Source of truth: the lipgloss goldens committed under
`tests/goldens/lipgloss/` (profile/convert.json, profile/writer/*.golden;
see tests/goldens/README.md; generated from the pinned upstream Go
libraries, decision D16). This script transcribes them into
`tests/w23_profile_data.mojo` as plain Mojo structs so
`tests/test_w23_profile.mojo` can assert against them without a JSON
parser.

The writer goldens pin `colorprofile.Writer.Write` for one input string
per scenario; under the TrueColor profile the writer passes bytes through
unchanged, so each scenario's `.truecolor.golden` *is* the input, and the
other four profiles are the expected outputs.

The env-detection table is the unix half of upstream colorprofile
`env_test.go` (TestEnvColorProfile), which pins `Env()` per environment.

Regenerate in place (then reformat, since the formatter reflows the long
append lines):
    python3 tools/profile/gen_goldens.py && pixi run format

Never hand-write a golden: if a scenario is missing, extend the generator
in SanhedrinTech/bristol-ventures (goldens/gen/cmd/lipgloss) instead.
"""

from __future__ import annotations

import json
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parent.parent
GOLDENS = REPO / "tests" / "goldens" / "lipgloss"
OUT = REPO / "tests" / "w23_profile_data.mojo"

PROFILE_ORDER = ["notty", "ascii", "ansi", "ansi256", "truecolor"]

KIND = {
    "NoColor": 0,
    "BasicColor": 1,
    "IndexedColor": 2,
    "RGBA": 3,
    "RGBColor": 3,
    "colorful.Color": 3,
}


def moj(s: str) -> str:
    """Escape a raw string (bytes as UTF-8) into a Mojo string literal."""
    out = []
    for ch in s:
        o = ord(ch)
        if ch == "\\":
            out.append("\\\\")
        elif ch == '"':
            out.append('\\"')
        elif ch == "\n":
            out.append("\\n")
        elif ch == "\r":
            out.append("\\r")
        elif ch == "\t":
            out.append("\\t")
        elif o < 0x20 or o == 0x7F:
            out.append(f"\\x{o:02x}")
        else:
            out.append(ch)
    return '"' + "".join(out) + '"'


def expect_from_color(c: dict | None) -> str:
    """ColorExpect ctor args for a golden color JSON entry (or nil)."""
    if c is None:
        return "True, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535"
    kind = KIND[c["type"]]
    index = c.get("index", 0)
    if "fields" in c:
        fields = c["fields"]
    elif kind == 3:
        h = c["hex"].lstrip("#")
        fields = [int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255]
    else:
        fields = [0, 0, 0, 255]
    r16, g16, b16, a16 = c["rgba16"]
    return (
        f"False, {kind}, {index}, {fields[0]}, {fields[1]}, {fields[2]},"
        f" {fields[3]}, {r16}, {g16}, {b16}, {a16}"
    )


# Upstream colorprofile env_test.go TestEnvColorProfile, unix expectations.
ENV_CASES = [
    ("empty", [], 0),
    ("no tty", ["TERM=dumb"], 0),
    ("dumb term, truecolor, not forced", ["TERM=dumb", "COLORTERM=truecolor"], 0),
    (
        "dumb term, truecolor, forced",
        ["TERM=dumb", "COLORTERM=truecolor", "CLICOLOR_FORCE=1"],
        4,
    ),
    ("dumb term, CLICOLOR_FORCE=1", ["TERM=dumb", "CLICOLOR_FORCE=1"], 2),
    ("dumb term, CLICOLOR=1", ["TERM=dumb", "CLICOLOR=1"], 0),
    ("xterm-256color", ["TERM=xterm-256color"], 3),
    ("xterm-256color, CLICOLOR=1", ["TERM=xterm-256color", "CLICOLOR=1"], 3),
    ("xterm-256color, COLORTERM=yes", ["TERM=xterm-256color", "COLORTERM=yes"], 4),
    ("xterm-256color, NO_COLOR=1", ["TERM=xterm-256color", "NO_COLOR=1"], 1),
    ("xterm", ["TERM=xterm"], 2),
    ("xterm, NO_COLOR=1", ["TERM=xterm", "NO_COLOR=1"], 1),
    ("xterm, CLICOLOR=1", ["TERM=xterm", "CLICOLOR=1"], 2),
    ("xterm, CLICOLOR_FORCE=1", ["TERM=xterm", "CLICOLOR_FORCE=1"], 2),
    ("xterm-16color", ["TERM=xterm-16color"], 2),
    ("xterm-color", ["TERM=xterm-color"], 2),
    (
        "xterm-256color, NO_COLOR=1, CLICOLOR_FORCE=1",
        ["TERM=xterm-256color", "NO_COLOR=1", "CLICOLOR_FORCE=1"],
        1,
    ),
    ("Windows Terminal bash.exe", ["TERM=xterm-256color", "WT_SESSION=1"], 4),
    ("screen default", ["TERM=screen"], 3),
    ("screen colorterm", ["TERM=screen", "COLORTERM=truecolor"], 3),
    ("tmux colorterm", ["TERM=tmux", "COLORTERM=truecolor"], 3),
    ("tmux 256color", ["TERM=tmux-256color"], 3),
    ("ignore COLORTERM when no TERM is defined", ["COLORTERM=truecolor"], 0),
    ("direct color xterm terminal", ["TERM=xterm-direct"], 4),
]

# Extra unit expectations for XParseColor (x/ansi util.go behaviour that
# the background reply path relies on; no golden file covers it directly).
XPARSE_CASES = [
    ("#000000", 3, 0, 0, 0, 255),
    ("#FFFFFF", 3, 255, 255, 255, 255),
    ("#abc", 3, 170, 187, 204, 255),
    ("#A0B", 3, 170, 0, 187, 255),
    ("#f00f00", 3, 240, 15, 0, 255),
    ("rgb:0000/0000/0000", 3, 0, 0, 0, 255),
    ("rgb:FFFF/0000/0000", 3, 255, 0, 0, 255),
    ("rgb:CACA/CACA/CACA", 3, 202, 202, 202, 255),
    ("rgb:00FF/00FF/00FF", 3, 255, 255, 255, 255),
    ("rgba:FFFF/FFFF/FFFF/8080", 3, 255, 255, 255, 128),
    ("rgba:1234/5678/9ABC/DEF0", 3, 18, 86, 154, 222),
]


def gen() -> str:
    convert = json.loads((GOLDENS / "profile" / "convert.json").read_text())
    writer_dir = GOLDENS / "profile" / "writer"

    lines: list[str] = []
    w = lines.append

    w('"""GENERATED FILE — do not edit by hand.')
    w("")
    w("Test data for tests/test_w23_profile.mojo (task W2.3, spec 01 §4.5).")
    w("Source of truth: tests/goldens/lipgloss/profile/convert.json and")
    w("profile/writer/*.golden (the .truecolor.golden of each scenario is")
    w("the writer input; TrueColor passes bytes through unchanged), plus")
    w("the unix half of upstream colorprofile env_test.go. Regenerate with")
    w("`python3 tools/profile/gen_goldens.py`.")
    w('"""')
    w("")
    w("from std.collections import List")
    w("")
    w("# Kinds mirror tui.style.color: 0 none / 1 basic / 2 indexed / 3 rgb.")
    w("comptime CK_NONE = 0")
    w("comptime CK_BASIC = 1")
    w("comptime CK_INDEXED = 2")
    w("comptime CK_RGB = 3")
    w("")
    w("# Profile values mirror tui.style.color: NoTTY 0 / Ascii 1 / ANSI 2 /")
    w("# ANSI256 3 / TrueColor 4.")
    w("")
    w("")
    w("struct ColorExpect(Copyable, ImplicitlyCopyable, Movable):")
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
    w("struct ConvertCase:")
    w("    var input: String")
    w("    var expect: List[ColorExpect]")
    w("")
    w("    def __init__(out self, input: String, var expect: List[ColorExpect]):")
    w("        self.input = input")
    w("        self.expect = expect^")
    w("")
    w("")
    w("struct WriterCase:")
    w("    var name: String")
    w("    var input: String")
    w("    var expect: List[String]")
    w("")
    w(
        "    def __init__(out self, name: String, input: String, var expect: List[String]):",
    )
    w("        self.name = name")
    w("        self.input = input")
    w("        self.expect = expect^")
    w("")
    w("")
    w("struct EnvCase(Copyable, ImplicitlyCopyable, Movable):")
    w("    var name: String")
    w("    var env_text: String")
    w("    var expect: Int")
    w("")
    w("    def __init__(out self, name: String, env_text: String, expect: Int):")
    w("        self.name = name")
    w("        self.env_text = env_text")
    w("        self.expect = expect")
    w("")
    w("")
    w("struct XParseCase(Copyable, ImplicitlyCopyable, Movable):")
    w("    var text: String")
    w("    var kind: Int")
    w("    var r: Int")
    w("    var g: Int")
    w("    var b: Int")
    w("    var a: Int")
    w("")
    w(
        "    def __init__(out self, text: String, kind: Int, r: Int, g: Int, b: Int, a: Int):",
    )
    w("        self.text = text")
    w("        self.kind = kind")
    w("        self.r = r")
    w("        self.g = g")
    w("        self.b = b")
    w("        self.a = a")
    w("")

    # --- convert.json -----------------------------------------------------
    # The input column is reconstructed as the lipgloss.Color string the
    # generator parsed: the recorded hex for RGBA inputs, the palette
    # index as a decimal string for basic/indexed inputs (STY-004
    # classification), so the test goes through tui.style.color.color().
    w("")
    w("")
    w("def convert_cases() -> List[ConvertCase]:")
    w("    var out = List[ConvertCase](capacity=%d)" % len(convert))
    for k, row in enumerate(convert):
        inp = row["input"]
        if inp["type"] in ("BasicColor", "IndexedColor"):
            text = str(inp["index"])
        else:
            text = inp["hex"]
        expects = [expect_from_color(row["results"][p]) for p in PROFILE_ORDER]
        var = f"e{k}"
        w(f"    var {var} = List[ColorExpect](capacity=5)")
        for e in expects:
            w(f"    {var}.append(ColorExpect({e}))")
        w(f"    out.append(ConvertCase(input={moj(text)}, expect={var}^))")
    w("    return out^")
    w("")

    # --- writer goldens ---------------------------------------------------
    scenarios = sorted(
        {
            p.name[: -len(".truecolor.golden")]
            for p in writer_dir.glob("*.truecolor.golden")
        },
    )
    w("")
    w("")
    w("def writer_cases() -> List[WriterCase]:")
    w("    var out = List[WriterCase](capacity=%d)" % len(scenarios))
    for k, sc in enumerate(scenarios):
        inp = (writer_dir / f"{sc}.truecolor.golden").read_bytes().decode("utf-8")
        expects = [
            moj((writer_dir / f"{sc}.{p}.golden").read_bytes().decode("utf-8"))
            for p in PROFILE_ORDER
        ]
        var = f"w{k}"
        w(f"    var {var} = List[String](capacity=5)")
        for e in expects:
            w(f"    {var}.append({e})")
        w(
            f"    out.append(WriterCase(name={moj(sc)}, input={moj(inp)}, expect={var}^))",
        )
    w("    return out^")
    w("")

    # --- env table --------------------------------------------------------
    w("")
    w("")
    w("def env_cases() -> List[EnvCase]:")
    w("    var out = List[EnvCase](capacity=%d)" % len(ENV_CASES))
    for name, env, expect in ENV_CASES:
        joined = moj("\n".join(env))
        w(
            "    out.append(EnvCase(name=%s, env_text=%s, expect=%d))"
            % (moj(name), joined, expect),
        )
    w("    return out^")
    w("")

    # --- xparse unit table ------------------------------------------------
    w("")
    w("")
    w("def xparse_cases() -> List[XParseCase]:")
    w("    var out = List[XParseCase](capacity=%d)" % len(XPARSE_CASES))
    for text, kind, r, g, b, a in XPARSE_CASES:
        w(
            "    out.append(XParseCase(text=%s, kind=%d, r=%d, g=%d, b=%d, a=%d))"
            % (moj(text), kind, r, g, b, a),
        )
    w("    return out^")
    w("")

    return "\n".join(lines)


def main() -> None:
    OUT.write_text(gen() + "\n", encoding="utf-8")
    print(f"wrote {OUT} ({OUT.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
