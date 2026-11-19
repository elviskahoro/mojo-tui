"""W1.10 scroll-optimization tests (00 §4.16; goldens
tests/goldens/ultraviolet/renderer).

Requirement IDs covered here (task W1.10; every ID below appears in a test
name or docstring):
- TERM-157 (00 §4.16): scroll optimization runs only when enabled AND
  fullscreen, via full_scroll_up_one, full_scroll_optim_off,
  inline_scroll_optim_ignored.
- TERM-158 (00 §4.16): lines are hashed; updateHashmap matches unique
  old/new hashes and grows hunks around them, via full_scroll_log_tail,
  full_scroll_up_one, full_scroll_up_two.
- TERM-159 (00 §4.16): the cost model counts differing cells; a move is
  taken iff cost-before >= cost-after, via full_scroll_log_tail,
  full_scroll_up_one, full_scroll_up_two.
- TERM-160 (00 §4.16): two passes, top-down for up-shifts and bottom-up for
  down-shifts, grouping contiguous lines with equal shift, via
  full_scroll_insert_line, full_scroll_delete_line, full_scroll_down_top,
  full_scroll_up_two.
- TERM-161 (00 §4.16): scrolling uses SU/SD (or LF/RI at the margins), DL/IL
  at the bottom margin, or the DECSTBM scrolling region for interior
  hunks, via full_scroll_up_one/two, full_scroll_down_top,
  full_scroll_insert_line, full_scroll_delete_line,
  full_scroll_dumb_term, full_scroll_linux_term, and the interior-hunk
  DECSTBM test below.
- TERM-162 (00 §4.16): the scroll region is reset after use (CSI r), via
  the interior-hunk DECSTBM test below.
- TERM-174 (00 §4.17): render allocations do not scale with screen height
  on steady frames (the damage/hash containers are reused), via the
  container-allocation check below.
"""

from std.collections import List
from std.testing import TestSuite, assert_equal, assert_true

from tui.term.buffer import ScreenBuffer, rect
from tui.term.cellcolor import PROFILE_TRUE_COLOR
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
    """Drive one frame golden exactly as the upstream generator did: same
    setup order, one renderer + screen reused across steps, output and
    model cursor compared byte for byte after each step (W1.9's driver plus
    the W1.10 step kinds: resize, frame-only resize, renderer-only resize,
    Erase, Redraw, PrependString, wrapped draws)."""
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


def test_w110_term_157_scroll_optim_gated() raises:
    # TERM-157: with the optimization off (or inline mode on) no hardware
    # scroll is emitted; with it on, a shifted frame scrolls in hardware.
    _run_by_name("full_scroll_optim_off")
    _run_by_name("inline_scroll_optim_ignored")
    _run_by_name("full_scroll_up_one")


def test_w110_term_158_159_hashmap_cost_model() raises:
    # TERM-158/TERM-159: hashed lines, unique-hash matching, hunk growing
    # and the differing-cell cost model (a log tail advancing by 3 rows
    # each frame is one hunk; only the newly exposed rows are painted).
    _run_by_name("full_scroll_log_tail")
    _run_by_name("full_scroll_up_two")


def test_w110_term_160_161_two_passes_and_sequences() raises:
    # TERM-160/TERM-161: top-down up-shifts and bottom-up down-shifts;
    # SU at the bottom (LF for one row), RI/IL for down-shifts, DL when the
    # region reaches the bottom, LF-repeats when SU/SD are absent.
    _run_by_name("full_scroll_insert_line")
    _run_by_name("full_scroll_delete_line")
    _run_by_name("full_scroll_down_top")
    _run_by_name("full_scroll_dumb_term")
    _run_by_name("full_scroll_linux_term")


def test_w110_term_161_162_decstbm_region_reset() raises:
    # TERM-161/TERM-162: an interior hunk (rows 1..5 of an 8-row screen,
    # row 0 and rows 6..7 anchored) cannot use the plain SU/SD or DL/IL
    # branches, so it scrolls with DECSTBM (`CSI 1;6 r`), a single RI
    # inside the margins, and resets the region afterward (`CSI 1;8 r`).
    # Expected bytes generated from the pinned upstream
    # a45b7c86333f9dfedb95f81064e80259b02937f0 through the same harness as
    # the checked-in goldens (tools/goldens/gen_w110_data.py documents the
    # provenance); no checked-in golden covers the DECSTBM path.
    var r = TerminalRenderer("xterm-256color", PROFILE_TRUE_COLOR)
    r.set_scroll_optim(True)
    r.set_fullscreen(True)
    r.set_relative_cursor(False)
    r.save_cursor()
    r.erase()
    r.resize(8, 8)
    var scr = ScreenBuffer(8, 8)

    var st1 = StyledString("A\nB\nC\nD\nE\nF\nG\nH")
    st1.draw(scr, scr.bounds())
    scr.render = r.render(scr.render.copy())
    r.flush()
    assert_equal(r.take_output(), "\x1b[H\x1b[2JA\r\nB\r\nC\r\nD\r\nE\r\nF\r\nG\r\nH")

    var st2 = StyledString("X\nA\nB\nC\nD\nE\nG\nH")
    st2.draw(scr, scr.bounds())
    scr.render = r.render(scr.render.copy())
    r.flush()
    assert_equal(r.take_output(), "\x1b[1;6r\x1b[H\x1bM\x1b[1;8r\x1b[HX")
    var p = r.position()
    assert_equal(p[0], 1)
    assert_equal(p[1], 0)


def _repeat_str(s: String, n: Int) -> String:
    var out = String()
    var i = 0
    while i < n:
        out += s
        i += 1
    return out


def _allocs_per_frame(height: Int) raises -> Float64:
    """Renderer container reallocations per steady frame at `height` rows
    (TERM-174). Mojo has no allocation profiler, so the renderer counts its
    own per-render container (re)allocations - the damage slice, the hash
    slices, the hashtab and oldnum - which is the reuse the requirement
    names and the upstream allocation test guards."""
    var r = TerminalRenderer("xterm-256color", PROFILE_TRUE_COLOR)
    r.set_scroll_optim(True)
    r.set_fullscreen(True)
    r.set_relative_cursor(False)
    r.save_cursor()
    r.erase()
    r.resize(80, height)
    var scr = ScreenBuffer(80, height)
    var st = StyledString(_repeat_str("x", 79))

    var row = 0
    var i = 0
    # Every row has to be drawn at least once first: a record is created on
    # first touch, and counting that one-off as per-frame cost would make a
    # tall screen look like it still scales.
    while i < height * 2:
        row = (row + 1) % height
        st.draw(scr, rect(0, row, 80, 1))
        scr.render = r.render(scr.render.copy())
        i += 1
    r.flush()
    _ = r.take_output()

    r.container_allocs = 0
    var frames = 64
    i = 0
    while i < frames:
        row = (row + 1) % height
        st.draw(scr, rect(0, row, 80, 1))
        scr.render = r.render(scr.render.copy())
        i += 1
    r.flush()
    _ = r.take_output()
    return Float64(r.container_allocs) / Float64(frames)


def test_w110_term_174_allocations_do_not_follow_height() raises:
    # TERM-174: a 400-row screen must not reallocate more per steady frame
    # than a 24-row one (the damage slice and hash slices are reused; the
    # hashtab is rebuilt once per scrolling render at any height, exactly
    # like upstream's make per render).
    var short = _allocs_per_frame(24)
    var tall = _allocs_per_frame(400)
    if tall > short + 4:
        raise Error(
            "a 400-row screen reallocates "
            + String(tall)
            + " containers per frame against "
            + String(short)
            + " for 24 rows, so the cost still follows the height"
        )
    # The reuse itself: steady frames touch none of the per-row containers.
    if short > 2:
        raise Error(
            "steady frames still reallocate per-row containers: "
            + String(short)
            + " per frame"
        )


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
