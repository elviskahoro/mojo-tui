"""FORM-195: the built-in themes are plain functions; `theme_named` picks one
by name (the port's stand-in for wrapping a closure as a ThemeFunc)."""

from std.testing import TestSuite, assert_equal, assert_true

from tui.huh.theme import (
    theme_base,
    theme_base16,
    theme_catppuccin,
    theme_charm,
    theme_dracula,
    theme_named,
)


def test_form_195_builtin_themes_are_plain_functions() raises:
    """FORM-195: every built-in theme is callable with the background and
    returns a full Styles value."""
    var base = theme_base()
    var charm = theme_charm(True)
    var dracula = theme_dracula(False)
    var b16 = theme_base16(True)
    var cat = theme_catppuccin(False)
    assert_equal(base.focused.select_selector.render(), "> ")
    assert_true(charm.focused.title.render("t") != "t")
    assert_true(dracula.focused.title.render("t") != "t")
    assert_true(b16.focused.title.render("t") != "t")
    assert_true(cat.focused.title.render("t") != "t")


def test_form_195_theme_named_matches_the_functions() raises:
    """FORM-195: theme_named dispatches to the same functions; unknown names
    fall back to the default Charm theme (FORM-188)."""
    for dark in range(2):
        var d = dark == 1
        assert_equal(
            theme_named("dracula", d).focused.title.render("x"),
            theme_dracula(d).focused.title.render("x"),
        )
        assert_equal(
            theme_named("catppuccin", d).focused.title.render("x"),
            theme_catppuccin(d).focused.title.render("x"),
        )
        assert_equal(
            theme_named("nope", d).focused.title.render("x"),
            theme_charm(d).focused.title.render("x"),
        )


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
