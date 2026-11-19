"""W1.10 resize, inline-shape, drift and prepend tests (00 §4.17; goldens
tests/goldens/ultraviolet/renderer).

Requirement IDs covered here (task W1.10; every ID below appears in a test
name or docstring):
- TERM-163 (00 §4.17): Resize latches a repaint only when a previous
  non-zero size differs, and (non-relative mode) invalidates the cursor,
  via full_resize_grow_shrink, full_resize_same_size, inline_resize_width.
- TERM-164 (00 §4.17): a latched resize means fullscreen full clear
  (CSI H + CSI 2 J) and repaint, inline repaint of all frame rows, via
  full_resize_grow_shrink, inline_resize_width.
- TERM-165 (00 §4.17): a resize with no touched lines still repaints, via
  full_resize_no_touches.
- TERM-166 (00 §4.17): a frame size change discards line hashes, damages
  all rows and (fullscreen) clears, via full_resize_grow_shrink.
- TERM-167 (00 §4.17): inline frame shrinking in height erases from the
  first given-up row (ED0), also across a width change, via inline_shrink,
  inline_shrink_and_narrow.
- TERM-168 (00 §4.17): an inline frame collapsing to 0 rows does not erase
  above its origin, via inline_collapse_to_zero.
- TERM-169 (00 §4.17): inline frame resize leaves the cursor at the
  frame's last row, via inline_grow, inline_shrink.
- TERM-170/TERM-171 (00 §4.17): drift-prone rows (wide cells, width-method
  disagreement) are repainted with autowrap off and re-anchored absolutely
  after (CHA in relative mode, CUP otherwise), via full_drift_row_no_wrap,
  inline_wide_drift, full_wide_chars, full_wide_chars_grapheme.
- TERM-172 (00 §4.17): repaint clips a wide cell that would cross the
  right margin and records the clipped tail as blank in the model, via
  full_wide_clipped_at_margin (with full_wide_chars).
- TERM-173 (00 §4.17): an inline width change repaints rows previously
  marked drift-prone, via inline_resize_width, inline_shrink_and_narrow.
- TERM-175 (00 §4.17): Redraw = Erase + Render; Erase marks a full clear
  for the next render (fullscreen: CSI H CSI 2 J; inline: ED0 from row 0),
  via full_erase_redraw.
- TERM-176 (00 §4.17): PrependString moves to the last row, emits enough
  newlines to scroll (accounting for wrapped long lines), moves to the
  top, IL(n) and writes lines with CR LF; prepended lines are unmanaged,
  via inline_prepend_one_line, inline_prepend_lines.

The shared driver (run_w110_case) lives in tests/test_w110_scroll.mojo and
is re-implemented here so each test file stays a self-contained TestSuite
module (same as W1.9's pair of files).
"""

from std.collections import List
from std.testing import TestSuite, assert_equal, assert_true

from tui.term.buffer import ScreenBuffer
from tui.term.renderer import TerminalRenderer, xterm_caps
from tui.term.styled import StyledString
from tui.term.width import GRAPHEME_WIDTH, WidthMethod

from tests.w110_golden_data import W110Case, w110_cases


def _cap_names(mask: Int) -> List[String]:
    var cap_names = List[String](
        ["VPA", "HPA", "CHA", "CHT", "CBT", "REP", "ECH", "ICH", "SD", "SU", "HT", "BS"]
    )
    var names = List[String]()
    var i = 0
    while i < len(cap_names):
        if (mask & (1 << i)) != 0:
            names.append(cap_names[i])
        i += 1
    return names^


def _contains(items: List[String], item: String) -> Bool:
    for i in items:
        if i == item:
            return True
    return False


def _vis(s: String) -> String:
    var v = s.replace("\x1b", "\\e")
    v = v.replace("\n", "\\n")
    v = v.replace("\r", "\\r")
    v = v.replace("\t", "\\t")
    v = v.replace("\b", "\\b")
    return v


def run_w110_case(c: W110Case) raises:
    """Drive one frame golden exactly as the upstream generator did (the
    same driver as tests/test_w110_scroll.mojo; see its docstring)."""
    var s = c.setup.copy()

    # TERM-154: the capability mask matches the golden setup's caps.
    var names = _cap_names(xterm_caps(s.term))
    assert_equal(len(names), len(s.caps))
    for n in s.caps:
        assert_true(
            _contains(names, n),
            "cap " + n + " missing for TERM " + s.term,
        )

    var r = TerminalRenderer(s.term, s.profile)
    r.set_scroll_optim(s.scroll_optim)
    r.set_map_newline(s.map_newline)
    if s.hard_tabs:
        r.set_tab_stops(s.term_w)
    else:
        r.set_tab_stops(-1)
    r.set_backspace(s.backspace)
    if s.grapheme:
        r.set_grapheme_width(True)
    if s.fullscreen:
        r.set_fullscreen(True)
        r.set_relative_cursor(False)
        r.save_cursor()
        r.erase()
    else:
        r.set_fullscreen(False)
        r.set_relative_cursor(True)
    r.resize(s.term_w, s.term_h)

    var scr = ScreenBuffer(s.frame_w, s.frame_h)
    if s.grapheme:
        scr.method = WidthMethod(GRAPHEME_WIDTH)

    var i = 0
    for step in c.steps:
        if step.kind == "draw":
            var st = StyledString(step.frame)
            st.wrap = step.wrap
            st.draw(scr, scr.bounds())
            scr.render = r.render(scr.render.copy())
        elif step.kind == "render":
            scr.render = r.render(scr.render.copy())
        elif step.kind == "resize":
            r.resize(step.w, step.h)
            scr.resize(step.w, step.fh)
        elif step.kind == "resize_frame":
            scr.resize(step.w, step.h)
        elif step.kind == "resize_render":
            r.resize(step.w, step.h)
            scr.render = r.render(scr.render.copy())
        elif step.kind == "erase_render":
            r.erase()
            scr.render = r.render(scr.render.copy())
        elif step.kind == "redraw":
            scr.render = r.redraw(scr.render.copy())
        elif step.kind == "prepend":
            r.prepend_string(scr.render.copy(), step.text)
            scr.render = r.render(scr.render.copy())
        else:
            raise Error("unknown step kind " + step.kind)
        r.flush()
        var got = r.take_output()
        if got != step.out:
            print("FAIL case=" + c.name + " step " + String(i) + " (" + step.op + ")")
            print("  expected: " + _vis(step.out))
            print("  got:      " + _vis(got))
        assert_equal(got, step.out)
        var pos = r.position()
        if pos[0] != step.cur_x or pos[1] != step.cur_y:
            print("FAIL cursor case=" + c.name + " step " + String(i))
            print("  expected: (" + String(step.cur_x) + "," + String(step.cur_y) + ")")
            print("  got:      (" + String(pos[0]) + "," + String(pos[1]) + ")")
        assert_equal(pos[0], step.cur_x)
        assert_equal(pos[1], step.cur_y)
        i += 1


def _run_by_name(name: String) raises:
    for c in w110_cases():
        if c.name == name:
            run_w110_case(c)
            return
    raise Error("no W1.10 golden case named " + name)


def test_w110_term_163_164_166_fullscreen_resize() raises:
    # TERM-163/TERM-164/TERM-166: a real resize latches a full clear and
    # repaint in fullscreen mode; a same-size Resize latches nothing.
    _run_by_name("full_resize_grow_shrink")
    _run_by_name("full_resize_same_size")


def test_w110_term_165_resize_with_no_touches_repaints() raises:
    # TERM-165: the terminal was resized under an untouched frame; the
    # render still repaints (the latched resize counts).
    _run_by_name("full_resize_no_touches")


def test_w110_term_167_169_inline_shrink_grow() raises:
    # TERM-167/TERM-169: giving up rows erases from the first given-up row;
    # growing paints the new rows and leaves the cursor on the last row.
    _run_by_name("inline_shrink")
    _run_by_name("inline_grow")


def test_w110_term_167_173_inline_shrink_and_narrow() raises:
    # TERM-167/TERM-173: shrinking in height across a width change still
    # erases the given-up rows and repaints the drift-prone ones.
    _run_by_name("inline_shrink_and_narrow")


def test_w110_term_168_inline_collapse_stays_below_origin() raises:
    # TERM-168: a frame that collapses to 0 rows erases from its own first
    # row, never the row above its origin.
    _run_by_name("inline_collapse_to_zero")


def test_w110_term_163_164_173_inline_resize_width() raises:
    # TERM-163/TERM-164/TERM-173: a width change repaints all inline rows,
    # including the drift-prone ones the previous frame marked.
    _run_by_name("inline_resize_width")


def test_w110_term_170_171_drift_rows_no_wrap() raises:
    # TERM-170/TERM-171: rows the width models may disagree on are painted
    # with autowrap off and re-anchored afterward (CUP fullscreen, CHA in
    # relative mode); plain rows are still diffed.
    _run_by_name("full_drift_row_no_wrap")
    _run_by_name("inline_wide_drift")


def test_w110_term_170_171_172_145_wide_chars() raises:
    # TERM-145/TERM-170/TERM-171/TERM-172: wide CJK and emoji cells never
    # emit placeholders, drift rows repaint with the negotiation, and a
    # wide cell that would cross the margin is clipped.
    _run_by_name("full_wide_chars")
    _run_by_name("full_wide_clipped_at_margin")


def test_w110_term_170_171_grapheme_width_negotiated() raises:
    # TERM-170/TERM-171 with grapheme width (mode 2027) enabled: the models
    # agree, so drift rows repaint plainly with no autowrap-off dance.
    _run_by_name("full_wide_chars_grapheme")


def test_w110_term_175_erase_and_redraw() raises:
    # TERM-175: Erase marks a full clear for the next render; Redraw is
    # erase + render.
    _run_by_name("full_erase_redraw")


def test_w110_term_176_prepend_string() raises:
    # TERM-176: PrependString scrolls by the wrapped line count, IL(n) at
    # the top, then writes each line with CR LF; the lines are unmanaged
    # (the next frame repaints only its own rows); empty content is a no-op.
    _run_by_name("inline_prepend_one_line")
    _run_by_name("inline_prepend_lines")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
