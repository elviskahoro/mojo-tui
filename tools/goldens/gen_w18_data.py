#!/usr/bin/env python3
"""Generate the W1.8 golden data module for tui (task W1.8, 00 §4.11-§4.13).

Reads the ultraviolet goldens checked in under tests/goldens/ultraviolet/
(generated upstream from the pinned Go sources; see tests/goldens/README.md)
and emits tests/w18_golden_data.mojo: one plain-Mojo data module the W1.8
test files assert against, byte for byte.

Consumed goldens (requirement IDs in MANIFEST.tsv):
  cell/style_string.json      TERM-110, TERM-111
  cell/style_diff.json        TERM-111
  cell/convert_style.json     TERM-112
  cell/new_cell.json          TERM-106, TERM-107, TERM-114, TERM-115
  cell/equality.json          TERM-106, TERM-108
  width/string_width.json     TERM-114, TERM-115
  buffer/operations.json      TERM-116..TERM-124
  buffer/render_buffer_touched.json  TERM-125
  buffer/windows.json         TERM-126
  buffer/trim_space.json      TERM-127
  styled/draw.json            TERM-128..TERM-131, TERM-114

Usage: python3 tools/goldens/gen_w18_data.py
"""

import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
GOLD = os.path.join(ROOT, "tests", "goldens", "ultraviolet")
OUT = os.path.join(ROOT, "tests", "w18_golden_data.mojo")

PROFILES = ["TrueColor", "ANSI256", "ANSI", "Ascii", "NoTTY"]


# --- xterm palette (x/ansi ansiHex), used to decode golden colours back to
# --- palette indices.


def _palette():
    pal = [
        (0x00, 0x00, 0x00), (0x80, 0x00, 0x00), (0x00, 0x80, 0x00),
        (0x80, 0x80, 0x00), (0x00, 0x00, 0x80), (0x80, 0x00, 0x80),
        (0x00, 0x80, 0x80), (0xC0, 0xC0, 0xC0), (0x80, 0x80, 0x80),
        (0xFF, 0x00, 0x00), (0x00, 0xFF, 0x00), (0xFF, 0xFF, 0x00),
        (0x00, 0x00, 0xFF), (0xFF, 0x00, 0xFF), (0x00, 0xFF, 0xFF),
        (0xFF, 0xFF, 0xFF),
    ]
    cube = (0x00, 0x5F, 0x87, 0xAF, 0xD7, 0xFF)
    for r in range(6):
        for g in range(6):
            for b in range(6):
                pal.append((cube[r], cube[g], cube[b]))
    for i in range(24):
        grey = 8 + 10 * i
        pal.append((grey, grey, grey))
    return pal


PALETTE = _palette()


# --- JSON decoding


def _sgr_tokens(sgr):
    body = sgr[2:-1] if sgr.startswith("\x1b[") else sgr
    return [t for t in body.split(";") if t and ":" not in t]


def decode_color(cj, sgr, layer):
    """golden colour JSON -> (kind, a, b, c, d); kind -1 = none.

    The palette-index decode is ambiguous (#ff0000 is both index 9 and 196),
    so the expected SGR string — which pins the exact code — is consulted
    first for basic/indexed colours; the rgba hex is used for rgb/rgba.
    """
    if cj is None:
        return (-1, 0, 0, 0, 0)
    go_type = cj["go_type"]
    rgba = cj["rgba"]
    assert rgba.startswith("#") and len(rgba) == 9, rgba
    r = int(rgba[1:3], 16)
    g = int(rgba[3:5], 16)
    b = int(rgba[5:7], 16)
    a = int(rgba[7:9], 16)
    tokens = _sgr_tokens(sgr)
    base = {0: "38", 1: "48", 2: "58"}[layer]
    for i, t in enumerate(tokens):
        if t == base and i + 2 < len(tokens) and tokens[i + 1] == "5":
            if go_type == "ansi.IndexedColor":
                return (1, int(tokens[i + 2]), 0, 0, 0)
        if t == base and i + 4 < len(tokens) and tokens[i + 1] == "2":
            # 38;2;r;g;b (rgb or premultiplied rgba with a=0xff)
            if go_type == "color.RGBA" and a != 0xFF:
                return (3, r, g, b, a)
            return (2, int(tokens[i + 2]), int(tokens[i + 3]), int(tokens[i + 4]), 0)
        if layer == 0 and t.isdigit() and 30 <= int(t) <= 37:
            return (0, int(t) - 30, 0, 0, 0)
        if layer == 0 and t.isdigit() and 90 <= int(t) <= 97:
            return (0, int(t) - 90 + 8, 0, 0, 0)
        if layer == 1 and t.isdigit() and 40 <= int(t) <= 47:
            return (0, int(t) - 40, 0, 0, 0)
        if layer == 1 and t.isdigit() and 100 <= int(t) <= 107:
            return (0, int(t) - 100 + 8, 0, 0, 0)
    # No SGR pin (e.g. style rendered as reset): fall back to the palette.
    if go_type == "ansi.BasicColor":
        for i in range(16):
            if PALETTE[i] == (r, g, b):
                return (0, i, 0, 0, 0)
        raise ValueError(f"basic colour not in palette: {cj}")
    if go_type == "ansi.IndexedColor":
        for i in list(range(16)) + list(range(16, 256)):
            if PALETTE[i] == (r, g, b):
                return (1, i, 0, 0, 0)
        raise ValueError(f"indexed colour not in palette: {cj}")
    if go_type == "ansi.RGBColor":
        return (2, r, g, b, 0)
    if go_type == "color.RGBA":
        return (3, r, g, b, a)
    raise ValueError(f"unknown go_type: {cj}")


def decode_style(sj):
    """golden style JSON (or null) -> dict for W18Style."""
    if sj is None:
        return {
            "is_zero": True, "attrs": 0, "underline": 0,
            "fg": (-1, 0, 0, 0, 0), "bg": (-1, 0, 0, 0, 0),
            "ul": (-1, 0, 0, 0, 0), "sgr": "\x1b[m",
        }
    sgr = sj["sgr"]
    return {
        "is_zero": False,
        "attrs": sj.get("attrs", 0),
        "underline": sj.get("underline", 0),
        "fg": decode_color(sj.get("fg"), sgr, 0),
        "bg": decode_color(sj.get("bg"), sgr, 1),
        "ul": decode_color(sj.get("ul_color"), sgr, 2),
        "sgr": sgr,
    }


def decode_cell(cj):
    """golden cell JSON -> dict for W18Cell."""
    if cj is None:
        return None
    if isinstance(cj, list):
        return {
            "content": cj[0], "width": cj[1], "style": decode_style(None),
            "link_url": "", "link_params": "",
        }
    link = cj.get("link")
    return {
        "content": cj["c"], "width": cj["w"],
        "style": decode_style(cj.get("style")),
        "link_url": link["url"] if link else "",
        "link_params": link["params"] if link else "",
    }


# --- Mojo emission helpers


def esc(s):
    """Escape a python string as a double-quoted Mojo literal."""
    out = []
    for ch in s:
        if ch == '"':
            out.append('\\"')
        elif ch == "\\":
            out.append("\\\\")
        elif ch == "\x1b":
            out.append("\\x1b")
        elif ch == "\n":
            out.append("\\n")
        elif ch == "\r":
            out.append("\\r")
        elif ch == "\t":
            out.append("\\t")
        elif ord(ch) < 0x20:
            out.append("\\x%02x" % ord(ch))
        else:
            out.append(ch)
    return '"' + "".join(out) + '"'


def color_ctor(t):
    return f"W18Color({t[0]}, {t[1]}, {t[2]}, {t[3]}, {t[4]})"


def style_ctor(sd):
    return (
        f"W18Style({sd['is_zero']}, {sd['attrs']}, {sd['underline']}, "
        f"{color_ctor(sd['fg'])}, {color_ctor(sd['bg'])}, {color_ctor(sd['ul'])}, "
        f"{esc(sd['sgr'])})"
    )


def cell_ctor(cd):
    return (
        f"W18Cell({esc(cd['content'])}, {cd['width']}, {style_ctor(cd['style'])}, "
        f"{esc(cd['link_url'])}, {esc(cd['link_params'])})"
    )


def str_lit_list(vals):
    return "[" + ", ".join(esc(v) for v in vals) + "]"


_NULL_CELL = {
    "content": "", "width": -1, "style": decode_style(None),
    "link_url": "", "link_params": "",
}


def emit_cell_rows(lines, rows_json, varname):
    """Statements building a List[List[W18Cell]] named `varname`.

    A golden `null` cell (CellAt out of bounds) is encoded as width -1.
    """
    rows = [[(decode_cell(c) if c is not None else _NULL_CELL) for c in row] for row in rows_json]
    lines.append(f"    var {varname} = List[List[W18Cell]]()")
    for i, row in enumerate(rows):
        if row:
            cells = ", ".join(cell_ctor(c) for c in row)
            lines.append(f"    var {varname}_r{i} = List[W18Cell]([{cells}])")
            lines.append(f"    {varname}.append({varname}_r{i}^)")
        else:
            lines.append(f"    {varname}.append(List[W18Cell]())")


def load(rel):
    with open(os.path.join(GOLD, rel)) as f:
        return json.load(f)


def utf8_or_hex(inp):
    """golden input value -> (literal, None) or (None, raw bytes).

    Valid-UTF-8 strings become Mojo literals; the bytesJSON form
    ({"hex": ..., "repr": ...}) becomes a byte list.
    """
    if isinstance(inp, dict):
        hx = bytes.fromhex(inp["hex"])
        return (None, hx)
    try:
        inp.encode("utf-8")
        return (inp, None)
    except UnicodeEncodeError:
        return (None, inp.encode("utf-8", "surrogatepass"))


# --- one emitter per golden file; each appends full statements


def emit_style_cases(lines):
    d = load("cell/style_string.json")
    lines.append("    var cases = List[W18StyleCase]()")
    for c in d["cases"]:
        sd = decode_style(c["style"])
        lines.append(
            f"    cases.append(W18StyleCase({esc(c['name'])}, "
            f"{style_ctor(sd)}, {esc(c['string'])}, {esc(c['styled'])}))"
        )
    lines.append("    return cases^")


def emit_diff_rows(lines):
    d = load("cell/style_diff.json")
    lines.append("    var rows = List[W18DiffRow]()")
    lines.append("    var specials = List[W18DiffSpecial]()")
    for row in d["cases"]:
        if "special" in row:
            lines.append(
                f"    specials.append(W18DiffSpecial({esc(row['special'])}, "
                f"{esc(row['diff'])}))"
            )
        else:
            diffs = "List[String](" + str_lit_list(row["to_diffs"]) + ")"
            lines.append(f"    rows.append(W18DiffRow({esc(row['from'])}, {diffs}))")
    lines.append(
        "    return Tuple[List[W18DiffRow], List[W18DiffSpecial]](rows^, specials^)"
    )


def emit_convert_cases(lines):
    d = load("cell/convert_style.json")
    lines.append("    var cases = List[W18ConvertCase]()")
    lines.append("    var links = List[W18LinkRow]()")
    for c in d["cases"]:
        vals = []
        for p in PROFILES:
            sd = decode_style(c[p]["style"])
            vals.append(f"{sd['is_zero']}, {esc(c[p]['string'])}")
        lines.append(
            f"    cases.append(W18ConvertCase({esc(c['name'])}, "
            + ", ".join(vals) + "))"
        )
    for l in d["links"]:
        lines.append(
            f"    links.append(W18LinkRow({esc(l['profile'])}, "
            f"{esc(l['url'])}, {esc(l['params'])}))"
        )
    lines.append(
        "    return Tuple[List[W18ConvertCase], List[W18LinkRow]](cases^, links^)"
    )


def emit_new_cell(lines):
    d = load("cell/new_cell.json")
    lines.append("    var cases = List[W18NewCellCase]()")
    ec = decode_cell(d["empty_cell"])
    lines.append(f"    var empty = {cell_ctor(ec)}")
    for c in d["cases"]:
        lit, hx = utf8_or_hex(c["input"])
        if hx is not None:
            raise ValueError("new_cell input not valid UTF-8")
        wc = decode_cell(c["wcwidth"]["cell"])
        gr = decode_cell(c["grapheme"]["cell"])
        lines.append(
            f"    cases.append(W18NewCellCase({esc(lit)}, "
            f"{esc(wc['content'])}, {wc['width']}, "
            f"{c['wcwidth']['is_zero']}, {c['wcwidth']['string_width']}, "
            f"{esc(gr['content'])}, {gr['width']}, "
            f"{c['grapheme']['is_zero']}, {c['grapheme']['string_width']}))"
        )
    lines.append("    return Tuple[List[W18NewCellCase], W18Cell](cases^, empty^)")


def emit_equality(lines):
    d = load("cell/equality.json")
    lines.append("    var cases = List[W18EqualityCase]()")
    for c in d["cases"]:
        a = decode_cell(c["a"])
        b = decode_cell(c["b"])
        lines.append(
            f"    cases.append(W18EqualityCase({esc(c['name'])}, "
            f"{cell_ctor(a)}, {cell_ctor(b)}, {c['equal']}, "
            f"{c['a_is_zero']}, {c['b_is_zero']}))"
        )
    lines.append("    return cases^")


def emit_width(lines):
    d = load("width/string_width.json")
    lines.append("    var cases = List[W18WidthCase]()")
    for c in d["cases"]:
        lit, hx = utf8_or_hex(c["input"])
        if hx is not None:
            raise ValueError("string_width input not valid UTF-8")
        lines.append(
            f"    cases.append(W18WidthCase({esc(lit)}, {c['wcwidth']}, "
            f"{c['grapheme']}, {c['styled_wcwidth']}, {c['styled_unicode_width']}))"
        )
    lines.append("    return cases^")


def emit_ops(lines):
    d = load("buffer/operations.json")
    lines.append("    var cases = List[W18OpsCase]()")
    for i, c in enumerate(d["cases"]):
        b = c["buffer"]
        lines.append(f"    var lines_{i} = List[String]({str_lit_list(b['lines'])})")
        lines.append(
            f"    var renders_{i} = List[String]({str_lit_list(b['line_renders'])})"
        )
        emit_cell_rows(lines, b["cells"], f"rows_{i}")
        lines.append(
            f"    cases.append(W18OpsCase({esc(c['name'])}, {b['width']}, "
            f"{b['height']}, lines_{i}^, renders_{i}^, rows_{i}^))"
        )
    lines.append("    return cases^")


def emit_touched(lines):
    d = load("buffer/render_buffer_touched.json")
    lines.append("    var steps = List[W18TouchedStep]()")
    for c in d["cases"]:
        entries = []
        for t in c["touched"]:
            if t is None:
                entries.append("Tuple[Bool, Int, Int](False, 0, 0)")
            else:
                entries.append(f"Tuple[Bool, Int, Int](True, {t[0]}, {t[1]})")
        entries_s = "List[Tuple[Bool, Int, Int]]([" + ", ".join(entries) + "])"
        lines.append(
            f"    steps.append(W18TouchedStep({esc(c['step'])}, "
            f"{c['touched_lines']}, {entries_s}))"
        )
    lines.append("    return steps^")


def emit_windows(lines):
    d = load("buffer/windows.json")
    lines.append("    var steps = List[W18WindowStep]()")
    root = None
    window_grid_json = None
    for c in d["cases"]:
        if c["step"].startswith("root "):
            root = c
        if "window" in c and window_grid_json is None:
            window_grid_json = c["window"]
        if "view_bounds" in c:
            vb = c["view_bounds"]
            fields = [f"True, {vb['x']}, {vb['y']}, {vb['w']}, {vb['h']}"]
        else:
            fields = ["False, 0, 0, 0, 0"]
        if "window_bounds" in c:
            wb = c["window_bounds"]
            fields += [f"True, {wb['x']}, {wb['y']}, {wb['w']}, {wb['h']}"]
        else:
            fields += ["False, 0, 0, 0, 0"]
        if "view_has_parent" in c:
            fields.append(f"True, {c['view_has_parent']}")
        else:
            fields.append("False, False")
        lines.append(
            f"    steps.append(W18WindowStep({esc(c['step'])}, "
            + ", ".join(fields) + "))"
        )
    lines.append("    # root grid after the initial draws")
    emit_cell_rows(lines, root["root"], "root_grid")
    emit_cell_rows(lines, window_grid_json, "window_grid")
    lines.append(
        "    return Tuple[List[W18WindowStep], List[List[W18Cell]], "
        "List[List[W18Cell]]](steps^, root_grid^, window_grid^)"
    )


def emit_trim(lines):
    d = load("buffer/trim_space.json")
    lines.append("    var cases = List[W18TrimCase]()")
    for c in d["cases"]:
        lines.append(
            f"    cases.append(W18TrimCase({esc(c['input'])}, {esc(c['output'])}))"
        )
    lines.append("    return cases^")


def emit_draw(lines):
    d = load("styled/draw.json")
    lines.append("    var cases = List[W18DrawCase]()")
    for i, c in enumerate(d["cases"]):
        lit, hx = utf8_or_hex(c["input"])
        method = 0 if c["method"] == "wcwidth" else 1
        b = c["bounds"]
        if hx is not None:
            hex_list = "List[UInt8]([" + ", ".join(f"UInt8({x})" for x in hx) + "])"
            input_lit = '""'
        else:
            hex_list = "List[UInt8]()"
            input_lit = esc(lit)
        lines.append(
            f"    var renders_{i} = List[String]({str_lit_list(c['line_renders'])})"
        )
        emit_cell_rows(lines, c["cells"], f"rows_{i}")
        lines.append(
            f"    cases.append(W18DrawCase({esc(c['name'])}, {method}, "
            f"{input_lit}, {hex_list}, {c['width']}, {c['height']}, {c['wrap']}, "
            f"rows_{i}^, renders_{i}^, {c['styled_height']}, {b['w']}, {b['h']}))"
        )
    lines.append("    return cases^")


# --- struct definitions for the generated module


STRUCTS = '''from std.collections import List


struct W18Color(Copyable, Movable, ImplicitlyCopyable):
    var kind: Int
    var a: Int
    var b: Int
    var c: Int
    var d: Int

    def __init__(
        out self, kind: Int = -1, a: Int = 0, b: Int = 0, c: Int = 0, d: Int = 0
    ):
        self.kind = kind
        self.a = a
        self.b = b
        self.c = c
        self.d = d


struct W18Style(Copyable, Movable, ImplicitlyCopyable):
    var is_zero: Bool
    var attrs: Int
    var underline: Int
    var fg: W18Color
    var bg: W18Color
    var ul: W18Color
    var sgr: String

    def __init__(
        out self,
        is_zero: Bool,
        attrs: Int,
        underline: Int,
        fg: W18Color,
        bg: W18Color,
        ul: W18Color,
        sgr: String,
    ):
        self.is_zero = is_zero
        self.attrs = attrs
        self.underline = underline
        self.fg = fg
        self.bg = bg
        self.ul = ul
        self.sgr = sgr


struct W18Cell(Copyable, Movable, ImplicitlyCopyable):
    var content: String
    var width: Int
    var style: W18Style
    var link_url: String
    var link_params: String

    def __init__(
        out self,
        content: String,
        width: Int,
        var style: W18Style,
        link_url: String,
        link_params: String,
    ):
        self.content = content
        self.width = width
        self.style = style^
        self.link_url = link_url
        self.link_params = link_params


struct W18StyleCase(Copyable, Movable, ImplicitlyCopyable):
    var name: String
    var style: W18Style
    var string: String
    var styled: String

    def __init__(
        out self, name: String, var style: W18Style, string: String, styled: String
    ):
        self.name = name
        self.style = style^
        self.string = string
        self.styled = styled


struct W18DiffRow(Copyable, Movable):
    var from_name: String
    var diffs: List[String]

    def __init__(out self, from_name: String, var diffs: List[String]):
        self.from_name = from_name
        self.diffs = diffs^


struct W18DiffSpecial(Copyable, Movable, ImplicitlyCopyable):
    var label: String
    var diff: String

    def __init__(out self, label: String, diff: String):
        self.label = label
        self.diff = diff


struct W18ConvertCase(Copyable, Movable, ImplicitlyCopyable):
    var name: String
    var tc_zero: Bool
    var tc_sgr: String
    var a256_zero: Bool
    var a256_sgr: String
    var a16_zero: Bool
    var a16_sgr: String
    var ascii_zero: Bool
    var ascii_sgr: String
    var notty_zero: Bool
    var notty_sgr: String

    def __init__(
        out self,
        name: String,
        tc_zero: Bool,
        tc_sgr: String,
        a256_zero: Bool,
        a256_sgr: String,
        a16_zero: Bool,
        a16_sgr: String,
        ascii_zero: Bool,
        ascii_sgr: String,
        notty_zero: Bool,
        notty_sgr: String,
    ):
        self.name = name
        self.tc_zero = tc_zero
        self.tc_sgr = tc_sgr
        self.a256_zero = a256_zero
        self.a256_sgr = a256_sgr
        self.a16_zero = a16_zero
        self.a16_sgr = a16_sgr
        self.ascii_zero = ascii_zero
        self.ascii_sgr = ascii_sgr
        self.notty_zero = notty_zero
        self.notty_sgr = notty_sgr


struct W18LinkRow(Copyable, Movable, ImplicitlyCopyable):
    var profile: String
    var url: String
    var params: String

    def __init__(out self, profile: String, url: String, params: String):
        self.profile = profile
        self.url = url
        self.params = params


struct W18NewCellCase(Copyable, Movable, ImplicitlyCopyable):
    var input: String
    var wc_content: String
    var wc_width: Int
    var wc_is_zero: Bool
    var wc_string_width: Int
    var gr_content: String
    var gr_width: Int
    var gr_is_zero: Bool
    var gr_string_width: Int

    def __init__(
        out self,
        input: String,
        wc_content: String,
        wc_width: Int,
        wc_is_zero: Bool,
        wc_string_width: Int,
        gr_content: String,
        gr_width: Int,
        gr_is_zero: Bool,
        gr_string_width: Int,
    ):
        self.input = input
        self.wc_content = wc_content
        self.wc_width = wc_width
        self.wc_is_zero = wc_is_zero
        self.wc_string_width = wc_string_width
        self.gr_content = gr_content
        self.gr_width = gr_width
        self.gr_is_zero = gr_is_zero
        self.gr_string_width = gr_string_width


struct W18EqualityCase(Copyable, Movable, ImplicitlyCopyable):
    var name: String
    var a: W18Cell
    var b: W18Cell
    var equal: Bool
    var a_is_zero: Bool
    var b_is_zero: Bool

    def __init__(
        out self,
        name: String,
        var a: W18Cell,
        var b: W18Cell,
        equal: Bool,
        a_is_zero: Bool,
        b_is_zero: Bool,
    ):
        self.name = name
        self.a = a^
        self.b = b^
        self.equal = equal
        self.a_is_zero = a_is_zero
        self.b_is_zero = b_is_zero


struct W18WidthCase(Copyable, Movable, ImplicitlyCopyable):
    var input: String
    var wcwidth: Int
    var grapheme: Int
    var styled_wcwidth: Int
    var styled_unicode_width: Int

    def __init__(
        out self,
        input: String,
        wcwidth: Int,
        grapheme: Int,
        styled_wcwidth: Int,
        styled_unicode_width: Int,
    ):
        self.input = input
        self.wcwidth = wcwidth
        self.grapheme = grapheme
        self.styled_wcwidth = styled_wcwidth
        self.styled_unicode_width = styled_unicode_width


struct W18OpsCase(Copyable, Movable):
    var name: String
    var width: Int
    var height: Int
    var lines: List[String]
    var renders: List[String]
    var rows: List[List[W18Cell]]

    def __init__(
        out self,
        name: String,
        width: Int,
        height: Int,
        var lines: List[String],
        var renders: List[String],
        var rows: List[List[W18Cell]],
    ):
        self.name = name
        self.width = width
        self.height = height
        self.lines = lines^
        self.renders = renders^
        self.rows = rows^


struct W18TouchedStep(Copyable, Movable):
    var step: String
    var touched_lines: Int
    var entries: List[Tuple[Bool, Int, Int]]

    def __init__(
        out self,
        step: String,
        touched_lines: Int,
        var entries: List[Tuple[Bool, Int, Int]],
    ):
        self.step = step
        self.touched_lines = touched_lines
        self.entries = entries^


struct W18WindowStep(Copyable, Movable, ImplicitlyCopyable):
    var step: String
    var has_view_bounds: Bool
    var vx: Int
    var vy: Int
    var vw: Int
    var vh: Int
    var has_window_bounds: Bool
    var wx: Int
    var wy: Int
    var ww: Int
    var wh: Int
    var has_view_parent: Bool
    var view_has_parent: Bool

    def __init__(
        out self,
        step: String,
        has_view_bounds: Bool,
        vx: Int,
        vy: Int,
        vw: Int,
        vh: Int,
        has_window_bounds: Bool,
        wx: Int,
        wy: Int,
        ww: Int,
        wh: Int,
        has_view_parent: Bool,
        view_has_parent: Bool,
    ):
        self.step = step
        self.has_view_bounds = has_view_bounds
        self.vx = vx
        self.vy = vy
        self.vw = vw
        self.vh = vh
        self.has_window_bounds = has_window_bounds
        self.wx = wx
        self.wy = wy
        self.ww = ww
        self.wh = wh
        self.has_view_parent = has_view_parent
        self.view_has_parent = view_has_parent


struct W18TrimCase(Copyable, Movable, ImplicitlyCopyable):
    var input: String
    var output: String

    def __init__(out self, input: String, output: String):
        self.input = input
        self.output = output


struct W18DrawCase(Copyable, Movable):
    var name: String
    var method: Int
    var input: String
    var hex: List[UInt8]
    var width: Int
    var height: Int
    var wrap: Bool
    var rows: List[List[W18Cell]]
    var renders: List[String]
    var styled_height: Int
    var bounds_w: Int
    var bounds_h: Int

    def __init__(
        out self,
        name: String,
        method: Int,
        input: String,
        var hex: List[UInt8],
        width: Int,
        height: Int,
        wrap: Bool,
        var rows: List[List[W18Cell]],
        var renders: List[String],
        styled_height: Int,
        bounds_w: Int,
        bounds_h: Int,
    ):
        self.name = name
        self.method = method
        self.input = input
        self.hex = hex^
        self.width = width
        self.height = height
        self.wrap = wrap
        self.rows = rows^
        self.renders = renders^
        self.styled_height = styled_height
        self.bounds_w = bounds_w
        self.bounds_h = bounds_h
'''

HEADER = '''"""GENERATED FILE — do not edit by hand.

Goldens for the W1.8 tests (task W1.8, 00 §4.11-§4.13), converted from the
ultraviolet golden JSON checked in under tests/goldens/ultraviolet/ (cell/,
buffer/, styled/, width/; see tests/goldens/README.md for provenance).
Regenerate with `python3 tools/goldens/gen_w18_data.py`.

Colour kinds mirror tui.term.cellcolor: -1 none, 0 basic, 1 indexed, 2 rgb,
3 rgba (premultiplied). The `sgr` fields are the byte-exact expected SGR
strings from the goldens.
"""

'''

FUNCS = [
    ("w18_style_cases", "List[W18StyleCase]", emit_style_cases),
    (
        "w18_diff_data",
        "Tuple[List[W18DiffRow], List[W18DiffSpecial]]",
        emit_diff_rows,
    ),
    (
        "w18_convert_data",
        "Tuple[List[W18ConvertCase], List[W18LinkRow]]",
        emit_convert_cases,
    ),
    (
        "w18_new_cell_data",
        "Tuple[List[W18NewCellCase], W18Cell]",
        emit_new_cell,
    ),
    ("w18_equality_cases", "List[W18EqualityCase]", emit_equality),
    ("w18_width_cases", "List[W18WidthCase]", emit_width),
    ("w18_ops_cases", "List[W18OpsCase]", emit_ops),
    ("w18_touched_steps", "List[W18TouchedStep]", emit_touched),
    (
        "w18_windows_data",
        "Tuple[List[W18WindowStep], List[List[W18Cell]], List[List[W18Cell]]]",
        emit_windows,
    ),
    ("w18_trim_cases", "List[W18TrimCase]", emit_trim),
    ("w18_draw_cases", "List[W18DrawCase]", emit_draw),
]


def main():
    parts = [HEADER, STRUCTS]
    for name, ret, emit in FUNCS:
        body = []
        emit(body)
        parts.append(f"\ndef {name}() raises -> {ret}:")
        parts.extend(body)
        parts.append("")
    text = "\n".join(parts)
    with open(OUT, "w") as f:
        f.write(text)
    print(f"wrote {OUT} ({len(text)} bytes, {text.count(chr(10))} lines)")


if __name__ == "__main__":
    main()
