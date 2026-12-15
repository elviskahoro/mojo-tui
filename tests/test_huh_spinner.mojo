"""FORM-223..227, 231..233: the huh spinner against tests/goldens/huh/spinner
(raw ANSI goldens: all 12 types on light and dark backgrounds, the default
view, an empty title and the accessible output)."""

from std.testing import TestSuite, assert_equal, assert_true, assert_false

from tui.huh.spinner import (
    HuhSpinner,
    SPINNER_ELLIPSIS,
    SPINNER_GLOBE,
    SPINNER_HAMBURGER,
    SPINNER_JUMP,
    SPINNER_LINE,
    SPINNER_METER,
    SPINNER_MINI_DOT,
    SPINNER_MONKEY,
    SPINNER_MOON,
    SPINNER_DOTS,
    SPINNER_POINTS,
    SPINNER_PULSE,
    spinner_def,
)

comptime G = "tests/goldens/huh/spinner/"


def _golden(name: String) raises -> String:
    with open(String(G) + name, "r") as f:
        return f.read()


def test_form_224_every_type_steps_through_its_frames() raises:
    """FORM-224, 225, 227: one line per frame (0..n-1, then frame 0 again),
    for each type on both backgrounds."""
    var names: List[String] = [
        "line",
        "dots",
        "minidot",
        "jump",
        "points",
        "pulse",
        "globe",
        "moon",
        "monkey",
        "meter",
        "hamburger",
        "ellipsis",
    ]
    var kinds: List[Int] = [
        SPINNER_LINE,
        SPINNER_DOTS,
        SPINNER_MINI_DOT,
        SPINNER_JUMP,
        SPINNER_POINTS,
        SPINNER_PULSE,
        SPINNER_GLOBE,
        SPINNER_MOON,
        SPINNER_MONKEY,
        SPINNER_METER,
        SPINNER_HAMBURGER,
        SPINNER_ELLIPSIS,
    ]
    for i in range(len(kinds)):
        for bg in range(2):
            var s = HuhSpinner()
            s.set_type(kinds[i])
            s.set_dark_background(bg == 1)
            var n = len(spinner_def(kinds[i]).frames)
            var out = String()
            for _ in range(n + 1):
                out += s.view() + "\n"
                _ = s.tick()
            var tag = "dark" if bg == 1 else "light"
            assert_equal(
                out,
                _golden("frames_" + names[i] + "_" + tag + ".golden"),
                names[i] + " " + tag,
            )


def test_form_223_227_default_and_empty_title() raises:
    """FORM-223, FORM-225: Dots, `Loading...`, default theme; FORM-227: an empty title
    leaves only the frame; FORM-226: a nil theme changes nothing."""
    var s = HuhSpinner()
    assert_equal(s.view(), _golden("default_view_light.golden"))
    s.set_title("")
    assert_equal(s.view(), _golden("no_title.golden"))
    var t = HuhSpinner()
    t.set_title("Nil theme ignored")
    assert_equal(t.view(), _golden("nil_theme.golden"))


def test_form_232_233_accessible_output() raises:
    """FORM-232, 233: cursor hidden, title without `...`, `...`, cursor shown."""
    var s = HuhSpinner()
    s.set_title("Working...")
    assert_equal(s.accessible_output(), _golden("accessible_action.golden"))
    var f = HuhSpinner()
    f.set_title("Failing")
    assert_equal(f.accessible_output(), _golden("accessible_action_error.golden"))


def test_form_229_231_run_outcomes() raises:
    """FORM-229..231: nothing to do is a no-op, a cancelled context errors
    before any output, an accessible run writes the static line and returns
    the action's error (goldens cancelled_context, no_context_no_action,
    accessible_action(_error).result)."""
    var s = HuhSpinner()
    s.set_title("Working...")
    var out = String()
    assert_equal(s.run_accessible(out, False, "", False, ""), "")
    assert_equal(out, "")
    assert_equal(
        s.run_accessible(out, True, "context canceled", True, ""),
        "context canceled",
    )
    assert_equal(out, "")
    assert_equal(s.run_accessible(out, True, "", True, ""), "")
    assert_equal(out, _golden("accessible_action.golden"))
    var f = HuhSpinner()
    f.set_title("Failing")
    var out2 = String()
    assert_equal(f.run_accessible(out2, True, "", True, "boom"), "boom")
    assert_equal(out2, _golden("accessible_action_error.golden"))


def test_form_234_blocks_until_cancelled() raises:
    """FORM-234: context without action blocks until cancelled."""
    var s = HuhSpinner()
    s.set_title("Working...")
    assert_true(s.accessible_blocks(True, "", False))
    assert_false(s.accessible_blocks(True, "context canceled", False))
    assert_false(s.accessible_blocks(True, "", True))
    assert_false(s.accessible_blocks(False, "", False))
    var out = String()
    assert_equal(s.finish_blocked(out, "context canceled"), "context canceled")
    assert_equal(out, _golden("accessible_action.golden"))


def test_form_235_streams() raises:
    """FORM-235: accessible defaults are stdout/stdin; with_* override."""
    var s = HuhSpinner()
    assert_equal(s.output_fd, 1)
    assert_equal(s.input_fd, 0)
    s.with_output(2)
    s.with_input(5)
    assert_equal(s.output_fd, 2)
    assert_equal(s.input_fd, 5)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
