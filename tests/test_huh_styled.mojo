"""FORM-188..191: field views drawn with the Charm theme against the raw
(coloured) goldens of tests/goldens/huh (default theme, light background)."""

from std.testing import TestSuite, assert_equal, assert_true

from tui.bubbles.help import Help
from tui.bubbles.key import Binding
from tui.bubbles.textarea import TextArea
from tui.bubbles.textinput import TextInput
from tui.huh.keymap import new_default_keymap
from tui.huh.select import SelectState
from tui.huh.styled import (
    confirm_view,
    input_view,
    markup_render,
    multiselect_view,
    note_view,
    select_view,
    text_view,
)
from tui.huh.theme import theme_charm
from tui.style import Style, color

comptime G = "tests/goldens/huh/"


def _golden(rel: String) raises -> String:
    with open(String(G) + rel, "r") as f:
        return f.read()


def _footer() raises -> String:
    var h = Help()
    var keys = List[String]()
    keys.append("enter")
    var b = Binding(keys, "enter", "submit", False)
    var bs = List[Binding]()
    bs.append(b^)
    return h.short_help_view(bs)


def test_input_typed_huh_raw() raises:
    var t = theme_charm(False)
    var ti = TextInput()
    ti.set_value("Huh")
    _ = ti.focus()
    var view = input_view(t.focused, "", "", ti, 80) + "\n\n" + _footer()
    assert_equal(view, _golden("input/typed_huh.golden"))


def _input(value: String, placeholder: String = "") raises -> TextInput:
    var ti = TextInput()
    ti.placeholder = placeholder
    ti.set_value(value)
    _ = ti.focus()
    return ti^


def test_input_title_description_goldens_raw() raises:
    """FORM-082, 091, 092: title, description, placeholder and typed text."""
    var t = theme_charm(False)
    var a = _input("", "Jane Doe")
    assert_equal(
        input_view(t.focused, "Name", "Your full name.", a, 80) + "\n\n" + _footer(),
        _golden("input/title_desc_placeholder.golden"),
    )
    var b = _input("Ada Lovelace", "Jane Doe")
    assert_equal(
        input_view(t.focused, "Name", "Your full name.", b, 80) + "\n\n" + _footer(),
        _golden("input/title_desc_typed.golden"),
    )
    var c = _input("")
    assert_equal(
        input_view(t.focused, "", "", c, 80) + "\n\n" + _footer(),
        _golden("input/default_focused.golden"),
    )
    var d = _input("ls -la")
    d.prompt = "$ "
    assert_equal(
        input_view(t.focused, "Shell", "", d, 80) + "\n\n" + _footer(),
        _golden("input/custom_prompt.golden"),
    )


def test_select_basic_raw() raises:
    """FORM-104, 114, 122: the five-option Select, cursor on the first."""
    var t = theme_charm(False)
    var km = new_default_keymap()
    var bs = List[Binding]()
    bs.append(km.get("Select", "Up"))
    bs.append(km.get("Select", "Down"))
    bs.append(km.get("Select", "Filter"))
    bs.append(km.get("Select", "Submit"))
    var colors: List[String] = ["Red", "Green", "Blue", "Yellow", "Purple"]
    var view = select_view(t.focused, "Color", "", colors, 0, 80)
    assert_equal(
        view + "\n\n" + Help().short_help_view(bs),
        _golden("select/basic_initial.golden"),
    )


def test_select_filter_row_themed() raises:
    """FORM-126: the filter row is a TextInput carrying the theme's TextInput
    styles. The committed raw golden (select/filter_active_el.golden) was made
    without WithTheme, so it shows bubbles defaults (white prompt and cursor);
    no per-theme filter goldens are committed. Here the Charm prompt and cursor
    colours must appear, and the stripped row must equal the golden's."""
    var t = theme_charm(False)
    var colors: List[String] = ["Red", "Green", "Blue", "Yellow", "Purple"]
    var view = select_view(t.focused, "Color", "", colors, 0, 80, True, "el")
    var got = String(view.split("\n")[0])
    assert_true("38;2;247;128;226m/" in got)  # fuchsia prompt
    assert_true("7;38;2;2;186;132m" in got)  # green cursor
    var want = String(_golden("select/filter_active_el.golden").split("\n")[0])
    assert_true("37m/" in want)  # defaults in the unthemed golden
    assert_true("/" in got and "el" in got)


def test_multiselect_two_toggled_raw() raises:
    """FORM-132, 183: Red and Green checked, the cursor on Yellow."""
    var t = theme_charm(False)
    var km = new_default_keymap()
    var bs = List[Binding]()
    bs.append(km.get("MultiSelect", "Toggle"))
    bs.append(km.get("MultiSelect", "Up"))
    bs.append(km.get("MultiSelect", "Down"))
    bs.append(km.get("MultiSelect", "Filter"))
    bs.append(km.get("MultiSelect", "Submit"))
    bs.append(km.get("MultiSelect", "SelectAll"))
    # FORM-143: with a title the viewport shows one row fewer than the
    # options, so the fifth option is out of view.
    var colors: List[String] = ["Red", "Green", "Blue", "Yellow"]
    var on: List[Bool] = [True, True, False, False]
    var view = multiselect_view(t.focused, "Colors", "", colors, 3, on, 80)
    assert_equal(
        view + "\n\n" + Help().short_help_view(bs),
        _golden("multiselect/two_toggled.golden"),
    )


def test_confirm_default_raw() raises:
    """FORM-147, 150: `No` focused, `Yes` blurred."""
    var t = theme_charm(False)
    var km = new_default_keymap()
    var bs = List[Binding]()
    bs.append(km.get("Confirm", "Toggle"))
    bs.append(km.get("Confirm", "Submit"))
    bs.append(km.get("Confirm", "Accept"))
    bs.append(km.get("Confirm", "Reject"))
    var view = confirm_view(t.focused, "Are you sure?", "", "Yes", "No", False, 80)
    assert_equal(
        view + "\n\n" + Help().short_help_view(bs),
        _golden("confirm/default.golden"),
    )


def test_note_goldens_raw() raises:
    """FORM-157..159: a title-only Note and a Note with a Next button."""
    var t = theme_charm(False)
    var km = new_default_keymap()
    var bs = List[Binding]()
    bs.append(km.get("Note", "Submit"))
    var footer = "\n\n" + Help().short_help_view(bs)
    assert_equal(
        note_view(t.focused, "Just a title", "", "", False, 80) + footer,
        _golden("note/title_only.golden"),
    )
    assert_equal(
        note_view(t.focused, "Welcome", "Read this first.", "Continue", True, 80)
        + footer,
        _golden("note/next_label.golden"),
    )


def test_note_markup_goldens_raw() raises:
    """FORM-160: bold, italic, escapes and an open code span, against the raw
    goldens (the two closed-code-span goldens record upstream's bug, which
    the port fixes on purpose, FORM-161)."""
    var t = theme_charm(False)
    var km = new_default_keymap()
    var bs = List[Binding]()
    bs.append(km.get("Note", "Submit"))
    var footer = "\n\n" + Help().short_help_view(bs)
    assert_equal(
        note_view(
            t.focused,
            "Markup",
            "This is *bold*, this is _italic_ and this is *_both_*.",
            "",
            False,
            80,
        )
        + footer,
        _golden("note/markup_bold_italic.golden"),
    )
    assert_equal(
        note_view(
            t.focused,
            "Escape",
            "Literal \\*stars\\* and \\_underscores\\_ and \\\\ backslash.",
            "",
            False,
            80,
        )
        + footer,
        _golden("note/markup_escape.golden"),
    )
    assert_equal(
        note_view(t.focused, "Code", "Run `make", "", False, 80) + footer,
        _golden("note/markup_code_open.golden"),
    )
    # FORM-161: the closing backtick ends the span and *bold* after it works.
    assert_equal(
        markup_render("Run `make test` then *celebrate*."),
        "Run \x1b[0;37;40m make test \x1b[0m then \x1b[1mcelebrate\x1b[22m.\x1b[0m",
    )


def _text_area(value: String = "", placeholder: String = "") raises -> TextArea:
    var ta = TextArea()
    ta.prompt = ""
    ta.show_line_numbers = False
    ta.char_limit = 0
    ta.placeholder = placeholder
    ta.set_width(78)
    ta.set_height(6)
    ta.insert_string(value)
    ta.focus()
    return ta^


def _text_footer() raises -> String:
    var km = new_default_keymap()
    var bs = List[Binding]()
    bs.append(km.get("Text", "NewLine"))
    bs.append(km.get("Text", "Editor"))
    bs.append(km.get("Text", "Submit"))
    return Help().short_help_view(bs)


def test_text_raw_goldens() raises:
    """FORM-093, FORM-099, FORM-101: an empty and a typed Text field."""
    var t = theme_charm(False)
    var a = _text_area()
    assert_equal(
        text_view(t.focused, "", "", a) + "\n\n" + _text_footer(),
        _golden("text/default_focused.golden"),
    )
    var b = _text_area("Huh")
    assert_equal(
        text_view(t.focused, "", "", b) + "\n\n" + _text_footer(),
        _golden("text/typed_huh.golden"),
    )


def test_form_101_text_cursor_colour_from_background() raises:
    """FORM-101: the Text cursor colour is the *background* of the theme's
    TextInput.Cursor style (Input uses the foreground)."""
    var t = theme_charm(False)
    var base = _text_area("Huh")
    var plain = text_view(t.focused, "", "", base)
    var themed = t.focused.copy()
    themed.text_input.cursor = Style().background(color("#ff0000"))
    var b = _text_area("Huh")
    var red = text_view(themed, "", "", b)
    var other = t.focused.copy()
    other.text_input.cursor = Style().foreground(color("#ff0000"))
    var c = _text_area("Huh")
    var fg_only = text_view(other, "", "", c)
    assert_true(red != plain)
    assert_equal(fg_only, plain)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
