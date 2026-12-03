"""CMP-SPN-001..008: spinner (upstream spinner_test.go)."""

from std.testing import TestSuite, assert_equal, assert_true, assert_false

from tui.bubbles import (
    Spinner,
    SpinnerTickMsg,
    spinner_line,
    spinner_dot,
    spinner_mini_dot,
    spinner_jump,
    spinner_pulse,
    spinner_points,
    spinner_globe,
    spinner_moon,
    spinner_monkey,
    spinner_meter,
    spinner_hamburger,
    spinner_ellipsis,
)
from tui.style import Style


def test_cmp_spn_001_builtin_frames_and_intervals() raises:
    var l = spinner_line()
    assert_equal(len(l.frames), 4)
    assert_equal(l.frames[3], "\\")
    assert_equal(l.fps_ns, 100_000_000)
    assert_equal(len(spinner_dot().frames), 8)
    assert_equal(spinner_dot().frames[0], "⣾ ")
    assert_equal(len(spinner_mini_dot().frames), 10)
    assert_equal(spinner_mini_dot().fps_ns, 83_333_333)
    assert_equal(len(spinner_jump().frames), 7)
    assert_equal(spinner_pulse().frames[1], "▓")
    assert_equal(spinner_pulse().fps_ns, 125_000_000)
    assert_equal(spinner_points().frames[2], "∙●∙")
    assert_equal(spinner_points().fps_ns, 142_857_142)
    assert_equal(len(spinner_globe().frames), 3)
    assert_equal(spinner_globe().fps_ns, 250_000_000)
    assert_equal(len(spinner_moon().frames), 8)
    assert_equal(len(spinner_monkey().frames), 3)
    assert_equal(spinner_monkey().fps_ns, 333_333_333)
    assert_equal(len(spinner_meter().frames), 7)
    assert_equal(spinner_meter().frames[3], "▰▰▰")
    assert_equal(spinner_hamburger().frames[1], "☲")
    var e = spinner_ellipsis()
    assert_equal(e.frames[0], "")
    assert_equal(e.frames[3], "...")


def test_cmp_spn_002_008_defaults_and_ids() raises:
    var a = Spinner()
    var b = Spinner()
    assert_equal(a.frame(), 0)
    assert_equal(a.tag(), 0)
    assert_equal(len(a.spinner.frames), 4)
    assert_true(a.id() > 0)
    assert_true(a.id() != b.id())
    var c = Spinner(spinner_dot(), Style())
    assert_equal(len(c.spinner.frames), 8)


def test_cmp_spn_003_004_tick_filtering_and_advance() raises:
    var s = Spinner()
    var other = SpinnerTickMsg(0, s.id() + 1000, 0)
    assert_false(Bool(s.update_tick(other)))
    var stale = SpinnerTickMsg(0, s.id(), 5)
    assert_false(Bool(s.update_tick(stale)))
    var start = s.tick()
    assert_equal(start.id, s.id())
    assert_equal(start.tag, 0)
    var nxt = s.update_tick(start)
    assert_true(Bool(nxt))
    assert_equal(s.frame(), 1)
    assert_equal(s.tag(), 1)
    assert_equal(nxt.value().tag, 1)
    assert_equal(nxt.value().id, s.id())
    assert_equal(nxt.value().delay_ns, 100_000_000)


def test_cmp_spn_004_wraps() raises:
    var s = Spinner()
    for _ in range(4):
        _ = s.update_tick(SpinnerTickMsg(0, s.id(), 0))
    assert_equal(s.frame(), 0)
    assert_equal(s.tag(), 4)


def test_cmp_spn_006_global_tick() raises:
    var a = Spinner()
    var b = Spinner()
    assert_true(Bool(a.update_tick(SpinnerTickMsg(0, 0, 0))))
    assert_true(Bool(b.update_tick(SpinnerTickMsg(0, 0, 0))))


def test_cmp_spn_007_view() raises:
    var s = Spinner()
    assert_equal(s.view(), "|")
    _ = s.update_tick(SpinnerTickMsg(0, s.id(), 0))
    assert_equal(s.view(), "/")
    var empty = Spinner()
    empty.spinner.frames.clear()
    assert_equal(empty.view(), "(error)")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
