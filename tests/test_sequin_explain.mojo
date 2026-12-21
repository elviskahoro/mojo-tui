"""SEQ-001..016: sequin explanations against upstream handler strings."""

from std.testing import TestSuite, assert_equal, assert_false, assert_true

from tui.sequin import explain_bytes, explain_text, go_quote_content, trim_sequence


def test_go_quote() raises:
    """SEQ-010."""
    var bs = List[UInt8]()
    for b in String("\x1b[31m").as_bytes():
        bs.append(b)
    assert_equal(go_quote_content(bs), "\\x1b[31m")
    var bs2 = List[UInt8]()
    for b in [UInt8(97), UInt8(7), UInt8(10), UInt8(92), UInt8(34)]:
        bs2.append(b)
    var bsq = chr(92)
    assert_equal(
        go_quote_content(bs2), "a" + bsq + "a" + bsq + "n" + bsq + bsq + bsq + '"'
    )


def test_trim() raises:
    """SEQ-011."""
    var bs3 = List[UInt8]()
    for b in String("\x1b[31m").as_bytes():
        bs3.append(b)
    assert_equal(trim_sequence(bs3), "31m")
    var bs4 = List[UInt8]()
    for b in String("\x1b]2;hi\x07").as_bytes():
        bs4.append(b)
    assert_equal(trim_sequence(bs4), "2;hi")


def test_text_and_ctrl() raises:
    """SEQ-001/016."""
    assert_equal(explain_text("hello", False), "Text hello\n")
    assert_true("Line feed" in explain_text("\n", False))
    assert_true("Bell" in explain_text("\x07", False))
    assert_true("Text hi" in explain_text("hi", False))


def test_sgr() raises:
    """SEQ-012."""
    var out = explain_text("\x1b[1;31m", False)
    assert_true("Bold" in out)
    assert_true("ANSI foreground color: Red" in out)
    var rgb = explain_text("\x1b[38;2;255;0;128m", False)
    assert_true("24-bit RGB foreground color: #FF0080" in rgb)
    var idx = explain_text("\x1b[48;5;196m", False)
    assert_true("ANSI256 background color: 196" in idx)
    var rst = explain_text("\x1b[m", False)
    assert_true("Reset style" in rst)


def test_cursor_screen_line_mode() raises:
    """SEQ-013."""
    assert_true("Cursor up 5" in explain_text("\x1b[5A", False))
    assert_true(
        "Set cursor position row=10 col=20" in explain_text("\x1b[10;20H", False)
    )
    assert_true("Erase entire screen" in explain_text("\x1b[2J", False))
    assert_true("Erase line right" in explain_text("\x1b[K", False))
    assert_true("Insert 3 blank lines" in explain_text("\x1b[3L", False))
    assert_true('Enable private mode "altscreen"' in explain_text("\x1b[?1049h", False))
    assert_true('Disable mode "cursor visibility"' in explain_text("\x1b[25l", False))
    assert_true("Request XT Version" in explain_text("\x1b[>0q", False))


def test_kitty_and_esc() raises:
    """SEQ-013/015."""
    assert_true("Request Kitty keyboard" in explain_text("\x1b[?u", False))
    assert_true("Save cursor" in explain_text("\x1b7", False))
    assert_true("Application Keypad" in explain_text("\x1b=", False))
    assert_true("unhandled" in explain_text("\x1b[999z", False))


def test_osc() raises:
    """SEQ-014."""
    assert_true(
        'Set window title to "hello"' in explain_text("\x1b]2;hello\x07", False)
    )
    assert_true("foreground color" in explain_text("\x1b]10;#FF0000\x07", False))
    assert_true("Request foreground color" in explain_text("\x1b]10;?\x07", False))
    assert_true(
        'Set clipboard "system" to "hello"'
        in explain_text("\x1b]52;c;aGVsbG8=\x07", False)
    )
    assert_true("Prompt start" in explain_text("\x1b]133;A\x1b\\", False))
    assert_true("invalid sequence" in explain_text("\x1b]2\x07", False))


def test_raw_mode() raises:
    """SEQ-016."""
    var raw_in = List[UInt8]()
    for b in String("\x1b[31mx").as_bytes():
        raw_in.append(b)
    var out = explain_bytes(raw_in, True)
    assert_equal(out, "\\x1b[31mx")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
