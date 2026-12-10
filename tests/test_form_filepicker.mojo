"""FORM-165, 169..172: the open file list against the filepicker goldens."""

from std.testing import TestSuite, assert_equal, assert_true, assert_false

from tui.huh.filepicker import FileEntry, FilePickerState
from tui.huh.helpfooter import HF_FILE, HelpCtx, help_footer
from tui.huh.screen import ViewField, render_screen

comptime G = "tests/goldens/huh/filepicker/"


def _golden(name: String) raises -> String:
    with open(String(G) + name + ".stripped.golden", "r") as f:
        return f.read()


def _fixture() -> FilePickerState:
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
    return FilePickerState(".", d^)


def _screen(st: FilePickerState, desc: String) raises -> String:
    var lines = List[String]()
    lines.append("Pick a file")
    if desc != "":
        lines.append(desc)
    lines.extend(st.rows())
    while len(lines) < 13:
        lines.append("")
    var fs = List[ViewField]()
    fs.append(ViewField(lines^, True))
    var ctx = HelpCtx(True, False)
    ctx.picking = True
    return render_screen(fs, help_footer(HF_FILE, ctx))


def test_picking_screens() raises:
    """FORM-163 (no size column): picking, cursor moved, hidden shown, no permissions, into a dir.
    """
    var st = _fixture()
    st.open()
    assert_equal(_screen(st, "Fixture directory"), _golden("picking"))
    st.down()
    st.down()
    assert_equal(_screen(st, ""), _golden("picking_down2"))
    var h = _fixture()
    h.show_hidden = True
    h.open()
    assert_equal(_screen(h, ""), _golden("picking_show_hidden"))
    var p = _fixture()
    p.show_permissions = False
    p.open()
    assert_equal(_screen(p, ""), _golden("picking_no_permissions"))
    var d = _fixture()
    d.open()
    assert_false(d.enter())
    assert_equal(_screen(d, ""), _golden("picking_into_dir"))


def test_select_and_disallowed() raises:
    """Selecting a file closes the list; a disallowed type does not."""
    var st = _fixture()
    st.allowed_types = [String(".go"), String(".mod"), String(".sum")]
    st.open()
    for _ in range(4):
        st.down()
    assert_false(st.enter())  # notes.txt is not allowed
    assert_true(st.picking)
    st.up()
    assert_true(st.enter())  # main.go
    assert_equal(st.selected, "main.go")
    assert_false(st.picking)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
