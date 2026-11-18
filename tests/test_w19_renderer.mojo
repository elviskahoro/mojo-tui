"""W1.9 renderer core-diff tests (00 §4.14; goldens
tests/goldens/ultraviolet/renderer).

Requirement IDs covered here (task W1.9; every ID below appears in a test
name or docstring):
- TERM-132 (00 §4.14): Render is a no-op with nothing touched, no pending
  clear and no latched resize, via full_no_change_noop.
- TERM-133 (00 §4.14): the cursor model starts at (-1, -1) forcing an
  absolute move (inline: first move emits CR), via full_first_frame,
  full_diagonal_cells, inline_first_frame, inline_scroll_to_bottom.
- TERM-134 (00 §4.14): only touched rows are painted, painted rows copy into
  the model, touch records reset after render, via full_single_cell_change
  and inline_updates.
- TERM-135 (00 §4.14): transformLine finds first/last differing cells and
  uses EL1/EL0 for cheaper leading/trailing blanks, via
  full_erase_to_bol, full_erase_to_eol, full_single_cell_change.
- TERM-136 (00 §4.14): clearing sequences only for "clearable" blanks, via
  full_erase_to_bol/eol, full_styled_blank_not_clearable, full_bg_blank_clear.
- TERM-137 (00 §4.14): ECH for long clearable runs when the cap is present,
  via full_ech_xterm, full_ech_short_run, full_ech_dumb.
- TERM-138 (00 §4.14): REP for long equal ASCII runs; the margin cell is
  written explicitly, via full_rep_kitty, full_rep_xterm.
- TERM-139 (00 §4.14): inserted content shifts with ICH, else IRM, via
  full_insert_chars, full_insert_chars_dumb.
- TERM-140 (00 §4.14): removed content uses DCH when cheaper, via
  full_delete_chars.
- TERM-141 (00 §4.14): trailing all-blank changed rows cleared with ED0 from
  the first such row, via full_clear_bottom_rows.
- TERM-142 (00 §4.14): pen updates via StyleDiff on profile-converted
  styles; a zero target longer than CSI m resets, via full_styles,
  full_attrs_all, full_bg_blank_clear, full_profile_*.
- TERM-143 (00 §4.14): hyperlinks re-opened on each row they span, via
  full_hyperlinks.
- TERM-144 (00 §4.14): the pen is reset after the frame, via full_styles,
  full_first_frame.
- TERM-145 (00 §4.14): zero-width placeholders never written, via
  full_zero_width_cells.
- TERM-146 (00 §4.14): writing the last column latches a phantom
  (pending-wrap) state, via full_phantom_cursor, full_margin_cluster.
- TERM-147 (00 §4.14): the fullscreen lower-right cell is written with
  autowrap off; multi-codepoint clusters keep autowrap on and emit CR, via
  full_lower_right_corner, full_corner_cluster, full_margin_cluster.
- TERM-148 (00 §4.14): no infinite loop on zero cells, via
  full_zero_width_cells.
- TERM-149..TERM-152 (00 §4.15) also surface here through the frame goldens'
  movement choices (full_far_moves, full_overwrite_move,
  full_tabs_backspace, inline_updates, inline_map_newline).
- TERM-153 (00 §4.15): relative-cursor (inline) mode never uses absolute
  positioning, via inline_first_frame, inline_updates,
  inline_scroll_to_bottom.
- TERM-154 (00 §4.15): the capability set matches the golden setup caps for
  every frame golden's TERM (cross-checked per case).
- TERM-156 (00 §4.15): SetMapNewline(true) makes LF imply column 0 in the
  model, via inline_map_newline.
"""

from std.testing import TestSuite, assert_equal, assert_true

from tui.term.buffer import ScreenBuffer
from tui.term.renderer import TerminalRenderer, xterm_caps
from tui.term.styled import StyledString
from tui.term.width import WidthMethod, GRAPHEME_WIDTH

from tests.w19_golden_data import W19Case, w19_cases


CAP_NAMES = [
    "VPA",
    "HPA",
    "CHA",
    "CHT",
    "CBT",
    "REP",
    "ECH",
    "ICH",
    "SD",
    "SU",
    "HT",
    "BS",
]


def _cap_names(mask: Int) -> List[String]:
    var names = List[String]()
    var i = 0
    while i < len(CAP_NAMES):
        if (mask & (1 << i)) != 0:
            names.append(CAP_NAMES[i])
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


def run_w19_case(c: W19Case) raises:
    """Drive one frame golden exactly as the upstream generator did:
    same setup order, one renderer + screen reused across steps, output
    and model cursor compared byte for byte after each step."""
    var s = c.setup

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
        if step.op == "draw+render":
            var st = StyledString(step.frame)
            st.draw(scr, scr.bounds())
            scr.render = r.render(scr.render)
        else:
            scr.render = r.render(scr.render)
        r.flush()
        var got = r.take_output()
        if got != step.out:
            print(
                "FAIL case="
                + c.name
                + " step "
                + String(i)
                + " ("
                + step.op
                + ")"
            )
            print("  expected: " + _vis(step.out))
            print("  got:      " + _vis(got))
        assert_equal(got, step.out)
        var pos = r.position()
        if pos[0] != step.cur_x or pos[1] != step.cur_y:
            print("FAIL cursor case=" + c.name + " step " + String(i))
            print(
                "  expected: ("
                + String(step.cur_x)
                + ","
                + String(step.cur_y)
                + ")"
            )
            print(
                "  got:      ("
                + String(pos[0])
                + ","
                + String(pos[1])
                + ")"
            )
        assert_equal(pos[0], step.cur_x)
        assert_equal(pos[1], step.cur_y)
        i += 1


def _run_by_name(name: String) raises:
    for c in w19_cases():
        if c.name == name:
            run_w19_case(c)
            return
    raise Error("no W1.9 golden case named " + name)


def test_w19_term_132_render_no_change_noop() raises:
    # TERM-132: render with no touched lines writes nothing.
    _run_by_name("full_no_change_noop")


def test_w19_term_133_144_first_frame() raises:
    # TERM-133/TERM-144: fullscreen first frame clears then paints, pen
    # reset after the frame.
    _run_by_name("full_first_frame")


def test_w19_term_133_151_152_diagonal_cells() raises:
    # TERM-133/TERM-151/TERM-152: sparse cells pick short moves.
    _run_by_name("full_diagonal_cells")


def test_w19_term_134_135_149_single_cell_change() raises:
    # TERM-134/TERM-135/TERM-149: one changed cell repaints minimally.
    _run_by_name("full_single_cell_change")


def test_w19_term_135_136_erase_to_eol() raises:
    # TERM-135/TERM-136: trailing blanks cleared with EL0.
    _run_by_name("full_erase_to_eol")


def test_w19_term_135_136_erase_to_bol() raises:
    # TERM-135/TERM-136: leading blanks cleared with EL1 when cheaper.
    _run_by_name("full_erase_to_bol")


def test_w19_term_136_styled_blank_not_clearable() raises:
    # TERM-136: underline/reverse/link blanks are written, not cleared.
    _run_by_name("full_styled_blank_not_clearable")


def test_w19_term_136_142_bg_blank_clearable() raises:
    # TERM-136/TERM-142: background-only blanks are clearable (BCE).
    _run_by_name("full_bg_blank_clear")


def test_w19_term_137_ech_runs() raises:
    # TERM-137: ECH on xterm, spaces below the threshold, no ECH on dumb.
    _run_by_name("full_ech_xterm")
    _run_by_name("full_ech_short_run")
    _run_by_name("full_ech_dumb")


def test_w19_term_138_154_rep_runs() raises:
    # TERM-138/TERM-154: REP on kitty (all caps), plain writes on xterm.
    _run_by_name("full_rep_kitty")
    _run_by_name("full_rep_xterm")


def test_w19_term_139_insert_chars() raises:
    # TERM-139: ICH shifts content; without the cap, IRM.
    _run_by_name("full_insert_chars")
    _run_by_name("full_insert_chars_dumb")


def test_w19_term_140_delete_chars() raises:
    # TERM-140: DCH when cheaper than repainting.
    _run_by_name("full_delete_chars")


def test_w19_term_141_clear_bottom_rows() raises:
    # TERM-141: bottom blank rows cleared with ED0 from the first one.
    _run_by_name("full_clear_bottom_rows")


def test_w19_term_142_144_styles() raises:
    # TERM-142/TERM-144: pen diffs via StyleDiff, reset at frame end.
    _run_by_name("full_styles")


def test_w19_term_142_attrs_all() raises:
    # TERM-142: every attribute and underline style in one frame.
    _run_by_name("full_attrs_all")


def test_w19_term_142_profile_downsampling() raises:
    # TERM-142: the same styled frame downsampled per colour profile.
    _run_by_name("full_profile_truecolor")
    _run_by_name("full_profile_ansi256")
    _run_by_name("full_profile_ansi")
    _run_by_name("full_profile_ascii")
    _run_by_name("full_profile_notty")


def test_w19_term_143_hyperlinks() raises:
    # TERM-143: a hyperlink spanning rows is re-opened on each row.
    _run_by_name("full_hyperlinks")


def test_w19_term_145_148_zero_width_cells() raises:
    # TERM-145/TERM-148: zero-width cells never loop or emit placeholders.
    _run_by_name("full_zero_width_cells")


def test_w19_term_146_phantom_cursor() raises:
    # TERM-146: the last column latches a pending wrap.
    _run_by_name("full_phantom_cursor")


def test_w19_term_146_147_margin_cluster() raises:
    # TERM-146/TERM-147: a multi-codepoint cluster at the right margin of a
    # non-final row.
    _run_by_name("full_margin_cluster")


def test_w19_term_147_lower_right_corner() raises:
    # TERM-147: the corner cell with autowrap off; a cluster keeps autowrap
    # on and cancels the wrap with CR.
    _run_by_name("full_lower_right_corner")
    _run_by_name("full_corner_cluster")


def test_w19_term_149_150_151_152_far_moves() raises:
    # TERM-149..TERM-152: isolated far changes choose CUP vs relative.
    _run_by_name("full_far_moves")


def test_w19_term_152_overwrite_move() raises:
    # TERM-152: short right moves may re-emit identical cells.
    _run_by_name("full_overwrite_move")


def test_w19_term_152_tabs_backspace() raises:
    # TERM-152 (with TERM-009/TERM-010 termios gating upstream): hard tabs
    # and backspace as movement.
    _run_by_name("full_tabs_backspace")


def test_w19_term_153_134_inline_updates() raises:
    # TERM-134/TERM-151/TERM-153: inline updates use relative moves only.
    _run_by_name("inline_updates")


def test_w19_term_153_133_inline_first_frame() raises:
    # TERM-133/TERM-153: inline first frame starts with CR; single-row
    # frames never move absolutely.
    _run_by_name("inline_first_frame")
    _run_by_name("inline_scroll_to_bottom")


def test_w19_term_156_map_newline() raises:
    # TERM-156: SetMapNewline(true) makes LF imply column 0 in the model.
    _run_by_name("inline_map_newline")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
