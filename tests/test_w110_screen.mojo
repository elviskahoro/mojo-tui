"""W1.10 TerminalScreen.InsertAbove test (00 §4.17; golden
tests/goldens/ultraviolet/screen/insert_above).

Requirement ID covered here (task W1.10; the ID appears in the test name):
- TERM-177 (00 §4.17): TerminalScreen.InsertAbove writes directly
  (unbuffered) with CR, CUD, newlines, CUU, IL, lines + EL0 + CR LF, and
  sets the model cursor to (0, 0); empty content is a no-op. The golden
  drives the minimal inline screen (Display then InsertAbove steps) and
  compares the bytes that reached the writer after each step.

The rest of the screen surface (alt screen, visible-cursor moves,
synchronized updates, Reset/Restore) is §4.18, task W1.11.
"""

from std.testing import TestSuite, assert_equal

from tui.term.screen import Environ, new_terminal_screen
from tui.term.styled import StyledString

from tests.w110_golden_data import W110ScreenCase, w110_screen_cases


def _vis(s: String) -> String:
    var v = s.replace("\x1b", "\\e")
    v = v.replace("\n", "\\n")
    v = v.replace("\r", "\\r")
    v = v.replace("\t", "\\t")
    v = v.replace("\b", "\\b")
    return v


def run_w110_screen_case(c: W110ScreenCase) raises:
    """Drive the screen golden exactly as the upstream generator did: one
    inline TerminalScreen on a bytes-buffer writer (no hard tabs, no
    backspace), output compared byte for byte after each step."""
    var s = new_terminal_screen(Environ(term="xterm-256color"))
    s.resize(c.width, c.height)

    var i = 0
    for step in c.steps:
        if step.kind == "display":
            s.display(Optional[StyledString](StyledString(step.text)))
        elif step.kind == "insert_above":
            s.insert_above(step.text)
        else:
            raise Error("unknown screen step kind " + step.kind)
        var got = s.take_output()
        if got != step.out:
            print("FAIL case=" + c.name + " step " + String(i) + " (" + step.op + ")")
            print("  expected: " + _vis(step.out))
            print("  got:      " + _vis(got))
        assert_equal(got, step.out)
        i += 1


def test_w110_term_177_insert_above() raises:
    # TERM-177: InsertAbove writes above an inline frame directly to the
    # writer (CR, CUD to the last row, newlines to scroll — the 23-wide
    # line wraps to 3 rows on a 10-wide screen —, CUU to the top, IL(n),
    # lines + EL0 + CR LF, model cursor to (0, 0)); empty content writes
    # nothing; the frame below keeps diffing normally afterward.
    for c in w110_screen_cases():
        run_w110_screen_case(c)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
