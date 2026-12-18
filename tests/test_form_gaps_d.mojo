"""FORM-056 (height only on taller fields) and FORM-171 (picker theme)."""

from std.testing import TestSuite, assert_equal, assert_true, assert_false

from tui.huh.filepicker import FilePickerState, FileEntry
from tui.huh.theme import theme_named
from tui.huh.form import Form, FormField


def _keys(n: Int) -> List[String]:
    var ks = List[String]()
    for i in range(n):
        ks.append("opt" + String(i))
    return ks^


def test_form_056_only_taller_fields_get_height() raises:
    """FORM-056: with a height, a short select keeps its natural height and a
    tall one is clamped to the viewport (height - footer row)."""
    var short = FormField.choose("a", _keys(3))
    var tall = FormField.choose("b", _keys(30))
    var g = List[FormField]()
    g.append(short^)
    g.append(tall^)
    var gs = List[List[FormField]]()
    gs.append(g^)
    var form = Form(gs^)
    form.set_height(12)
    assert_equal(form.groups[0][0].height, 0)
    assert_equal(form.groups[0][0].select.height, 3)
    assert_equal(form.groups[0][1].height, 11)
    assert_equal(form.groups[0][1].select.height, 11)


def test_form_171_picker_with_theme() raises:
    """FORM-171: with_theme(None) changes nothing; else styles come from the
    Focused field styles."""
    var dirs = Dict[String, List[FileEntry]]()
    dirs["."] = List[FileEntry]()
    var fp = FilePickerState(".", dirs^)
    fp.with_theme(None)
    assert_false(fp.themed)
    var t = theme_named("dracula", True)
    fp.with_theme(Optional(t.focused.copy()))
    assert_true(fp.themed)
    assert_equal(
        fp.st_dir.render("d"), t.focused.directory.render("d")
    )
    assert_equal(
        fp.st_selected.render("s"), t.focused.selected_option.render("s")
    )
    assert_equal(
        fp.st_permission.render("p"), t.focused.text_input.placeholder.render("p")
    )
    var rows = fp.rows_styled()
    assert_equal(len(rows), 1)
    assert_true(rows[0].find("No files found.").or_else(-1) >= 0)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
