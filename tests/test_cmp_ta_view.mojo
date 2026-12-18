"""CMP-TA-002, 007, 008, 021, 029, 043, 046..051: textarea default keymap,
SetHeight clamping, the upstream TestView set-width/line-number/EOB cases,
selection painting, page up/down and paste, against
tests/goldens/bubbles/textarea (charmbracelet/bubbles@1deada9, D16).
CMP-TA-019 (memoization) is an accepted deviation: wrapping is recomputed."""

from std.testing import TestSuite, assert_equal, assert_true

from tui.bubbles import TextArea
from tui.bubbles.textarea import default_key_map
from tui.term.seq import strip
from tui.bubbles.textarea import TA_READ_CLIPBOARD, TA_WRITE_CLIPBOARD
from tui.style import Style, color, normal_border


def _golden(rel: String) raises -> String:
    with open("tests/goldens/bubbles/textarea/" + rel, "r") as f:
        return f.read()


def _new() raises -> TextArea:
    """upstream newTextArea: prompt "> ", placeholder, focused."""
    var t = TextArea()
    t.prompt = "> "
    t.placeholder = "Hello, World!"
    t.focus()
    return t^


def _send(mut t: TextArea, s: String) raises:
    for r in s.codepoint_slices():
        t.update_key(String(r), String(r))


def _check(mut t: TextArea, name: String) raises:
    assert_equal(
        strip(t.view_styled()), _golden("testview/" + name + ".plain.golden"), name
    )


def test_cmp_ta_002_default_keymap() raises:
    """CMP-TA-002: every DefaultKeyMap field in declaration order, with keys
    and help text equal to key/default_keymap/textarea.json."""
    var js = _golden("../key/default_keymap/textarea.json")
    var km = default_key_map()
    assert_equal(len(km), 32)
    var at = -1
    for i in range(len(km)):
        var b = km[i].binding.copy()
        var chunk = '"field": "' + km[i].field + '",\n    "keys": [\n'
        var ks = b.keys()
        for j in range(len(ks)):
            chunk += '      "' + ks[j] + '"'
            chunk += ",\n" if j < len(ks) - 1 else "\n"
        chunk += '    ],\n    "keys_nil": false,\n'
        chunk += '    "help_key": "' + b.help().key + '",\n'
        chunk += '    "help_desc": "' + b.help().desc + '",\n'
        chunk += '    "enabled": true'
        var pos = js.find(chunk).or_else(-1)
        assert_true(pos > at, km[i].field)
        at = pos
        assert_true(b.enabled())


def test_cmp_ta_007_set_height_clamps() raises:
    """CMP-TA-007: SetHeight clamps to [1, MaxHeight] (MaxHeight > 0)."""
    var t = _new()
    t.max_height = 5
    t.set_height(9)
    assert_equal(t.height(), 5)
    assert_equal(t.viewport.height(), 5)
    t.set_height(0)
    assert_equal(t.height(), 1)
    t.max_height = 0
    t.set_height(40)
    assert_equal(t.height(), 40)
    t.set_height(-3)
    assert_equal(t.height(), 1)


def test_cmp_ta_008_set_width_cases() raises:
    """CMP-TA-008: TestView "set width ..." cases without a Base border."""
    var t = _new()
    t.set_width(10)
    _send(t, "12")
    _check(t, "set_width")
    t = _new()
    t.set_width(10)
    _send(t, "123")
    _check(t, "set_width_max_length_text_minus_one")
    t = _new()
    t.set_width(10)
    _send(t, "1234")
    _check(t, "set_width_max_length_text")
    t = _new()
    t.set_width(10)
    _send(t, "12345")
    _check(t, "set_width_max_length_text_plus_one")
    t = _new()
    t.max_width = 10
    t.set_width(11)
    _send(t, "1234")
    _check(t, "set_width_set_max_width")
    t = _new()
    t.set_width(6)
    _send(t, "123")
    _check(t, "set_width_min_width_minus_one")
    t = _new()
    t.set_width(7)
    _send(t, "123")
    _check(t, "set_width_min_width")
    t = _new()
    t.set_width(8)
    _send(t, "123")
    _check(t, "set_width_min_width_plus_one")
    t = _new()
    t.show_line_numbers = False
    t.set_width(0)
    _send(t, "123")
    _check(t, "set_width_min_width_no_line_numbers")
    t = _new()
    t.show_line_numbers = False
    t.prompt = ""
    t.set_width(0)
    _send(t, "123")
    _check(t, "set_width_min_width_no_line_numbers_no_prompt")


def test_cmp_ta_046_047_049_050_051_views() raises:
    """CMP-TA-046, 047, 049, 050, 051: TestView non-placeholder cases (line
    numbers, EOB char, trailing-space trim, cursor row, height rows)."""
    var t = _new()
    t.set_value("the first line")
    _check(t, "single_line")
    t = _new()
    t.set_value("the first line\nthe second line\nthe third line")
    _check(t, "multiple_lines")
    assert_equal(t.line(), 2)
    assert_equal(t.column(), 14)
    t = _new()
    t.set_value("the first line\nthe second line\nthe third line")
    t.show_line_numbers = False
    _check(t, "multipline_lines_without_line_numbers")
    t = _new()
    t.set_value("the first line\nthe second line\nthe third line")
    t.end_of_buffer = "*"
    _check(t, "multiple_lines_and_custom_end_of_buffer_character")
    t = _new()
    t.set_value("the first line")
    t.show_line_numbers = False
    t.end_of_buffer = "*"
    _check(t, "single_line_without_line_numbers_and_custom_end_of_buffer_character")


def test_cmp_ta_021_visual_lines() raises:
    """CMP-TA-021: cursorLineNumber and totalVisualLines over soft wrap."""
    var t = _new()
    t.show_line_numbers = False
    t.prompt = ""
    t.set_width(5)
    t.set_value("aaaa bbbb\nc")
    assert_equal(t._total_visual_lines(), 3)
    assert_equal(t._cursor_line_number(), 2)
    t.move_to_begin()
    assert_equal(t._cursor_line_number(), 0)
    t.update_key("down")
    assert_equal(t._cursor_line_number(), 1)


def _tall() raises -> TextArea:
    var t = _new()
    t.show_line_numbers = False
    t.prompt = ""
    t.set_width(10)
    t.set_height(4)
    var v = String()
    for i in range(20):
        v += String(i) + ("\n" if i < 19 else "")
    t.set_value(v)
    t.move_to_begin()
    return t^


def test_cmp_ta_029_page_up_down() raises:
    """CMP-TA-029: PageDown snaps to the last visible row, then moves a page;
    PageUp snaps to the top visible row, then moves a page."""
    var t = _tall()
    t.update_key("pgdown")
    assert_equal(t.line(), 3)
    t.update_key("pgdown")
    assert_equal(t.line(), 7)
    t.update_key("pgup")
    assert_equal(t.line(), t.scroll_y_offset())
    var top = t.scroll_y_offset()
    t.update_key("pgup")
    assert_equal(t.line(), top - 4 if top >= 4 else 0)
    t.update_key("pgup")
    assert_equal(t.line(), 0)


def _bordered(shown: Bool = True) raises -> TextArea:
    var t = TextArea()
    t.prompt = "> "
    t.placeholder = "Hello, World!"
    t.styles.base = Style().border(normal_border())
    t.show_line_numbers = shown
    t.focus()
    t.set_width(12)
    return t^


def test_cmp_ta_008_set_width_with_border() raises:
    """CMP-TA-008: a bordered Base style subtracts its frame from the width."""
    var t = _bordered()
    _send(t, "1")
    _check(t, "set_width_with_style")
    t = _bordered()
    _send(t, "123")
    _check(t, "set_width_with_style_max_width_minus_one")
    t = _bordered()
    _send(t, "1234")
    _check(t, "set_width_with_style_max_width")
    t = _bordered()
    _send(t, "12345")
    _check(t, "set_width_with_style_max_width_plus_one")
    t = _bordered(False)
    _send(t, "123456")
    _check(t, "set_width_without_line_numbers_with_style")
    t = _bordered(False)
    _send(t, "1234567")
    _check(t, "set_width_without_line_numbers_with_style_max_width_minus_one")
    t = _bordered(False)
    _send(t, "12345678")
    _check(t, "set_width_without_line_numbers_with_style_max_width")
    t = _bordered(False)
    _send(t, "123456789")
    _check(t, "set_width_without_line_numbers_with_style_max_width_plus_one")


def test_cmp_ta_043_clipboard_cmds() raises:
    """CMP-TA-043: ctrl+v yields a read command, ctrl+shift+c a write command
    with the selection; paste replies and errors are routed."""
    var t = _new()
    t.set_value("hello")
    assert_equal(t.update_key_cmd("ctrl+shift+c").kind, 0)
    t.update_key("ctrl+g")
    var c = t.update_key_cmd("ctrl+shift+c")
    assert_equal(c.kind, TA_WRITE_CLIPBOARD)
    assert_equal(c.text, "hello")
    assert_equal(t.update_key_cmd("ctrl+v").kind, TA_READ_CLIPBOARD)
    assert_equal(t.value(), "")
    t.update_paste("abc")
    assert_equal(t.value(), "abc")
    t.update_paste_error("boom")
    assert_equal(t.err, "boom")


def test_cmp_ta_052_cursor_base_offsets() raises:
    """CMP-TA-052: real cursor position includes the Base border."""
    var t = _bordered(False)
    t.set_virtual_cursor(False)
    _send(t, "ab")
    var p = t.cursor_position().value()
    assert_equal(p[0], 1 + 2 + 2)
    assert_equal(p[1], 1)


def test_cmp_ta_043_paste_replaces_selection() raises:
    """CMP-TA-043: paste and the Paste key delete the selection first."""
    var t = _new()
    t.show_line_numbers = False
    t.set_width(20)
    t.set_value("hello world")
    t.move_to_begin()
    for _ in range(5):
        t.update_key("shift+right")
    t.paste("HEY")
    assert_equal(t.value(), "HEY world")
    t.update_key("ctrl+g")
    t.update_key("ctrl+v")
    assert_equal(t.value(), "")


def _selection_area(h: Int) raises -> TextArea:
    var t = TextArea()
    t.show_line_numbers = False
    t.prompt = ""
    t.set_width(20)
    t.set_height(h)
    t.focus()
    return t^


def _monokai(mut t: TextArea) raises:
    var f = t.styles.copy()
    f.text = Style().foreground(color("#f7f1ff"))
    f.cursor_line = Style().background(color("#2d2a2e"))
    f.cursor_line_number = Style().foreground(color("#fce566"))
    f.line_number = Style().foreground(color("#69676c"))
    f.end_of_buffer = Style().foreground(color("#69676c"))
    f.placeholder = Style().foreground(color("#8b888f"))
    f.prompt = Style().foreground(color("#948ae3"))
    f.selection = Style().background(color("#5ad4e6")).foreground(color("#222222"))
    t.styles = f.copy()


def test_cmp_ta_048_selection_default_style() raises:
    """CMP-TA-048: selection splits the row into before/selected/after with
    the default Selection background; byte-exact against the raw golden."""
    var t = _selection_area(3)
    t.set_value("hello")
    t.cursor_start()
    for _ in range(3):
        t.update_key("shift+right")
    assert_equal(t.view_styled(), _golden("selection_default_style.golden"))
    assert_equal(
        strip(t.view_styled()), _golden("selection_default_style.plain.golden")
    )


def test_cmp_ta_048_selection_explicit_styles() raises:
    """CMP-TA-048: multi-line and select-all painting with explicit styles;
    the selection takes precedence over the cursor on its rows."""
    var t = _selection_area(4)
    _monokai(t)
    t.set_value("hello world\nsecond line\nthird")
    t.move_to_begin()
    var keys = String(
        "shift+right shift+right shift+right ctrl+shift+right shift+down shift+down"
        " shift+left"
    ).split(" ")
    for i in range(len(keys)):
        t.update_key(String(keys[i]))
    assert_equal(t.view_styled(), _golden("selection_multiline_explicit.golden"))
    t.update_key("X", "X")
    t.update_key("ctrl+g")
    assert_equal(t.view_styled(), _golden("selection_all_explicit.golden"))


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
