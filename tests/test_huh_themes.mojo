"""FORM-188..192: the reference form in every theme (light and dark, seven
states each) against the raw goldens; one test per theme."""

from std.testing import TestSuite, assert_equal, assert_true

from tui.huh.form import Form, FormField
from tui.huh.select import SelectState
from tui.huh.theme import (
    theme_base,
    theme_base16,
    theme_catppuccin,
    theme_charm,
    theme_dracula,
    theme_named,
)

comptime G = "tests/goldens/huh/"


def _golden(rel: String) raises -> String:
    with open(String(G) + rel, "r") as f:
        return f.read()


def _reference_form() -> Form:
    var g = List[FormField]()
    var note = FormField.note()
    note.title = "Theme preview"
    note.description = "A _reference_ form for *every* theme."
    g.append(note^)
    var name = FormField.input("name")
    name.title = "Name"
    name.description = "Your name."
    name.placeholder = "Jane"
    name.text.min_len = 1
    g.append(name^)
    var colors: List[String] = ["Red", "Green", "Blue"]
    var color = FormField.choose("color", colors)
    color.select = SelectState(colors, 1)
    color.title = "Color"
    g.append(color^)
    var tops: List[String] = ["Cheese", "Olives", "Peppers"]
    var top = FormField.multiple("toppings", tops)
    top.title = "Toppings"
    top.multi.on[0] = True
    g.append(top^)
    var notes = FormField.textarea("notes")
    notes.title = "Notes"
    notes.placeholder = "Anything else?"
    notes.rows = 2
    g.append(notes^)
    var agree = FormField.confirm_field("agree")
    agree.title = "Agree?"
    agree.confirm.value = True
    g.append(agree^)
    var gs = List[List[FormField]]()
    gs.append(g^)
    var f = Form(gs^)
    f.titles[0] = "Order"
    f.descriptions[0] = "Fill in the details."
    f.set_width(60)
    return f^


def test_reference_form_charm_light_first_view() raises:
    """FORM-188..191: the whole reference form in the Charm theme, light
    background, first view (golden charm_light_01_note_focused)."""
    var f = _reference_form()
    assert_equal(
        f.view_styled(60, 24, False),
        _golden("themes/charm_light_01_note_focused.golden"),
    )


def _check_theme(name: String) raises:
    """FORM-188..192, FORM-194: the seven states of the reference form in every
    theme, with the light and the dark background resolved on each render
    (FORM-194). Failures are collected so one run shows every difference."""
    var failed = String()
    var themes: List[String] = [name]
    for ti in range(1):
        for bg in range(2):
            var tag = "dark" if bg == 1 else "light"
            var dark = bg == 1
            var f = _reference_form()
            var names: List[String] = [
                "01_note_focused",
                "02_input_focused",
                "03_input_error",
                "04_select_focused",
                "05_multiselect_focused",
                "06_text_focused",
                "07_confirm_focused",
            ]
            for i in range(7):
                if i == 1:
                    f.key("enter")
                elif i == 2:
                    f.key("enter")
                elif i == 3:
                    f.key("J")
                    f.key("o")
                    f.key("enter")
                elif i == 4:
                    f.key("enter")
                    f.key("down")
                elif i == 5:
                    f.key("enter")
                    f.key("h")
                    f.key("i")
                elif i == 6:
                    f.key("tab")
                var got = f.view_styled(60, 24, dark, themes[ti])
                var want = _golden(
                    "themes/" + themes[ti] + "_" + tag + "_" + names[i] + ".golden"
                )
                if got != want:
                    failed += themes[ti] + "_" + tag + "_" + names[i] + " "
    assert_equal(failed, "")


def test_theme_charm() raises:
    """FORM-188..192: charm theme."""
    _check_theme("charm")


def test_theme_base() raises:
    """FORM-188..192: base theme."""
    _check_theme("base")


def test_theme_dracula() raises:
    """FORM-188..192: dracula theme."""
    _check_theme("dracula")


def test_theme_base16() raises:
    """FORM-188..192: base16 theme."""
    _check_theme("base16")


def test_theme_catppuccin() raises:
    """FORM-188..192, FORM-057: catppuccin theme; its help footer takes the
    theme's own help styles (the Latte colours the goldens record)."""
    _check_theme("catppuccin")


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
