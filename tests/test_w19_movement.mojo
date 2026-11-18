"""W1.9 cursor-movement tests (00 §4.15; goldens
tests/goldens/ultraviolet/renderer/move_to.json and capabilities.json).

Requirement IDs covered here (task W1.9):
- TERM-149 (00 §4.15): absolute CUP when the position is unknown or the move
  is not local (tx > 7 && tx < cols-8 && |dy|+|dx| > 7).
- TERM-150 (00 §4.15): otherwise the shortest of relative, CR+relative and
  home+relative, over hard-tab/backspace combinations.
- TERM-151 (00 §4.15): vertical choice (VPA/CUD/newlines/RI).
- TERM-152 (00 §4.15): horizontal choice (HPA/CHA/CUF/CUB/HT/CBT/BS/
  overwrite).
- TERM-153 (00 §4.15): relative-cursor (inline) mode never uses absolute
  positioning (CUP/VPA/home).
- TERM-154 (00 §4.15): capabilities by TERM prefix (capabilities.json: 21
  TERM values; HT and BS never come from TERM).
- TERM-155 (00 §4.15): MoveTo emits the optimal movement without a buffer
  (no overwrite), primed and unprimed.
"""

from std.collections import List

from std.testing import TestSuite, assert_equal, assert_true

from tui.term.buffer import new_render_buffer
from tui.term.renderer import TerminalRenderer, xterm_caps

from tests.w19_golden_data import w19_move_cases, w19_cap_cases


def _vis(s: String) -> String:
    var v = s.replace("\x1b", "\\e")
    v = v.replace("\n", "\\n")
    v = v.replace("\r", "\\r")
    v = v.replace("\t", "\\t")
    v = v.replace("\b", "\\b")
    return v


def test_w19_term_149_150_151_152_153_155_move_to() raises:
    # TERM-149..TERM-153, TERM-155: MoveTo on a 40x12 terminal across nine
    # term/mode/tab/backspace configurations, primed (a blank frame was
    # rendered first) and unprimed, from a set position including the
    # unknown (-1, -1).
    for c in w19_move_cases():
        var r = TerminalRenderer(c.term)
        r.set_fullscreen(not c.relative)
        r.set_relative_cursor(c.relative)
        if c.tabs:
            r.set_tab_stops(40)
        else:
            r.set_tab_stops(-1)
        r.set_backspace(c.backspace)
        r.resize(40, 12)

        if c.primed:
            # A blank frame has been rendered (the normal case); the
            # renderer output since then is discarded.
            _ = r.render(new_render_buffer(40, 12))
            r.flush()
            _ = r.take_output()

        r.set_position(c.from_x, c.from_y)
        r.move_to(c.to_x, c.to_y)
        r.flush()
        var got = r.take_output()
        if got != c.out:
            print(
                "FAIL move config="
                + c.config
                + " primed="
                + String(c.primed)
                + " from ("
                + String(c.from_x)
                + ","
                + String(c.from_y)
                + ") to ("
                + String(c.to_x)
                + ","
                + String(c.to_y)
                + ")"
            )
            print("  expected: " + _vis(c.out))
            print("  got:      " + _vis(got))
        assert_equal(got, c.out)
        var pos = r.position()
        assert_equal(pos[0], c.cur_x)
        assert_equal(pos[1], c.cur_y)


def test_w19_term_154_capabilities_by_term() raises:
    # TERM-154: the capability set chosen from TERM (HT and BS are never
    # set by TERM; they come from termios).
    for c in w19_cap_cases():
        var mask = xterm_caps(c.term)
        # Same order as upstream's capList: VPA..BS by bit.
        var names = List[String](
            [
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
        )
        var got_list = List[String]()
        var i = 0
        while i < len(names):
            if (mask & (1 << i)) != 0:
                got_list.append(names[i])
            i += 1
        var got = ",".join(got_list)
        var expected = ",".join(c.caps)
        if got != expected:
            print("FAIL caps TERM=" + c.term)
            print("  expected: " + expected)
            print("  got:      " + got)
        assert_equal(got, expected)
        # HT/BS never come from TERM itself.
        assert_true((mask & (1 << 10)) == 0, "HT set by TERM " + c.term)
        assert_true((mask & (1 << 11)) == 0, "BS set by TERM " + c.term)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
