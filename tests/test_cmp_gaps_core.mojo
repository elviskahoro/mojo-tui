"""CMP-CORE-002, 003, 004, 006, 007, 008, 009, 010, 011, 012, 013, 015 plus
CMP-KEY and CMP-HLP gaps: cross-cutting component contracts."""

from std.testing import TestSuite, assert_equal, assert_true, assert_false
from std.utils import Variant

from tui.bubbles import (
    Cursor,
    Spinner,
    TextInput,
    Viewport,
    Paginator,
    Binding,
    HelpModel,
    HelpStyles,
    Table,
    Tree,
    TextArea,
    Sanitizer,
    next_component_id,
)
from tui.bubbles.spinner import TickMsg, line
from tui.style import Style, color, width
from tui.term.seq import strip
from tui.tea.cmd import Cmd


@fieldwise_init
struct AppMsg(Copyable, Movable):
    var n: Int


comptime AppMsgUnion = Variant[AppMsg]


def test_cmp_core_002_unknown_messages_are_ignored() raises:
    """CMP-CORE-002: a message for another component or a stale tag never
    changes state and yields no command."""
    var s = Spinner()
    var frame = s.frame()
    var tag = s.tag()
    assert_true(s.update_tick(TickMsg(0, s.id() + 1000, 0)) is None)
    assert_true(s.update_tick(TickMsg(0, s.id(), tag + 5)) is None)
    assert_equal(s.frame(), frame)
    assert_equal(s.tag(), tag)
    var c = Cursor()
    _ = c.focus()
    assert_true(c.update_blink(c.id() + 1000, 0) is None)
    assert_true(c.update_blink(c.id(), 99) is None)
    var t = TextInput()
    t.update_key("x", "x")  # unfocused: ignored
    assert_equal(t.value(), "")


def test_cmp_core_003_ids_strictly_increase() raises:
    """CMP-CORE-003: ids come from one counter, strictly increasing from 1."""
    var a = next_component_id()
    var b = next_component_id()
    assert_true(a >= 1)
    assert_true(b > a)
    var s1 = Spinner()
    var s2 = Spinner()
    var c = Cursor()
    assert_true(s2.id() > s1.id())
    assert_true(c.id() > s2.id())


def test_cmp_core_004_ids_captured_at_creation() raises:
    """CMP-CORE-004: the (id, tag) in a scheduled message is fixed when the
    command is created; later model changes do not alter it."""
    var s = Spinner()
    var fo = s.update_tick(s.tick())
    var first = fo.take()
    var id0 = first.id
    var tag0 = first.tag
    _ = s.update_tick(TickMsg(0, s.id(), s.tag()))
    assert_equal(first.id, id0)
    assert_equal(first.tag, tag0)
    assert_true(s.tag() > tag0)
    var c = Cursor()
    var ao = c.focus()
    var a = ao.take()
    var atag = a.tag
    _ = c.blink()
    assert_equal(a.tag, atag)
    assert_true(c.update_blink(a.id, a.tag) is None)


def test_cmp_core_006_batch_of_none_is_none() raises:
    """CMP-CORE-006: commands are data; a batch of only none commands is none."""
    var items = List[Cmd[AppMsgUnion]]()
    items.append(Cmd[AppMsgUnion].none())
    items.append(Cmd[AppMsgUnion].none())
    assert_true(Cmd[AppMsgUnion].batch(items^).is_none())
    var empty = List[Cmd[AppMsgUnion]]()
    assert_true(Cmd[AppMsgUnion].batch(empty^).is_none())


def test_cmp_core_007_key_string_forms_match() raises:
    """CMP-CORE-007: bindings match the key press's string form (modifier
    prefixes, then the name; `space`, not a literal space)."""
    var keys = List[String]()
    keys.append("ctrl+alt+x")
    keys.append("space")
    keys.append("pgdown")
    var b = Binding(keys)
    assert_true(b.matches("ctrl+alt+x"))
    assert_true(b.matches("space"))
    assert_true(b.matches("pgdown"))
    assert_false(b.matches(" "))
    assert_false(b.matches("alt+ctrl+x"))


def test_cmp_core_008_default_styles_dark_and_light() raises:
    """CMP-CORE-008: Styles take LightDark(isDark)(light, dark); the default
    constructor is the dark variant."""
    var dark = HelpStyles(True)
    var light = HelpStyles(False)
    var dflt = HelpStyles()
    assert_equal(dark.full_key.render("k"), dflt.full_key.render("k"))
    assert_true(dark.full_key.render("k") != light.full_key.render("k"))
    assert_equal(
        Style().foreground(color("#909090")).render("k"),
        light.short_key.render("k"),
    )
    assert_equal(
        Style().foreground(color("#626262")).render("k"),
        dark.short_key.render("k"),
    )


def test_cmp_core_009_widths_are_cell_widths() raises:
    """CMP-CORE-009: wide CJK = 2, emoji = 2, combining marks = 0."""
    assert_equal(width("世界"), 4)
    assert_equal(width("😀"), 2)
    assert_equal(width("é"), 1)
    assert_equal(width("\x1b[31mab\x1b[m"), 2)
    var t = TextInput()
    t.set_width(10)
    t.set_value("世界")
    _ = t.focus()
    # prompt "> " (2) + text 4 + cursor 1 + padding up to width
    assert_equal(width(t.view()), 2 + 10 + 1)


def test_cmp_core_010_view_does_not_mutate() raises:
    """CMP-CORE-010: view() leaves observable state untouched and repeated
    calls agree."""
    var t = TextInput()
    _ = t.focus()
    t.set_width(5)
    t.set_value("hello world")
    var pos = t.position()
    var v1 = t.view()
    var v2 = t.view()
    assert_equal(v1, v2)
    assert_equal(t.position(), pos)
    assert_equal(t.value(), "hello world")
    var p = TextInput()
    p.placeholder = "type here"
    p.set_width(4)
    var pv1 = p.view()
    assert_equal(pv1, p.view())
    assert_equal(p.value(), "")


def test_cmp_core_011_zero_and_empty_sizes() raises:
    """CMP-CORE-011: zero sizes, empty content and out-of-range indices do
    not abort."""
    var v = Viewport(0, 0)
    _ = v.view()
    var v2 = Viewport(1, 0)
    _ = v2.view()
    var v3 = Viewport(0, 1)
    _ = v3.view()
    var t = TextInput()
    t.placeholder = "世界世界世界世界世界世界世界世界世界世界世界世界世界世界世界世界世界"
    t.set_width(32)
    _ = t.view()
    var ta = TextArea()
    ta.set_width(0)
    _ = ta.view()
    var p = Paginator(per_page=0)
    p.page = 5
    _ = p.items_on_page(0)
    _ = p.view()
    var tb = Table()
    _ = tb.view()
    var h = HelpModel()
    h.set_width(0)
    assert_equal(h.view(List[Binding](), List[List[Binding]]()), "")


def test_cmp_core_012_positions_are_rune_indices() raises:
    """CMP-CORE-012: cursor positions count code points, not bytes or cells."""
    var t = TextInput()
    _ = t.focus()
    t.set_value("a世é😀b")
    assert_equal(t.position(), 5)
    t.set_cursor(2)
    t.delete_character_backward()
    assert_equal(t.value(), "aé😀b")
    assert_equal(t.position(), 1)
    t.cursor_end()
    assert_equal(t.position(), 4)


def test_cmp_core_013_invalid_utf8_dropped() raises:
    """CMP-CORE-013: invalid UTF-8 is dropped, not replaced."""
    var s = Sanitizer()
    var bs = List[UInt8]()
    for b in String("he").as_bytes():
        bs.append(b)
    bs.append(0xFF)
    bs.append(0xC2)  # truncated sequence
    for b in String("llo").as_bytes():
        bs.append(b)
    bs.append(0xC2)
    assert_equal(s.sanitize_bytes(bs), "hello")


def test_cmp_core_015_keymap_and_styles_are_plain_fields() raises:
    """CMP-CORE-015: key maps and styles are public fields that can be
    replaced wholesale or per field."""
    var p = Paginator(per_page=1, total_pages=3)
    var keys = List[String]()
    keys.append("n")
    p.key_map.next_page = Binding(keys)
    p.update_key("n")
    assert_equal(p.page, 1)
    p.update_key("l")  # the old key no longer matches
    assert_equal(p.page, 1)
    var h = HelpModel()
    h.styles = HelpStyles(False)
    h.styles.short_key = Style().bold(True)
    assert_equal(h.styles.short_key.render("k"), "\x1b[1mk\x1b[m")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
