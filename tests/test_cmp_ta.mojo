"""CMP-TA-001, 006, 010..013, 015..018, 020, 023..028, 031..035, 038, 039,
041, 046, 047, 050: textarea buffer, editing and normal view, step by step
against tests/goldens/bubbles/textarea (charmbracelet/bubbles@1deada9, D16)."""

from std.testing import TestSuite, assert_equal, assert_true

from tui.bubbles import PromptFunc, TextArea, wrap_text
from tui.bubbles.textarea import PF_FIRST_THEN_NUMBERED
from tui.bubbles.textinput import runes_of
from tui.term.seq import strip
from tui.style import Style, color

from tests.bubbles_textarea_data import (
    edit_char_wrap_across_lines_steps,
    edit_delete_before_cursor_steps,
    edit_delete_merge_lines_steps,
    edit_transpose_steps,
    edit_vertical_memory_steps,
    edit_word_case_steps,
    edit_word_delete_steps,
    dynamic_height_steps,
    edit_word_motion_steps,
    max_content_height_steps,
    insert_sanitize_limit_steps,
    plain_views,
    selection_keys_steps,
)

comptime F = 7


def snap(mut t: TextArea, rows: List[String], i: Int) raises:
    var b = i * F
    var tag = rows[b]
    assert_equal(t.value(), rows[b + 1], tag + " value")
    assert_equal(String(t.line()), rows[b + 2], tag + " line")
    assert_equal(String(t.column()), rows[b + 3], tag + " column")
    assert_equal(String(t.height()), rows[b + 4], tag + " height")
    assert_equal(strip(t.view()), rows[b + 6], tag + " view")
    assert_equal(String(t.scroll_y_offset()), rows[b + 5], tag + " scroll")


def replay(rows: List[String], init: String, keys: String) raises:
    var t = TextArea()
    t.focus()
    t.set_width(30)
    t.set_value(init)
    snap(t, rows, 0)
    var ks = keys.split(" ")
    for i in range(len(ks)):
        t.update_key(String(ks[i]))
        snap(t, rows, i + 1)


def test_cmp_ta_edit_sequences() raises:
    """CMP-TA-023..028, 031..035, 038, 041."""
    replay(edit_word_case_steps(), "hello big world", "home alt+u alt+l alt+c alt+c")
    replay(edit_transpose_steps(), "abcd", "ctrl+t ctrl+t home right ctrl+t")
    replay(
        edit_delete_merge_lines_steps(),
        "one\ntwo\nthree",
        "up home backspace ctrl+e delete ctrl+k ctrl+k",
    )
    replay(
        edit_delete_before_cursor_steps(), "one\ntwo words", "left left ctrl+u ctrl+u"
    )
    replay(
        edit_word_delete_steps(),
        "alpha beta  gamma\ndelta",
        "alt+backspace ctrl+w ctrl+w ctrl+w alt+< alt+d alt+delete",
    )
    replay(
        edit_word_motion_steps(),
        "  lead  words\n  next",
        (
            "alt+< alt+right alt+right alt+right alt+left alt+left alt+left alt+left"
            " ctrl+end"
        ),
    )
    replay(
        edit_vertical_memory_steps(),
        "a long first line\nab\nanother long line",
        "alt+< ctrl+e down down up up",
    )
    replay(
        edit_char_wrap_across_lines_steps(),
        "ab\ncd",
        "alt+< right right right left left left",
    )


def bad_bytes() -> String:
    var b = List[UInt8]()
    for c in String("esc").as_bytes():
        b.append(c)
    b.append(0x1B)
    b.append(0xFF)
    for c in String("ok").as_bytes():
        b.append(c)
    return String(unsafe_from_utf8=Span(b))


def test_cmp_ta_insert_sanitize_limit() raises:
    """CMP-TA-010..013, 016: sanitising and CharLimit by cell length."""
    var rows = insert_sanitize_limit_steps()
    var t = TextArea()
    t.focus()
    t.set_width(30)
    snap(t, rows, 0)
    t.insert_string("tab\there\r\n" + bad_bytes())
    snap(t, rows, 1)
    t.char_limit = 20
    t.insert_string("0123456789abcdef")
    snap(t, rows, 2)
    t.insert_rune("Z")
    snap(t, rows, 3)
    t.set_value("😀👍🏽 emoji")
    snap(t, rows, 4)


def test_cmp_ta_wrap() raises:
    """CMP-TA-018: the word-wrap rows keep a trailing space."""
    var rows = wrap_text(runes_of("the quick brown fox"), 10)
    assert_equal(len(rows), 2)
    var first = String()
    for r in rows[0]:
        first += r
    assert_equal(first, "the quick ")


def test_cmp_ta_selection_keys() raises:
    """CMP-TA-042, 055..059: keyboard selection, replace and delete."""
    var rows = selection_keys_steps()
    var t = TextArea()
    t.focus()
    t.set_width(20)
    t.set_height(4)
    t.show_line_numbers = False
    t.prompt = ""
    t.set_width(20)
    t.set_value("hello world\nsecond line\nthird")
    t.move_to_begin()
    var b = 0
    var steps = List[String]()
    assert_equal(t.value(), rows[1])
    var keys = String(
        "shift+right shift+right shift+right ctrl+shift+right shift+down shift+down"
        " shift+left"
    ).split(" ")
    for i in range(len(keys)):
        t.update_key(String(keys[i]))
        var base = (i + 1) * 5
        assert_equal(String(t.line()), rows[base + 2], rows[base] + " line")
        assert_equal(String(t.column()), rows[base + 3], rows[base] + " column")
        assert_equal(t.selected_text(), rows[base + 4], rows[base] + " selection")
    t.update_key("X", "X")
    assert_equal(t.value(), rows[8 * 5 + 1])
    assert_equal(String(t.column()), rows[8 * 5 + 3])
    assert_equal(t.selected_text(), "")
    t.update_key("ctrl+g")
    assert_equal(t.selected_text(), rows[9 * 5 + 4])
    assert_equal(String(t.column()), rows[9 * 5 + 3])
    t.update_key("backspace")
    assert_equal(t.value(), "")
    assert_equal(String(t.column()), "0")


def test_cmp_ta_placeholder() raises:
    """CMP-TA-045: wrapped placeholder, focused and blurred."""
    var raw = plain_views()
    for i in range(0, len(raw), 2):
        var t = TextArea()
        t.placeholder = "Write a message, it will wrap over several rows of the area"
        t.set_width(24)
        t.set_height(4)
        if raw[i].endswith("focused") and not raw[i].endswith("blurred"):
            t.focus()
        assert_equal(strip(t.view()), raw[i + 1], raw[i])


def test_cmp_ta_dynamic_height() raises:
    """CMP-TA-053, 054: grows with newlines, soft wrap and paste; shrinks on
    deletion; scroll offset stays in range."""
    var rows = dynamic_height_steps()
    var t = TextArea()
    t.dynamic_height = True
    t.min_height = 2
    t.max_height = 5
    t.show_line_numbers = True
    t.set_width(20)
    t.focus()
    snap(t, rows, 0)
    var keys = String("a enter b enter c enter d enter e enter f").split(" ")
    for i in range(len(keys)):
        var k = String(keys[i])
        if k == "enter":
            t.update_key("enter")
        else:
            t.update_key(k, k)
        snap(t, rows, i + 1)
    var n = len(keys) + 1
    t.paste(" a long pasted tail that soft wraps")
    t._recalc_height()
    snap(t, rows, n)
    n += 1
    for _ in range(4):
        t.update_key("ctrl+u")
        t.update_key("backspace")
        snap(t, rows, n)
        n += 1


def test_cmp_ta_max_content_height() raises:
    """CMP-TA-014, 036, 037: the visual-line budget blocks Enter and paste."""
    var rows = max_content_height_steps()
    var t = TextArea()
    t.dynamic_height = True
    t.max_height = 3
    t.max_content_height = 4
    t.show_line_numbers = False
    t.set_width(12)
    t.focus()
    snap(t, rows, 0)
    var seq = String("1 enter 2 enter 3 enter 4 enter 5").split(" ")
    for i in range(len(seq)):
        var k = String(seq[i])
        if k == "enter":
            t.update_key("enter")
        else:
            t.update_key(k, k)
        snap(t, rows, i + 1)
    t.paste("x\ny\nz")
    t._recalc_height()
    snap(t, rows, len(seq) + 1)


def test_cmp_ta_real_cursor() raises:
    """CMP-TA-005, 052: real cursor cell with the virtual cursor off."""
    var t = TextArea()
    t.set_virtual_cursor(False)
    t.focus()
    t.set_width(30)
    t.set_value("ab\ncdef")
    var c = t.cursor_position()
    assert_true(c is not None)
    assert_equal(c.value()[0], 10)
    assert_equal(c.value()[1], 1)
    var v = TextArea()
    v.focus()
    assert_true(v.cursor_position() is None, "virtual cursor on")
    var u = TextArea()
    u.set_virtual_cursor(False)
    assert_true(u.cursor_position() is None, "unfocused")


def test_cmp_ta_prompt_func() raises:
    """CMP-TA-009: a per-display-line prompt left-padded to its width."""
    var t = TextArea()
    t.focus()
    t.set_width(24)
    t.set_height(4)
    var f = PromptFunc()
    f.kind = PF_FIRST_THEN_NUMBERED
    f.first = "> "
    f.suffix = "."
    t.set_prompt_func(4, f^)
    t.set_width(24)
    t.set_value("a\nb\nc")
    var want = String(
        "  >   1 a               \n  1.  2 b               \n  2.  3 c               \n"
        "  3.                    "
    )
    assert_equal(strip(t.view()), want)


def test_cmp_ta_prompt_kinds() raises:
    """CMP-TA-009: numbered and per-line list prompt kinds."""
    var n = PromptFunc.numbered(":")
    assert_equal(n.eval(0), "1:")
    assert_equal(n.eval(2), "3:")
    var items = List[String]()
    items.append("a ")
    items.append("b ")
    var l = PromptFunc.per_line(items^)
    assert_equal(l.eval(0), "a ")
    assert_equal(l.eval(5), "b ")
    assert_equal(PromptFunc.fixed("> ").eval(3), "> ")


def _golden(rel: String) raises -> String:
    with open("tests/goldens/bubbles/textarea/" + rel, "r") as f:
        return f.read()


def _default_area() raises -> TextArea:
    var m = TextArea()
    m.focus()
    m.set_width(24)
    m.set_height(3)
    m.set_value("default styles\nline two")
    return m^


def test_cmp_ta_003_004_default_styles_goldens() raises:
    """CMP-TA-003, CMP-TA-004: focused/blurred StyleState defaults with line
    numbers, cursor line and end-of-buffer, byte-exact (raw goldens)."""
    var m = _default_area()
    assert_equal(m.view_styled(), _golden("default_styles_focused.golden"))
    m.blur()
    assert_equal(m.view_styled(), _golden("default_styles_blurred.golden"))


def test_cmp_ta_003_style_state_fields() raises:
    """CMP-TA-003: Base, LineNumber, CursorLineNumber and Selection exist on
    both states and Base is applied to the whole view."""
    var m = _default_area()
    m.styles.base = Style().foreground(color("1"))
    m.blurred_styles.base = Style().foreground(color("2"))
    m.styles.line_number = Style().foreground(color("5"))
    m.styles.selection = Style().background(color("9"))
    m.blurred_styles.selection = Style().background(color("10"))
    assert_true("\x1b[31m" in m.view_styled())
    m.blur()
    assert_true("\x1b[32m" in m.view_styled())


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
