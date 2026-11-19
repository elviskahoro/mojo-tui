#!/usr/bin/env python3
"""Generate the W1.10 golden data module for tui (task W1.10, 00 §4.16-§4.17).

Reads the ultraviolet goldens checked in under
tests/goldens/ultraviolet/ (generated upstream from the pinned Go sources;
see tests/goldens/README.md) and emits tests/w110_golden_data.mojo: one
plain-Mojo data module the W1.10 test files assert against, byte for byte.

Consumed goldens (requirement IDs in tests/goldens/ultraviolet/MANIFEST.tsv);
W1.9's core-diff goldens stay with W1.9's generator, and the screen/alt-screen
goldens (TERM-178+) are left to task W1.11:

  scroll (§4.16):
  renderer/full_scroll_up_one.json        TERM-157..162 (wrapped draw)
  renderer/full_scroll_up_two.json        TERM-157..162 (wrapped draw)
  renderer/full_scroll_insert_line.json   TERM-160, TERM-161
  renderer/full_scroll_delete_line.json   TERM-160, TERM-161
  renderer/full_scroll_down_top.json      TERM-160, TERM-161
  renderer/full_scroll_log_tail.json      TERM-158..161
  renderer/full_scroll_optim_off.json     TERM-157
  renderer/full_scroll_dumb_term.json     TERM-161, TERM-154
  renderer/full_scroll_linux_term.json    TERM-161, TERM-154
  renderer/inline_scroll_optim_ignored.json TERM-157

  size, inline vs fullscreen, drift (§4.17):
  renderer/full_resize_grow_shrink.json   TERM-163, TERM-164, TERM-166
  renderer/full_resize_same_size.json     TERM-163
  renderer/full_resize_no_touches.json    TERM-165
  renderer/inline_grow.json               TERM-169, TERM-151
  renderer/inline_shrink.json             TERM-167, TERM-169
  renderer/inline_shrink_and_narrow.json  TERM-167, TERM-173
  renderer/inline_collapse_to_zero.json   TERM-168
  renderer/inline_resize_width.json       TERM-163, TERM-164, TERM-173
  renderer/full_wide_chars.json           TERM-145, TERM-170..172
  renderer/full_wide_chars_grapheme.json  TERM-114, TERM-170, TERM-171
  renderer/full_drift_row_no_wrap.json    TERM-170, TERM-171
  renderer/full_wide_clipped_at_margin.json TERM-172, TERM-119
  renderer/inline_wide_drift.json         TERM-170, TERM-171
  renderer/full_erase_redraw.json         TERM-175
  renderer/inline_prepend_one_line.json   TERM-176
  renderer/inline_prepend_lines.json      TERM-176

  screen (§4.17, TERM-177 only; the rest of screen/ is W1.11's):
  screen/insert_above.json                TERM-177

The generator's op strings are decoded into structured steps (kind + params)
so the Mojo driver does not parse strings. Step texts that the upstream
generator hardcoded in its Go source (PrependString arguments, InsertAbove
arguments) are reproduced here from
goldens/gen/cmd/ultraviolet/{renderer,screen}.go at the pinned revision.

Usage: python3 tools/goldens/gen_w110_data.py
"""

import json
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
GOLD = os.path.join(ROOT, "tests", "goldens", "ultraviolet")
OUT = os.path.join(ROOT, "tests", "w110_golden_data.mojo")

PROFILES = {
    "TrueColor": 5,
    "ANSI256": 4,
    "ANSI": 3,
    "Ascii": 2,
    "NoTTY": 1,
}

# Goldens whose frames are drawn with StyledString wrap enabled (the upstream
# generator's frameWrap(lorem, true); every other golden draws unwrapped).
WRAP_GOLDENS = {"full_scroll_up_one", "full_scroll_up_two"}

# PrependString texts, from gen/cmd/ultraviolet/renderer.go at the pinned
# revision: (golden name, step index) -> exact string passed to PrependString.
PREPEND_TEXTS = {
    ("inline_prepend_one_line", 1): "above",
    ("inline_prepend_lines", 1): "first\n0123456789012345678901234\nthird",
    ("inline_prepend_lines", 2): "",
}

FRAME_GOLDENS = [
    "full_scroll_up_one",
    "full_scroll_up_two",
    "full_scroll_insert_line",
    "full_scroll_delete_line",
    "full_scroll_down_top",
    "full_scroll_log_tail",
    "full_scroll_optim_off",
    "full_scroll_dumb_term",
    "full_scroll_linux_term",
    "inline_scroll_optim_ignored",
    "full_resize_grow_shrink",
    "full_resize_same_size",
    "full_resize_no_touches",
    "inline_grow",
    "inline_shrink",
    "inline_shrink_and_narrow",
    "inline_collapse_to_zero",
    "inline_resize_width",
    "full_wide_chars",
    "full_wide_chars_grapheme",
    "full_drift_row_no_wrap",
    "full_wide_clipped_at_margin",
    "inline_wide_drift",
    "full_erase_redraw",
    "inline_prepend_one_line",
    "inline_prepend_lines",
]

# screen/insert_above steps, from gen/cmd/ultraviolet/screen.go at the pinned
# revision: (step index) -> (kind, exact argument).
INSERT_ABOVE_STEPS = [
    ("display", "frame1\nframe2"),
    ("insert_above", "log line\nsecond"),
    ("insert_above", ""),
    ("insert_above", "0123456789abcdefghijXYZ"),
    ("display", "frame1\nframe3"),
]

RESIZE_RE = re.compile(r"^Resize\((\d+),(\d+)\) frame (\d+)x(\d+) \(no render\)$")
RESIZE_FRAME_RE = re.compile(r"^frame buffer Resize\((\d+),(\d+)\)$")
RESIZE_RENDER_RE = re.compile(r"^Resize\((\d+),(\d+)\) renderer only; Render$")
RENDER_OPS = {
    "Render again with nothing touched",
    "Render 0-row frame",
    "Render after same-size Resize",
}


def bool_mojo(v):
    return 'True' if v else 'False'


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
        elif ch == "\b":
            out.append("\\b")
        elif ord(ch) < 0x20:
            out.append("\\x%02x" % ord(ch))
        else:
            out.append(ch)
    return '"' + "".join(out) + '"'


def str_lit_list(vals):
    if not vals:
        return "List[String]()"
    return "List[String](" + "[" + ", ".join(esc(v) for v in vals) + "])"


def load(path, name):
    with open(os.path.join(path, name + ".json")) as f:
        return json.load(f)


def classify(name, idx, step):
    """Decode one golden step into (kind, params) for the Mojo driver."""
    op = step["op"]
    frame = step.get("frame")
    if op == "draw+render":
        return {
            "kind": "draw",
            "frame": frame if frame is not None else "",
            "wrap": name in WRAP_GOLDENS,
        }
    if op in RENDER_OPS:
        return {"kind": "render"}
    m = RESIZE_RE.match(op)
    if m:
        return {
            "kind": "resize",
            "w": int(m.group(1)),
            "h": int(m.group(2)),
            "fh": int(m.group(4)),
        }
    m = RESIZE_FRAME_RE.match(op)
    if m:
        return {"kind": "resize_frame", "w": int(m.group(1)), "h": int(m.group(2))}
    m = RESIZE_RENDER_RE.match(op)
    if m:
        return {"kind": "resize_render", "w": int(m.group(1)), "h": int(m.group(2))}
    if op == "Erase; Render":
        return {"kind": "erase_render"}
    if op == "Redraw":
        return {"kind": "redraw"}
    if op.startswith("PrependString"):
        return {"kind": "prepend", "text": PREPEND_TEXTS[(name, idx)]}
    raise ValueError(f"unclassified op in {name} step {idx}: {op!r}")


def emit_setup(lines, setup, varname):
    term = setup["term"] if setup["term"] is not None else ""
    lines.append(
        f"    var {varname} = W110Setup("
        f"{esc(term)}, {PROFILES[setup['profile']]}, "
        f"{setup['terminal_size'][0]}, {setup['terminal_size'][1]}, "
        f"{setup['frame_size'][0]}, {setup['frame_size'][1]}, "
        f"{'True' if 'fullscreen (absolute' in setup['mode'] else 'False'}, "
        f"{bool_mojo(setup['scroll_optim'])}, "
        f"{bool_mojo(setup['hard_tabs'])}, "
        f"{bool_mojo(setup['backspace'])}, "
        f"{bool_mojo(setup['map_newline'])}, "
        f"{bool_mojo(setup['grapheme_width'])}, "
        f"{str_lit_list(setup['caps'])})"
    )


def emit_frame_cases(lines):
    lines.append("    var cases = List[W110Case]()")
    for i, name in enumerate(FRAME_GOLDENS):
        d = load(os.path.join(GOLD, "renderer"), name)
        emit_setup(lines, d["setup"], f"setup_{i}")
        parts = []
        for idx, st in enumerate(d["steps"]):
            c = classify(name, idx, st)
            frame = c.get("frame")
            has_frame = "True" if frame is not None else "False"
            frame_s = frame if frame is not None else ""
            text = c.get("text", "")
            parts.append(
                f"W110Step({esc(st['op'])}, {esc(c['kind'])}, {has_frame}, "
                f"{esc(frame_s)}, {bool_mojo(c.get('wrap', False))}, "
                f"{esc(text)}, {c.get('w', 0)}, {c.get('h', 0)}, "
                f"{c.get('fh', 0)}, {esc(st['out'])}, "
                f"{st['cursor_after'][0]}, {st['cursor_after'][1]})"
            )
        steps = "List[W110Step](["
        steps += ", ".join(parts) + "])"
        lines.append(f"    cases.append(W110Case({esc(name)}, setup_{i}^, {steps}))")
    lines.append("    return cases^")


def emit_screen_cases(lines):
    d = load(os.path.join(GOLD, "screen"), "insert_above")
    lines.append("    var cases = List[W110ScreenCase]()")
    parts = []
    for idx, st in enumerate(d["steps"]):
        kind, text = INSERT_ABOVE_STEPS[idx]
        parts.append(
            f"W110ScreenStep({esc(st['op'])}, {esc(kind)}, {esc(text)}, "
            f"{esc(st['out'])})"
        )
    steps = "List[W110ScreenStep]([" + ", ".join(parts) + "])"
    lines.append(
        "    cases.append(W110ScreenCase("
        f"{esc('insert_above')}, {d['setup']['width']}, "
        f"{d['setup']['height']}, {steps}))"
    )
    lines.append("    return cases^")


STRUCTS = '''from std.collections import List


struct W110Setup(Copyable, Movable):
    var term: String
    var profile: Int
    var term_w: Int
    var term_h: Int
    var frame_w: Int
    var frame_h: Int
    var fullscreen: Bool
    var scroll_optim: Bool
    var hard_tabs: Bool
    var backspace: Bool
    var map_newline: Bool
    var grapheme: Bool
    var caps: List[String]

    def __init__(
        out self,
        term: String,
        profile: Int,
        term_w: Int,
        term_h: Int,
        frame_w: Int,
        frame_h: Int,
        fullscreen: Bool,
        scroll_optim: Bool,
        hard_tabs: Bool,
        backspace: Bool,
        map_newline: Bool,
        grapheme: Bool,
        var caps: List[String],
    ):
        self.term = term
        self.profile = profile
        self.term_w = term_w
        self.term_h = term_h
        self.frame_w = frame_w
        self.frame_h = frame_h
        self.fullscreen = fullscreen
        self.scroll_optim = scroll_optim
        self.hard_tabs = hard_tabs
        self.backspace = backspace
        self.map_newline = map_newline
        self.grapheme = grapheme
        self.caps = caps^


struct W110Step(Copyable, Movable, ImplicitlyCopyable):
    var op: String
    var kind: String
    var has_frame: Bool
    var frame: String
    var wrap: Bool
    var text: String
    var w: Int
    var h: Int
    var fh: Int
    var out: String
    var cur_x: Int
    var cur_y: Int

    def __init__(
        out self,
        op: String,
        kind: String,
        has_frame: Bool,
        frame: String,
        wrap: Bool,
        text: String,
        w: Int,
        h: Int,
        fh: Int,
        out_: String,
        cur_x: Int,
        cur_y: Int,
    ):
        self.op = op
        self.kind = kind
        self.has_frame = has_frame
        self.frame = frame
        self.wrap = wrap
        self.text = text
        self.w = w
        self.h = h
        self.fh = fh
        self.out = out_
        self.cur_x = cur_x
        self.cur_y = cur_y


struct W110Case(Copyable, Movable):
    var name: String
    var setup: W110Setup
    var steps: List[W110Step]

    def __init__(
        out self, name: String, var setup: W110Setup, var steps: List[W110Step]
    ):
        self.name = name
        self.setup = setup^
        self.steps = steps^


struct W110ScreenStep(Copyable, Movable, ImplicitlyCopyable):
    var op: String
    var kind: String
    var text: String
    var out: String

    def __init__(out self, op: String, kind: String, text: String, out_: String):
        self.op = op
        self.kind = kind
        self.text = text
        self.out = out_


struct W110ScreenCase(Copyable, Movable):
    var name: String
    var width: Int
    var height: Int
    var steps: List[W110ScreenStep]

    def __init__(
        out self,
        name: String,
        width: Int,
        height: Int,
        var steps: List[W110ScreenStep],
    ):
        self.name = name
        self.width = width
        self.height = height
        self.steps = steps^
'''

HEADER = '''"""GENERATED FILE — do not edit by hand.

Goldens for the W1.10 tests (task W1.10, 00 §4.16-§4.17), converted from
the ultraviolet goldens checked in under tests/goldens/ultraviolet/ (see
tests/goldens/README.md for provenance). Regenerate with
`python3 tools/goldens/gen_w110_data.py`.

Profile ints mirror tui.term.color (NoTTY 1, Ascii 2, ANSI 3, ANSI256 4,
TrueColor 5). `caps` is the golden capability-name list for the setup's TERM
(xtermCaps cross-check, TERM-154). Step `kind` decodes the upstream
generator's op label: draw (wrap flag set for the wrapped-draw goldens),
render, resize (renderer + frame), resize_frame, resize_render, erase_render,
redraw, prepend (text from the generator source). Screen steps drive
tui.term.screen (display / insert_above).
"""

'''

FUNCS = [
    ("w110_cases", "List[W110Case]", emit_frame_cases),
    ("w110_screen_cases", "List[W110ScreenCase]", emit_screen_cases),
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
