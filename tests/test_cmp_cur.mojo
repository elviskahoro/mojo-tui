"""CMP-CUR-001..011: cursor modes, focus/blur, blink tags and view, against
tests/goldens/bubbles/cursor (charmbracelet/bubbles@1deada9, D16)."""

from std.testing import TestSuite, assert_equal, assert_true

from tui.bubbles import Cursor, mode_string
from tui.style import Style, color

comptime TEXT = "\x1b[38;2;247;241;255ma\x1b[m"
comptime FOCUSED = "\x1b[7;38;2;148;138;227ma\x1b[m"


def snap(c: Cursor, mode: String, blinked: Bool, view: String, tag: String) raises:
    assert_equal(mode_string(c.mode()), mode, tag + " mode")
    assert_equal(c.is_blinked, blinked, tag + " is_blinked")
    assert_equal(c.view(), view, tag + " view")


def test_cmp_cur_states() raises:
    """CMP-CUR-001, 002, 003, 004, 009, 010 (cursor/states.json)."""
    var c = Cursor()
    c.style = Style().foreground(color("#948ae3"))
    c.text_style = Style().foreground(color("#f7f1ff"))
    c.set_char("a")
    snap(c, "blink", True, TEXT, "New+SetChar")
    assert_true(c.focus() is not None, "Focus returns a cmd")
    snap(c, "blink", False, FOCUSED, "Focus")
    assert_true(c.set_mode(1) is None)
    snap(c, "static", False, FOCUSED, "SetMode(static)")
    assert_true(c.set_mode(2) is None)
    snap(c, "hidden", True, TEXT, "SetMode(hidden)")
    assert_true(c.set_mode(7) is None)
    snap(c, "hidden", True, TEXT, "SetMode(7)")
    assert_true(c.set_mode(0) is not None, "blink mode returns a cmd")
    snap(c, "blink", False, FOCUSED, "SetMode(blink)")
    c.blur()
    snap(c, "blink", True, TEXT, "Blur")
    assert_true(c.set_mode(1) is None)
    snap(c, "static", True, TEXT, "SetMode(static) blurred")


def test_cmp_cur_default_views() raises:
    """CMP-CUR-009: default-style views."""
    var c = Cursor()
    c.set_char("x")
    assert_equal(c.view(), "x")
    _ = c.focus()
    assert_equal(c.view(), "\x1b[7mx\x1b[m")
    c.set_char("世")
    assert_equal(c.view(), "\x1b[7m世\x1b[m")
    c.set_char("")
    assert_equal(c.view(), "\x1b[7m\x1b[m")


def test_cmp_cur_stale_tag() raises:
    """CMP-CUR-005, 006, 008, 011: a superseded blink command is ignored."""
    var c = Cursor()
    var ao = c.focus()
    var a = ao.take()
    var bo = c.blink()
    var b = bo.take()
    assert_true(c.update_blink(a.id, a.tag) is None, "stale tag ignored")
    assert_equal(c.is_blinked, False)
    var next = c.update_blink(b.id, b.tag)
    assert_true(next is not None, "current tag toggles and reschedules")
    assert_equal(c.is_blinked, True)
    assert_equal(next.value().delay_ns, 530_000_000)
    assert_true(c.update_blink(b.id + 99, b.tag) is None, "wrong id ignored")
    c.blur()
    assert_true(c.update_initial_blink() is None, "unfocused: no initial blink")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
