"""FORM-165, 169..172, 075: the file picker and input suggestions drawn through
`Form.view_styled` against the raw goldens (kept apart from the field-view
tests so each file stays well under the CI per-file timeout)."""

from std.testing import TestSuite, assert_equal

from tui.huh.filepicker import FileEntry, FilePickerState
from tui.huh.form import Form, FormField

comptime G = "tests/goldens/huh/"


def _golden(rel: String) raises -> String:
    with open(String(G) + rel, "r") as f:
        return f.read()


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
