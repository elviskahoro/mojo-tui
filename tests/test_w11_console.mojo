"""W1.1 console tests, headless part (00 §4.1; TERM-004, TERM-007,
TERM-009, TERM-010, TERM-012).

The raw-mode lifecycle (TERM-001, TERM-002, TERM-003) and winsize
(TERM-006) need a real terminal and run under a pty via
scripts/test-pty.sh (tests/test_w11_console_pty.mojo). TERM-008 (suspend)
is deferred to the signal wave (W3.4). TERM-012 (UV_DEBUG) is a MAY and
deferred with the renderer.
"""

from std.testing import TestSuite, assert_equal, assert_true
from std.collections import List

from tui.term.console import (
    Environ,
    Termios,
    supports_backspace,
    supports_hard_tabs,
)


def test_w11_term_007_environ_last_wins() raises:
    # TERM-007: Getenv returns the LAST matching KEY= entry.
    var entries = List[String]()
    entries.append("FOO=first")
    entries.append("BAR=one")
    entries.append("FOO=second")
    entries.append("EMPTY=")
    var env = Environ(entries)
    assert_equal(env.getenv("FOO"), "second")
    assert_equal(env.getenv("BAR"), "one")
    assert_equal(env.getenv("EMPTY"), "")
    assert_equal(env.getenv("MISSING"), "")
    var looked = env.lookup_env("FOO")
    assert_equal(looked[0], "second")
    assert_true(looked[1])
    var missing = env.lookup_env("MISSING")
    assert_equal(missing[0], "")
    assert_true(not missing[1])


def test_w11_term_009_010_tabdly_bsdly() raises:
    # TERM-009: hard tabs only when oflag & TABDLY == TAB0.
    # TERM-010: backspace only when lflag & BSDLY == BS0.
    # Darwin masks: TABDLY = 0x4 (TAB0 = 0); BSDLY = 0 (always enabled).
    assert_true(supports_hard_tabs(0x00000000))
    assert_true(not supports_hard_tabs(0x00000004))
    assert_true(supports_hard_tabs(0xFFFFFFFFFFFFFFFB))
    assert_true(supports_backspace(0x00000000))
    assert_true(supports_backspace(0xFFFFFFFFFFFFFFFF))


def test_w11_termios_value_semantics() raises:
    # Sanity for the termios value type used by the raw-mode tests.
    var a = Termios()
    a.iflag = 0x5E3
    a.cc[16] = UInt8(1)
    var b = a.copy()
    assert_true(a == b)
    b.cc[0] = UInt8(9)
    assert_true(not (a == b))


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
