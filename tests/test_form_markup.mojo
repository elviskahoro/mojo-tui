"""FORM-160, FORM-161: Note description markup."""

from std.testing import TestSuite, assert_equal

from tui.huh.markup import render_markup

comptime E = "\033["


def test_form_160_bold_italic() raises:
    """FORM-160: bold and italic toggles; always ends with SGR 0."""
    assert_equal(
        render_markup("a *b* _c_"),
        "a " + E + "1mb" + E + "22m " + E + "3mc" + E + "23m" + E + "0m",
    )


def test_form_160_escape() raises:
    """FORM-160: backslash escapes the next rune."""
    assert_equal(render_markup("\\*x\\_"), "*x_" + E + "0m")


def test_form_161_code_closes() raises:
    """FORM-161 (D6): the closing backtick ends the span; bold restored."""
    assert_equal(
        render_markup("*a `c` b*"),
        E + "1ma " + E + "0;37;40m c " + E + "0m" + E + "1m b" + E + "22m" + E + "0m",
    )


def test_form_161_code_literal_inside() raises:
    """Markers inside a code span are literal."""
    assert_equal(
        render_markup("`*_`"),
        E + "0;37;40m *_ " + E + "0m" + E + "0m",
    )


def test_form_161_open_span() raises:
    """An unclosed span just runs to the end."""
    assert_equal(render_markup("`x"), E + "0;37;40m x" + E + "0m")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
