"""FORM-188..191: field views drawn with the Charm theme against the raw
(coloured) goldens of tests/goldens/huh (default theme, light background)."""

from std.testing import TestSuite, assert_equal

from tui.bubbles.help import Help
from tui.bubbles.key import Binding
from tui.bubbles.textarea import TextArea
from tui.bubbles.textinput import TextInput
from tui.huh.filepicker import FileEntry, FilePickerState
from tui.huh.form import Form, FormField
from tui.huh.keymap import new_default_keymap
from tui.huh.select import SelectState
from tui.huh.styled import (
    confirm_view,
    input_view,
    multiselect_view,
    note_view,
    select_view,
    text_view,
)
from tui.huh.theme import theme_charm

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
    ti.focus()
    var view = input_view(t.focused, "", "", ti, 80) + "\n\n" + _footer()
    assert_equal(view, _golden("input/typed_huh.golden"))


def _input(value: String, placeholder: String = "") raises -> TextInput:
    var ti = TextInput()
    ti.placeholder = placeholder
    ti.set_value(value)
    ti.focus()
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
    """FORM-093, 099, 101: an empty and a typed Text field."""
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


def test_reference_form_all_themes_all_states() raises:
    """FORM-188..192: the seven states of the reference form in every theme,
    light and dark. Failures are collected so one run shows every
    difference."""
    var failed = String()
    var themes: List[String] = ["charm", "base", "dracula", "base16", "catppuccin"]
    for ti in range(len(themes)):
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


def _file_form() -> Form:
    var d = Dict[String, List[FileEntry]]()
    var root = List[FileEntry]()
    root.append(FileEntry("docs", True, "drwxr-xr-x"))
    root.append(FileEntry("src", True, "drwxr-xr-x"))
    root.append(FileEntry("README.md", False, "-rw-r--r--"))
    root.append(FileEntry("main.go", False, "-rw-r--r--"))
    root.append(FileEntry("notes.txt", False, "-rw-r--r--"))
    root.append(FileEntry(".hidden", False, "-rw-r--r--"))
    d["."] = root^
    var docs = List[FileEntry]()
    docs.append(FileEntry("guide.md", False, "-rw-r--r--"))
    d["docs"] = docs^
    var g = List[FormField]()
    var fp = FormField.filepicker("f")
    fp.title = "Pick a file"
    fp.description = "Fixture directory"
    fp.fp = FilePickerState(".", d^)
    g.append(fp^)
    var after = FormField.input("a")
    after.title = "After"
    g.append(after^)
    var gs = List[List[FormField]]()
    gs.append(g^)
    return Form(gs^)


def test_filepicker_styled_raw() raises:
    """FORM-165, 169..172: the file field drawn with the picker's default
    styles, closed and open, against the raw goldens."""
    var f = _file_form()
    assert_equal(f.view_styled(80, 0, False), _golden("filepicker/focused.golden"))
    f.key("enter")
    assert_equal(f.view_styled(80, 0, False), _golden("filepicker/picking.golden"))
    var c = _file_form()
    c.groups[0][0].description = ""
    c.groups[0][0].fp.cursor_text = "→ "
    c.key("enter")
    assert_equal(
        c.view_styled(80, 0, False), _golden("filepicker/picking_custom_cursor.golden")
    )


def test_input_suggestions_styled_raw() raises:
    """FORM-075, 089, 090: the suggestion tail is dimmed and the help lists
    ctrl+e (goldens input/suggestions, suggestion_accepted)."""
    var g = List[FormField]()
    var fld = FormField.input("k")
    fld.title = "Fruit"
    fld.suggestion_list = ["apple", "apricot", "banana"]
    g.append(fld^)
    var gs = List[List[FormField]]()
    gs.append(g^)
    var f = Form(gs^)
    f.key("a")
    f.key("p")
    assert_equal(f.view_styled(80, 0, False), _golden("input/suggestions.golden"))
    f.key("ctrl+e")
    assert_equal(
        f.view_styled(80, 0, False), _golden("input/suggestion_accepted.golden")
    )


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
