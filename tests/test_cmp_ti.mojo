"""CMP-TI-001..019, 042, 022, 027, 028, 033..036, 041: textinput editing, overflow
window, echo modes, char limit, placeholder and view, against
tests/goldens/bubbles/textinput (charmbracelet/bubbles@1deada9, D16)."""

from std.collections import Dict
from std.testing import TestSuite, assert_equal, assert_true

from tui.bubbles import ECHO_NONE, ECHO_PASSWORD, TextInput
from tui.bubbles.textinput import Validator, blink, paste, runes_of
from tui.bubbles.cursor import InitialBlinkMsg
from tui.term.seq import strip

from tests.bubbles_textinput_data import (
    char_limit_steps,
    edit_delete_before_after_steps,
    edit_delete_before_mid_steps,
    edit_delete_char_steps,
    edit_delete_word_backward_steps,
    edit_delete_word_forward_steps,
    edit_line_start_end_steps,
    edit_password_delete_word_forward_steps,
    edit_password_word_ops_steps,
    edit_tab_without_suggestion_steps,
    edit_word_motion_steps,
    overflow_window_steps,
    plain_views,
    suggestions_steps,
    typing_and_paste_steps,
)

comptime F = 5


def snap(mut t: TextInput, rows: List[String], i: Int) raises:
    var tag = rows[i * F]
    assert_equal(t.value(), rows[i * F + 1], tag + " value")
    assert_equal(String(t.position()), rows[i * F + 2], tag + " position")
    assert_equal(strip(t.view()), rows[i * F + 5 - 1], tag + " view")


def new_focused() raises -> TextInput:
    var t = TextInput()
    _ = t.focus()
    return t^


def replay(
    rows: List[String], init: String, pos: Int, keys: String, echo: Int = 0
) raises:
    var t = new_focused()
    t.echo_mode = echo
    t.set_value(init)
    t.set_cursor(pos)
    snap(t, rows, 0)
    var ks = keys.split(" ")
    for i in range(len(ks)):
        t.update_key(String(ks[i]))
        snap(t, rows, i + 1)


def test_cmp_ti_edit_sequences() raises:
    """CMP-TI-014..019, 022, 027: key sequences, value/position/view each step."""
    replay(
        edit_delete_char_steps(),
        "hello",
        5,
        "backspace backspace ctrl+h left delete ctrl+d home backspace delete",
    )
    replay(
        edit_word_motion_steps(),
        "foo  bar baz",
        12,
        "alt+left alt+b ctrl+left alt+left alt+right alt+f ctrl+right ctrl+right",
    )
    replay(
        edit_delete_word_backward_steps(),
        "one two   three",
        15,
        "alt+backspace ctrl+w ctrl+backspace ctrl+w",
    )
    replay(
        edit_delete_word_forward_steps(),
        "one two   three",
        0,
        "alt+delete alt+d ctrl+delete alt+d",
    )
    replay(
        edit_delete_before_after_steps(),
        "hello world",
        5,
        "ctrl+k ctrl+a ctrl+e ctrl+u",
    )
    replay(edit_delete_before_mid_steps(), "hello world", 6, "ctrl+u")
    replay(
        edit_line_start_end_steps(),
        "abc",
        1,
        "ctrl+a ctrl+e home end ctrl+b ctrl+f right",
    )
    replay(edit_tab_without_suggestion_steps(), "abc", 3, "tab")
    replay(
        edit_password_word_ops_steps(),
        "one two three",
        7,
        "alt+left alt+right ctrl+w",
        ECHO_PASSWORD,
    )
    replay(
        edit_password_delete_word_forward_steps(),
        "one two three",
        4,
        "alt+d",
        ECHO_PASSWORD,
    )


def test_cmp_ti_overflow_window() raises:
    """CMP-TI-012, 013, 035: window moves through a 3x-width value."""
    var rows = overflow_window_steps()
    var t = new_focused()
    t.set_width(10)
    t.set_value("abcdefghij世界klmnopqrstuvwxyz0123")
    snap(t, rows, 0)
    var i = 1
    for _ in range(34):
        t.update_key("left")
        snap(t, rows, i)
        i += 1
    for _ in range(34):
        t.update_key("right")
        snap(t, rows, i)
        i += 1
    t.update_key("home")
    snap(t, rows, i)
    i += 1
    t.update_key("end")
    snap(t, rows, i)


def bad_byte() -> String:
    var b = List[UInt8]()
    b.append(0xFF)
    return String(unsafe_from_utf8=Span(b))


def test_cmp_ti_typing_paste_and_char_limit() raises:
    """CMP-TI-004, 005, 006, 009, 011: typing, sanitised paste, CharLimit."""
    var rows = typing_and_paste_steps()
    var t = new_focused()
    snap(t, rows, 0)
    var i = 1
    var typed = runes_of("héllo 世界")
    for ti in range(len(typed)):
        var r = typed[ti]
        t.update_key(r, r)
        snap(t, rows, i)
        i += 1
    t.insert_text("\ta\r\nb\x1bc" + bad_byte() + "d")
    snap(t, rows, i)
    i += 1
    t.set_cursor(0)
    t.insert_text("<<")
    snap(t, rows, i)
    i += 1
    t.set_value("x\ty\nz")
    snap(t, rows, i)
    i += 1
    t.reset()
    snap(t, rows, i)
    var cl = char_limit_steps()
    var c = new_focused()
    c.char_limit = 5
    snap(c, cl, 0)
    i = 1
    var typed2 = runes_of("abcdefg")
    for ti in range(len(typed2)):
        var r2 = typed2[ti]
        c.update_key(r2, r2)
        snap(c, cl, i)
        i += 1
    c.set_cursor(2)
    c.insert_text("XYZ")
    snap(c, cl, i)
    i += 1
    c.update_key("backspace")
    c.insert_text("XYZ")
    snap(c, cl, i)
    i += 1
    c.set_value("0123456789")
    snap(c, cl, i)


def load_plain() -> Dict[String, String]:
    var raw = plain_views()
    var d = Dict[String, String]()
    for i in range(0, len(raw), 2):
        d[raw[i]] = raw[i + 1]
    return d^


def view_is(mut t: TextInput, name: String, gs: Dict[String, String]) raises:
    assert_true(name in gs, "missing golden " + name)
    assert_equal(strip(t.view()), gs[name], name)


def test_cmp_ti_static_views() raises:
    """CMP-TI-001, 028, 033..036, 041: values, prompt, echo modes."""
    var gs = load_plain()
    var t = new_focused()
    view_is(t, "empty_focused", gs)
    t.set_value("hello world")
    view_is(t, "value_focused_cursor_end", gs)
    t.set_cursor(6)
    view_is(t, "value_focused_cursor_mid", gs)
    t.set_width(20)
    view_is(t, "value_focused_width20", gs)
    t.cursor_end()
    view_is(t, "value_focused_width20_end", gs)
    t.blur()
    view_is(t, "value_blurred_width20", gs)
    var p = new_focused()
    p.prompt = "$ "
    p.set_value("ls -la")
    view_is(p, "custom_prompt", gs)
    var modes = List[Int]()
    modes.append(ECHO_PASSWORD)
    modes.append(ECHO_NONE)
    var names = List[String]()
    names.append("echo_password")
    names.append("echo_none")
    for k in range(2):
        var e = new_focused()
        e.echo_mode = modes[k]
        e.set_value("pa世ss")
        view_is(e, names[k] + "_end", gs)
        e.set_cursor(2)
        view_is(e, names[k] + "_mid", gs)
    var c = new_focused()
    c.echo_mode = ECHO_PASSWORD
    c.echo_character = "•"
    c.set_value("secret")
    view_is(c, "echo_password_custom_char", gs)
    var l = new_focused()
    l.char_limit = 5
    l.set_value("0123456789")
    l.set_width(8)
    view_is(l, "char_limit_view", gs)


def test_cmp_ti_placeholders() raises:
    """CMP-TI-033..038: placeholder views, incl. upstream's CJK quirks."""
    var gs = load_plain()
    var names = List[String]()
    names.append("ascii")
    names.append("cjk")
    names.append("cjk_long")
    var texts = List[String]()
    texts.append("Type something here...")
    texts.append("输入消息...")
    texts.append("作業ディレクトリを指定してください")
    var widths = List[Int]()
    widths.append(0)
    widths.append(10)
    widths.append(20)
    widths.append(32)
    for n in range(3):
        for w in widths:
            for f in range(2):
                var t = TextInput()
                if f == 0:
                    _ = t.focus()
                t.placeholder = texts[n]
                t.set_width(w)
                var tag = String(w)
                if w < 10:
                    tag = "0" + tag.copy()
                var st = "focused" if f == 0 else "blurred"
                view_is(t, "placeholder_" + names[n] + "_w" + tag + "_" + st, gs)


def sug_snap(mut t: TextInput, rows: List[String], i: Int) raises:
    var b = i * 6
    var tag = rows[b]
    assert_equal(t.value(), rows[b + 1], tag + " value")
    assert_equal("|".join(t.matched_suggestions()), rows[b + 2], tag + " matched")
    assert_equal(String(t.current_suggestion_index()), rows[b + 3], tag + " index")
    assert_equal(t.current_suggestion(), rows[b + 4], tag + " current")
    assert_equal(strip(t.view()), rows[b + 5], tag + " view")


def test_cmp_ti_suggestions() raises:
    """CMP-TI-021, 024, 030, 031, 032, 034: prefix matches, wrap-around
    navigation, accept with tab, blurred input hides the completion."""
    var rows = suggestions_steps()
    var t = new_focused()
    t.show_suggestions = True
    var sugs = List[String]()
    sugs.append("apple")
    sugs.append("Apricot")
    sugs.append("banana")
    sugs.append("application")
    sugs.append("ap")
    t.set_suggestions(sugs)
    sug_snap(t, rows, 0)
    t.update_key("a", "a")
    sug_snap(t, rows, 1)
    t.update_key("p", "p")
    sug_snap(t, rows, 2)
    var i = 3
    var keys = String("down down down down ctrl+p up").split(" ")
    for k in keys:
        t.update_key(String(k))
        sug_snap(t, rows, i)
        i += 1
    t.blur()
    sug_snap(t, rows, i)
    i += 1
    _ = t.focus()
    t.update_key("tab")
    sug_snap(t, rows, i)
    i += 1
    t.update_key("x", "x")
    sug_snap(t, rows, i)
    i += 1
    t.set_value("")
    t.update_key("B", "B")
    sug_snap(t, rows, i)
    # A value set programmatically does not recompute matches (CMP-TI-024).
    var c = new_focused()
    c.show_suggestions = True
    var one = List[String]()
    one.append("charmbracelet")
    c.set_suggestions(one)
    c.set_value("char")
    assert_equal(strip(c.view()), "> char ")


def test_cmp_ti_real_cursor() raises:
    """CMP-TI-020, 039, 040: unfocused update is a no-op; real cursor cells."""
    var u = TextInput()
    u.update_key("a", "a")
    assert_equal(u.value(), "")
    var v = new_focused()
    v.set_value("abc")
    assert_true(v.cursor_position() is None, "virtual cursor on")
    var a = new_focused()
    a.set_virtual_cursor(False)
    a.set_value("abc")
    a.set_cursor(3)
    assert_equal(a.cursor_position().value()[0], 5)
    var c = new_focused()
    c.set_virtual_cursor(False)
    c.set_value("世界abc")
    c.set_cursor(2)
    assert_equal(c.cursor_position().value()[0], 4)
    var w = new_focused()
    w.set_virtual_cursor(False)
    w.set_width(4)
    w.set_value("abcdefghij")
    w.set_cursor(10)
    assert_equal(w.cursor_position().value()[0], 6)
    var n = TextInput()
    n.set_virtual_cursor(False)
    assert_true(n.cursor_position() is None, "unfocused")
    var off = new_focused()
    off.set_virtual_cursor(False)
    off.set_value("no virtual cursor")
    assert_equal(strip(off.view()), "> no virtual cursor ")


def test_cmp_ti_029_validate() raises:
    """CMP-TI-029: Validate error lands in err, never blocks the edit
    (golden textinput/validate.json)."""
    var t = new_focused()
    t.validate = Validator.reject_chars("0123456789", "digits not allowed")
    assert_equal(t.err, "")
    t.update_key("a", "a")
    t.update_key("b", "b")
    assert_equal(t.err, "")
    t.update_key("1", "1")
    assert_equal(t.value(), "ab1")
    assert_equal(t.position(), 3)
    assert_equal(t.err, "digits not allowed")
    t.update_key("backspace")
    assert_equal(t.value(), "ab")
    assert_equal(t.err, "")
    t.set_value("9")
    assert_equal(t.value(), "9")
    assert_equal(t.position(), 1)
    assert_equal(t.err, "digits not allowed")


def test_cmp_ti_042_package_level_blink_and_paste() raises:
    """CMP-TI-042: package-level Blink() is the cursor's initial-blink
    message; Paste() yields the text message or the error message."""
    var m = blink()
    _ = m^
    var t = TextInput()
    _ = t.focus()
    t.handle_paste_result(paste("hello"))
    assert_equal(t.value(), "hello")
    t.handle_paste_result(paste("", "no clipboard"))
    assert_equal(t.err, "no clipboard")
    assert_equal(t.value(), "hello")


def test_cmp_ti_026_cursor_shown_and_blink_rescheduled_on_move() raises:
    """CMP-TI-026: a position change in blink mode shows the cursor and
    schedules a new blink; no move or a hidden cursor schedules nothing; blink
    messages are forwarded to the virtual cursor."""
    var t = new_focused()
    t.set_value("abc")
    var cmd = t.update_key_cmd("left")
    assert_true(cmd is not None)
    assert_equal(t.position(), 2)
    assert_true(not t._cursor.is_blinked)
    # Toggle the cursor to blinked via its own message, then move again.
    var c = cmd.value().copy()
    var next = t.update_blink(c.id, c.tag)
    assert_true(next is not None)
    assert_true(t._cursor.is_blinked)
    var moved = t.update_key_cmd("left")
    assert_true(moved is not None)
    assert_true(not t._cursor.is_blinked)
    # Stale tag is ignored.
    assert_true(t.update_blink(c.id, c.tag) is None)
    # Home then home: the second does not move, so no command.
    _ = t.update_key_cmd("home")
    assert_true(t.update_key_cmd("home") is None)
    # Virtual cursor off: never a blink command.
    var v = new_focused()
    v.set_virtual_cursor(False)
    v.set_value("abc")
    assert_true(v.update_key_cmd("left") is None)


def test_cmp_ti_008_010_focus_blur_width() raises:
    """CMP-TI-008, 010: Focus returns the cursor command, Blur clears focus,
    width 0 is unlimited and excludes the prompt."""
    var t = TextInput()
    assert_true(not t.focused())
    var cmd = t.focus()
    assert_true(cmd is not None)
    assert_true(t.focused())
    t.blur()
    assert_true(not t.focused())
    assert_equal(t.width(), 0)
    t.set_value("abcdefghij")
    t.set_width(4)
    assert_equal(t.width(), 4)
    t.set_width(0)
    assert_equal(t.width(), 0)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
