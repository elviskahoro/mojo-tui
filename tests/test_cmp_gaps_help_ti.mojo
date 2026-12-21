"""CMP-HLP-010 (KeyMap trait: list, table, tree) and CMP-TI-023, 025
(paste key and paste/clipboard-error messages)."""

from std.testing import TestSuite, assert_equal, assert_true, assert_false

from tui.bubbles import (
    DefaultDelegate,
    HelpModel,
    ListItem,
    ListModel,
    Table,
    TextInput,
    Tree,
)
from tui.bubbles.help import KeyMap
from tui.term.seq import strip


def short_len[K: KeyMap](k: K) -> Int:
    return len(k.short_help())


def full_len[K: KeyMap](k: K) -> Int:
    return len(k.full_help())


def test_cmp_hlp_010_keymap_trait() raises:
    """CMP-HLP-010: list, table and tree implement KeyMap and Help.view
    renders them."""
    var l = ListModel(List[ListItem](), DefaultDelegate(), 40, 10)
    assert_equal(short_len(l), 8)
    assert_equal(full_len(l), 3)
    var t = Table()
    assert_equal(short_len(t), 2)
    assert_equal(full_len(t), 2)
    assert_equal(len(t.full_help()[0]), 4)
    var tr = Tree(30, 10)
    assert_equal(short_len(tr), 4)
    assert_equal(full_len(tr), 4)
    var h = HelpModel()
    assert_equal(strip(h.view_keymap(t)), "↑/k up • ↓/j down")
    h.show_all = True
    assert_true("page down" in strip(h.view_keymap(t)))


def test_cmp_ti_023_paste_key_skips_updates() raises:
    """CMP-TI-023: the Paste key does nothing to the model (the caller issues
    the clipboard read)."""
    var t = TextInput()
    _ = t.focus()
    t.set_value("abc")
    assert_true(t.is_paste_key("ctrl+v"))
    assert_false(t.is_paste_key("v"))
    t.update_key("ctrl+v", "v")
    assert_equal(t.value(), "abc")
    assert_equal(t.position(), 3)


def test_cmp_ti_025_paste_and_clipboard_error() raises:
    """CMP-TI-025: paste messages insert; a clipboard error sets err."""
    var t = TextInput()
    _ = t.focus()
    t.paste_msg("hello")
    assert_equal(t.value(), "hello")
    t.set_cursor(2)
    t.paste_msg("XY")
    assert_equal(t.value(), "heXYllo")
    assert_equal(t.position(), 4)
    t.clipboard_error("no clipboard")
    assert_equal(t.err, "no clipboard")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
