#!/usr/bin/env python3
"""Generate the W1.9 golden data module for tui (task W1.9, 00 §4.14-§4.15).

Reads the ultraviolet renderer goldens checked in under
tests/goldens/ultraviolet/ (generated upstream from the pinned Go sources;
see tests/goldens/README.md) and emits tests/w19_golden_data.mojo: one
plain-Mojo data module the W1.9 test files assert against, byte for byte.

Consumed goldens (requirement IDs in MANIFEST.tsv); scroll (§4.16),
resize/drift/inline-shape (§4.17) and screen (§4.18) goldens are left to the
tasks that own them (W1.10/W1.11):
  renderer/full_first_frame.json            TERM-133, TERM-144
  renderer/full_diagonal_cells.json         TERM-133, TERM-151, TERM-152
  renderer/full_no_change_noop.json         TERM-132
  renderer/full_single_cell_change.json     TERM-134, TERM-135, TERM-149
  renderer/full_erase_to_eol.json           TERM-135, TERM-136
  renderer/full_erase_to_bol.json           TERM-135, TERM-136
  renderer/full_styled_blank_not_clearable.json  TERM-136
  renderer/full_bg_blank_clear.json         TERM-136, TERM-142
  renderer/full_ech_xterm.json              TERM-137
  renderer/full_ech_short_run.json          TERM-137
  renderer/full_ech_dumb.json               TERM-137, TERM-154
  renderer/full_rep_kitty.json              TERM-138, TERM-154
  renderer/full_rep_xterm.json              TERM-138, TERM-154
  renderer/full_insert_chars.json           TERM-139
  renderer/full_insert_chars_dumb.json      TERM-139
  renderer/full_delete_chars.json           TERM-140
  renderer/full_clear_bottom_rows.json      TERM-141
  renderer/full_styles.json                 TERM-142, TERM-144
  renderer/full_attrs_all.json              TERM-142
  renderer/full_profile_<p>.json (x5)       TERM-142
  renderer/full_hyperlinks.json             TERM-143
  renderer/full_phantom_cursor.json         TERM-146
  renderer/full_lower_right_corner.json     TERM-147
  renderer/full_corner_cluster.json         TERM-147
  renderer/full_margin_cluster.json         TERM-147, TERM-146
  renderer/full_zero_width_cells.json       TERM-148, TERM-145
  renderer/full_far_moves.json              TERM-149..TERM-152
  renderer/full_overwrite_move.json         TERM-152
  renderer/full_tabs_backspace.json         TERM-152
  renderer/inline_first_frame.json          TERM-133, TERM-153
  renderer/inline_updates.json              TERM-134, TERM-151, TERM-153
  renderer/inline_scroll_to_bottom.json     TERM-133, TERM-153
  renderer/inline_map_newline.json          TERM-156, TERM-151
  renderer/capabilities.json                TERM-154
  renderer/move_to.json                     TERM-149..TERM-155

Usage: python3 tools/goldens/gen_w19_data.py
"""

import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
GOLD = os.path.join(ROOT, "tests", "goldens", "ultraviolet", "renderer")
OUT = os.path.join(ROOT, "tests", "w19_golden_data.mojo")

PROFILES = {
    "TrueColor": 5,
    "ANSI256": 4,
    "ANSI": 3,
    "Ascii": 2,
    "NoTTY": 1,
}

# (golden name, case name) — case name defaults to the golden name.
FRAME_GOLDENS = [
    "full_first_frame",
    "full_diagonal_cells",
    "full_no_change_noop",
    "full_single_cell_change",
    "full_erase_to_eol",
    "full_erase_to_bol",
    "full_styled_blank_not_clearable",
    "full_bg_blank_clear",
    "full_ech_xterm",
    "full_ech_short_run",
    "full_ech_dumb",
    "full_rep_kitty",
    "full_rep_xterm",
    "full_insert_chars",
    "full_insert_chars_dumb",
    "full_delete_chars",
    "full_clear_bottom_rows",
    "full_styles",
    "full_attrs_all",
    "full_profile_truecolor",
    "full_profile_ansi256",
    "full_profile_ansi",
    "full_profile_ascii",
    "full_profile_notty",
    "full_hyperlinks",
    "full_phantom_cursor",
    "full_lower_right_corner",
    "full_corner_cluster",
    "full_margin_cluster",
    "full_zero_width_cells",
    "full_far_moves",
    "full_overwrite_move",
    "full_tabs_backspace",
    "inline_first_frame",
    "inline_updates",
    "inline_scroll_to_bottom",
    "inline_map_newline",
]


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


def load(name):
    with open(os.path.join(GOLD, name + ".json")) as f:
        return json.load(f)


def profile_int(name):
    return PROFILES[name]


def emit_setup(lines, setup, varname):
    term = setup["term"] if setup["term"] is not None else ""
    lines.append(
        f"    var {varname} = W19Setup("
        f"{esc(term)}, {profile_int(setup['profile'])}, "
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
    lines.append("    var cases = List[W19Case]()")
    for i, name in enumerate(FRAME_GOLDENS):
        d = load(name)
        emit_setup(lines, d["setup"], f"setup_{i}")
        parts = []
        for st in d["steps"]:
            frame = st.get("frame")
            has_frame = "True" if frame is not None else "False"
            frame_s = frame if frame is not None else ""
            parts.append(
                f"W19Step({esc(st['op'])}, {has_frame}, {esc(frame_s)}, "
                f"{esc(st['out'])}, {st['cursor_after'][0]}, "
                f"{st['cursor_after'][1]})"
            )
        steps = "List[W19Step](["
        steps += ", ".join(parts) + "])"
        lines.append(f"    cases.append(W19Case({esc(name)}, setup_{i}^, {steps}))")
    lines.append("    return cases^")


MOVE_CONFIGS = {
    "xterm absolute": ("xterm-256color", False, False, False),
    "xterm absolute tabs+bs": ("xterm-256color", False, True, True),
    "xterm relative": ("xterm-256color", True, False, False),
    "xterm relative tabs+bs": ("xterm-256color", True, True, True),
    "kitty absolute": ("kitty", False, False, False),
    "kitty absolute tabs": ("kitty", False, True, False),
    "linux absolute": ("linux", False, False, False),
    "dumb absolute": ("dumb", False, False, False),
    "dumb relative": ("dumb", True, False, False),
}


def emit_move_cases(lines):
    d = load("move_to")
    lines.append("    var cases = List[W19MoveCase]()")
    for c in d["cases"]:
        term, relative, tabs, backspace = MOVE_CONFIGS[c["config"]]
        lines.append(
            f"    cases.append(W19MoveCase({esc(c['config'])}, {esc(term)}, "
            f"{bool_mojo(relative)}, {bool_mojo(tabs)}, "
            f"{bool_mojo(backspace)}, {bool_mojo(c['primed'])}, "
            f"{c['from'][0]}, {c['from'][1]}, {c['to'][0]}, {c['to'][1]}, "
            f"{esc(c['out'])}, {c['cursor_after'][0]}, {c['cursor_after'][1]}))"
        )
    lines.append("    return cases^")


def emit_cap_cases(lines):
    d = load("capabilities")
    lines.append("    var cases = List[W19CapCase]()")
    for c in d["cases"]:
        term = c["term"] if c["term"] is not None else ""
        lines.append(
            f"    cases.append(W19CapCase({esc(term)}, {str_lit_list(c['caps'])}))"
        )
    lines.append("    return cases^")


STRUCTS = '''from std.collections import List


struct W19Setup(Copyable, Movable):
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


struct W19Step(Copyable, Movable, ImplicitlyCopyable):
    var op: String
    var has_frame: Bool
    var frame: String
    var out: String
    var cur_x: Int
    var cur_y: Int

    def __init__(
        out self,
        op: String,
        has_frame: Bool,
        frame: String,
        out_: String,
        cur_x: Int,
        cur_y: Int,
    ):
        self.op = op
        self.has_frame = has_frame
        self.frame = frame
        self.out = out_
        self.cur_x = cur_x
        self.cur_y = cur_y


struct W19Case(Copyable, Movable):
    var name: String
    var setup: W19Setup
    var steps: List[W19Step]

    def __init__(
        out self, name: String, var setup: W19Setup, var steps: List[W19Step]
    ):
        self.name = name
        self.setup = setup^
        self.steps = steps^


struct W19MoveCase(Copyable, Movable, ImplicitlyCopyable):
    var config: String
    var term: String
    var relative: Bool
    var tabs: Bool
    var backspace: Bool
    var primed: Bool
    var from_x: Int
    var from_y: Int
    var to_x: Int
    var to_y: Int
    var out: String
    var cur_x: Int
    var cur_y: Int

    def __init__(
        out self,
        config: String,
        term: String,
        relative: Bool,
        tabs: Bool,
        backspace: Bool,
        primed: Bool,
        from_x: Int,
        from_y: Int,
        to_x: Int,
        to_y: Int,
        out_: String,
        cur_x: Int,
        cur_y: Int,
    ):
        self.config = config
        self.term = term
        self.relative = relative
        self.tabs = tabs
        self.backspace = backspace
        self.primed = primed
        self.from_x = from_x
        self.from_y = from_y
        self.to_x = to_x
        self.to_y = to_y
        self.out = out_
        self.cur_x = cur_x
        self.cur_y = cur_y


struct W19CapCase(Copyable, Movable):
    var term: String
    var caps: List[String]

    def __init__(out self, term: String, var caps: List[String]):
        self.term = term
        self.caps = caps^
'''

HEADER = '''"""GENERATED FILE — do not edit by hand.

Goldens for the W1.9 tests (task W1.9, 00 §4.14-§4.15), converted from the
ultraviolet renderer goldens checked in under
tests/goldens/ultraviolet/renderer/ (see tests/goldens/README.md for
provenance). Regenerate with `python3 tools/goldens/gen_w19_data.py`.

Profile ints mirror tui.term.cellcolor (NoTTY 1, Ascii 2, ANSI 3, ANSI256 4,
TrueColor 5). `caps` is the golden capability-name list for the setup's TERM
(xtermCaps cross-check, TERM-154).
"""

'''

FUNCS = [
    ("w19_cases", "List[W19Case]", emit_frame_cases),
    ("w19_move_cases", "List[W19MoveCase]", emit_move_cases),
    ("w19_cap_cases", "List[W19CapCase]", emit_cap_cases),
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
