"""FORM-241..248: ordered multiselect, text max-lines/cursor mode, and the
filepicker size/allow toggles ported for the gum front end."""

from std.testing import TestSuite, assert_equal, assert_false, assert_true

from tui.huh.filepicker import FileEntry, FilePickerState
from tui.huh.multiselect import MultiSelectState
from tui.huh.screen import multiselect_lines
from tui.huh.textfield import TF_TEXT, TextFieldState


def test_ordered_values_follow_toggle_order() raises:
    """FORM-241: ordered values() yields selection order, not option order."""
    var keys = List[String]()
    keys.append("a")
    keys.append("b")
    keys.append("c")
    var pre = List[Bool]()
    pre.append(False)
    pre.append(False)
    pre.append(False)
    var ms = MultiSelectState(keys, pre)
    ms.ordered = True
    ms.cursor = 2
    ms.toggle()
    ms.cursor = 0
    ms.toggle()
    var v = ms.values()
    assert_equal(len(v), 2)
    assert_equal(v[0], 2)
    assert_equal(v[1], 0)
    # Toggling off removes it from the sequence.
    ms.cursor = 2
    ms.toggle()
    v = ms.values()
    assert_equal(len(v), 1)
    assert_equal(v[0], 0)
    # Unordered keeps FORM-136 option order.
    ms.ordered = False
    ms.cursor = 1
    ms.toggle()
    v = ms.values()
    assert_equal(len(v), 2)
    assert_equal(v[0], 0)
    assert_equal(v[1], 1)


def test_max_lines_caps_typed_input() raises:
    """FORM-242: max_lines truncates typed edits to the line budget."""
    var t = TextFieldState(TF_TEXT)
    t.max_lines = 2
    _ = t.type_text("one\ntwo\nthree")
    assert_equal(t.value, "one\ntwo")
    var t1 = TextFieldState(TF_TEXT)
    t1.max_lines = 1
    _ = t1.type_text("a\nb")
    assert_equal(t1.value, "a")
    var free = TextFieldState(TF_TEXT)
    _ = free.type_text("a\nb\nc")
    assert_equal(free.value, "a\nb\nc")


def test_cursor_mode_visibility() raises:
    """FORM-243: hide never shows, static always, blink follows focus."""
    var t = TextFieldState()
    t.cursor_mode = "hide"
    t.focus()
    assert_false(t.cursor_visible())
    t.cursor_mode = "static"
    t.blur()
    assert_true(t.cursor_visible())
    t.cursor_mode = "blink"
    assert_false(t.cursor_visible())
    t.focus()
    assert_true(t.cursor_visible())


def _fp_fixture() -> FilePickerState:
    var d = Dict[String, List[FileEntry]]()
    var root = List[FileEntry]()
    root.append(FileEntry("docs", True, "drwxr-xr-x", 4096))
    root.append(FileEntry("a.txt", False, "-rw-r--r--", 1500))
    root.append(FileEntry("b.txt", False, "-rw-r--r--", 42))
    d["."] = root^
    var docs = List[FileEntry]()
    docs.append(FileEntry("guide.md", False, "-rw-r--r--", 10))
    d["docs"] = docs^
    return FilePickerState(".", d^)


def test_filepicker_size_column() raises:
    """FORM-244: show_size adds the humanized, right-aligned size column."""
    var fp = _fp_fixture()
    fp.show_size = True
    fp.show_permissions = False
    var rows = fp.rows()
    assert_true("1.5kB" in rows[1])
    assert_true("42B" in rows[2])
    assert_true(rows[1].endswith("a.txt"))


def test_filepicker_allow_toggles() raises:
    """FORM-245: file_allowed rejects files; dir_allowed selects the dir."""
    var fp = _fp_fixture()
    fp.cursor = 1
    fp.file_allowed = False
    assert_false(fp.enter())
    assert_equal(fp.err, "files not allowed")
    fp.file_allowed = True
    assert_true(fp.enter())
    assert_equal(fp.selected, "a.txt")

    var fp2 = _fp_fixture()
    fp2.cursor = 0
    assert_false(fp2.enter())
    assert_equal(fp2.dir, "docs")

    var fp3 = _fp_fixture()
    fp3.cursor = 0
    fp3.dir_allowed = True
    assert_true(fp3.enter())
    assert_equal(fp3.selected, "docs")


def test_multiselect_cursor_prefix_row() raises:
    """FORM-248: cursor_prefix replaces the checkbox prefix on the cursor row."""
    var mkeys = List[String]()
    mkeys.append("a")
    mkeys.append("b")
    var filt = List[Int]()
    filt.append(0)
    filt.append(1)
    var sel = List[Bool]()
    sel.append(True)
    sel.append(False)
    var lines = multiselect_lines(
        "Pick",
        "",
        mkeys,
        filt,
        0,
        sel,
        False,
        "",
        0,
        3,
        "✓ ",
        "• ",
        "> ",
        ">> ",
    )
    assert_true(lines[1].startswith("> >> a"))
    assert_true(lines[2].startswith("  • b"))


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
