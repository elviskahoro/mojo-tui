"""CMP-FP-001, 003..018: filepicker listing, navigation window, selection and
view over a virtual fixture tree, against tests/goldens/bubbles/filepicker
(charmbracelet/bubbles@1deada9, D16). The fixture mirrors the generator's
directory tree; the real directory reader is not part of this slice."""

from std.collections import Dict
from std.testing import TestSuite, assert_equal, assert_true

from tui.bubbles import FileEntry, Filepicker, humanize_bytes
from tui.bubbles.filepicker import FILE_SIZE_WIDTH, MARGIN_BOTTOM, PADDING_LEFT
from tui.term.seq import strip

from tests.bubbles_filepicker_data import (
    navigation_steps,
    no_window_size_steps,
    plain_views,
)

comptime D = "drwxr-xr-x"
comptime R644 = "-rw-r--r--"
comptime R600 = "-rw-------"
comptime R755 = "-rwxr-xr-x"
comptime R444 = "-r--r--r--"
comptime R640 = "-rw-r-----"
comptime LNK = "Lrwxrwxrwx"


def d(name: String) -> FileEntry:
    return FileEntry(name, D, 4096, True, False, True, "")


def f(name: String, mode: String, size: Int) -> FileEntry:
    return FileEntry(name, mode, size, False, False, False, "")


def link(name: String, target: String, size: Int, is_dir: Bool) -> FileEntry:
    return FileEntry(name, LNK, size, False, True, is_dir, target)


def listing(dir: String) -> List[FileEntry]:
    var o = List[FileEntry]()
    if dir == "tree":
        o.append(f("main.go", R644, 12000))
        o.append(d("beta"))
        o.append(f(".env", R600, 0))
        o.append(d("alpha"))
        o.append(f("script.sh", R755, 999))
        o.append(d(".hiddendir"))
        o.append(f("Zeta.txt", R444, 1200000))
        o.append(link("link-to-file", "tree/main.go", 7, False))
        o.append(f("README.md", R644, 1000))
        o.append(link("link-to-dir", "tree/alpha", 5, True))
        o.append(f("image.png", R644, 4100))
    elif dir == "tree/alpha":
        o.append(f("notes.md", R600, 999))
        o.append(f("inner.go", R644, 12))
    elif dir == "files":
        o.append(f("a-empty", R644, 0))
        o.append(f("b-999", R644, 999))
        o.append(f("c-1000", R644, 1000))
        o.append(f("d-12000", R640, 12000))
        o.append(f("e-1200000", R600, 1200000))
        o.append(f("f-exec", R755, 2500000))
        o.append(link("g-link", "files/b-999", 5, False))
    elif dir == ".":
        o.append(d("tree"))
        o.append(d("files"))
        o.append(d("empty"))
    return o^


def load(mut fp: Filepicker):
    fp.set_entries(listing(fp.current_directory))


def press(mut fp: Filepicker, key: String):
    if fp.update_key(key):
        fp.set_entries(listing(fp.current_directory))


def load_plain() -> Dict[String, String]:
    var raw = plain_views()
    var out = Dict[String, String]()
    for i in range(0, len(raw), 2):
        out[raw[i]] = raw[i + 1]
    return out^


def test_cmp_fp_humanize() raises:
    """CMP-FP-014: SI sizes without the space."""
    assert_equal(humanize_bytes(0), "0B")
    assert_equal(humanize_bytes(999), "999B")
    assert_equal(humanize_bytes(1000), "1.0kB")
    assert_equal(humanize_bytes(4100), "4.1kB")
    assert_equal(humanize_bytes(12000), "12kB")
    assert_equal(humanize_bytes(1200000), "1.2MB")
    assert_equal(humanize_bytes(2500000), "2.5MB")


def test_cmp_fp_static_views() raises:
    """CMP-FP-004, 005, 006, 012, 013, 014, 015: listing and rendering."""
    var gs = load_plain()
    var a = Filepicker()
    a.current_directory = "files"
    a.auto_height = False
    a.set_height(10)
    load(a)
    assert_equal(strip(a.view()), gs["files_sizes_permissions"])
    var b = Filepicker()
    b.current_directory = "tree"
    b.show_size = False
    b.auto_height = False
    b.set_height(12)
    load(b)
    assert_equal(strip(b.view()), gs["tree_no_size"])
    b.show_hidden = True
    load(b)
    assert_equal(strip(b.view()), gs["tree_show_hidden"])
    var c = Filepicker()
    c.current_directory = "tree"
    c.show_size = False
    c.show_permissions = False
    c.allowed_types.append(".go")
    c.allowed_types.append(".md")
    c.auto_height = False
    c.set_height(12)
    load(c)
    assert_equal(strip(c.view()), gs["tree_allowed_types"])
    press(c, "G")
    assert_equal(strip(c.view()), gs["tree_allowed_types_last_selected"])
    var e = Filepicker()
    e.current_directory = "empty"
    e.auto_height = False
    e.set_height(3)
    load(e)
    assert_equal(strip(e.view()), gs["empty_directory"])


comptime F = 9


def snap(mut fp: Filepicker, rows: List[String], i: Int, key: String) raises:
    var b = i * F
    var tag = rows[b]
    assert_equal(fp.current_directory, rows[b + 1], tag + " dir")
    assert_equal(fp.highlighted_path(), rows[b + 2], tag + " highlighted")
    assert_equal(fp.path, rows[b + 3], tag + " path")
    var sel = fp.did_select_file(key)
    var dis = fp.did_select_disabled_file(key)
    assert_equal("1" if sel[0] else "0", rows[b + 4], tag + " did_select")
    assert_equal(sel[1], rows[b + 5], tag + " did_select_path")
    assert_equal("1" if dis[0] else "0", rows[b + 6], tag + " disabled")
    assert_equal(String(fp.height()), rows[b + 7], tag + " height")
    assert_equal(strip(fp.view()), rows[b + 8], tag + " view")


def test_cmp_fp_navigation() raises:
    """CMP-FP-003, 007..011, 015, 016, 018, 019: keys over the fixture."""
    var rows = navigation_steps()
    var fp = Filepicker()
    fp.current_directory = "tree"
    fp.show_size = False
    fp.allowed_types.append(".go")
    fp.allowed_types.append(".md")
    load(fp)
    fp.window_size(9)
    snap(fp, rows, 0, "")
    var keys = String("j j j j j k G g J K down ctrl+n up ctrl+p pgdown pgup").split(
        " "
    )
    var i = 1
    for k in keys:
        press(fp, String(k))
        snap(fp, rows, i, String(k))
        i += 1
    press(fp, "l")
    snap(fp, rows, i, "l")
    i += 1
    press(fp, "j")
    snap(fp, rows, i, "j")
    i += 1
    press(fp, "enter")
    snap(fp, rows, i, "enter")
    i += 1
    press(fp, "h")
    snap(fp, rows, i, "h")
    i += 1
    for _ in range(4):
        press(fp, "j")
    snap(fp, rows, i, "")
    i += 1
    press(fp, "enter")
    snap(fp, rows, i, "enter")
    i += 1
    press(fp, "backspace")
    snap(fp, rows, i, "backspace")
    i += 1
    press(fp, "esc")
    snap(fp, rows, i, "esc")


def test_cmp_fp_no_window_size() raises:
    """CMP-FP-011, 017: descend without a window size; DirAllowed selects."""
    var rows = no_window_size_steps()
    var fp = Filepicker()
    fp.current_directory = "tree"
    fp.show_size = False
    fp.dir_allowed = True
    load(fp)
    snap(fp, rows, 0, "")
    press(fp, "l")
    snap(fp, rows, 1, "l")
    press(fp, "h")
    press(fp, "enter")
    snap(fp, rows, 2, "enter")


def test_cmp_fp_002_constants() raises:
    """CMP-FP-002: marginBottom=5, fileSizeWidth=7, paddingLeft=2."""
    assert_equal(MARGIN_BOTTOM, 5)
    assert_equal(FILE_SIZE_WIDTH, 7)
    assert_equal(PADDING_LEFT, 2)
    var fp = Filepicker()
    fp.window_size(20)
    assert_equal(fp.height(), 20 - MARGIN_BOTTOM)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
