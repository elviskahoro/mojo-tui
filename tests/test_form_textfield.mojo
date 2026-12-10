"""FORM-082..084, 096, 100: Input/Text key handling and validation."""

from std.testing import TestSuite, assert_equal, assert_true, assert_false

from tui.huh.textfield import (
    editor_argv,
    editor_file_pattern,
    get_editor,
    TextFieldState,
    TF_INPUT,
    TF_TEXT,
    TF_NONE,
    TF_NEXT_FIELD,
    TF_PREV_FIELD,
)


def test_form_082_typing_updates_value() raises:
    """FORM-082: typed characters show up in the value at once."""
    var f = TextFieldState()
    _ = f.type_text("a")
    _ = f.type_text("é")
    assert_equal(f.value, "aé")


def test_form_044_paste_not_duplicated() raises:
    """FORM-044: pasted text is applied exactly once."""
    var f = TextFieldState()
    _ = f.type_text("hello")
    assert_equal(f.value, "hello")


def test_form_083_input_prev_skips_validation() raises:
    """FORM-083: Input Prev emits PrevField without validating."""
    var f = TextFieldState(TF_INPUT)
    f.min_len = 3
    assert_equal(f.key_prev(), TF_PREV_FIELD)
    assert_false(f.err)


def test_form_083_next_validates() raises:
    """FORM-083: Next errors until the value is valid; typing clears err."""
    var f = TextFieldState(TF_INPUT)
    f.min_len = 2
    assert_equal(f.key_next(), TF_NONE)
    assert_true(f.err)
    _ = f.type_text("ab")
    assert_false(f.err)
    assert_equal(f.key_next(), TF_NEXT_FIELD)


def test_form_096_text_prev_validates() raises:
    """FORM-096: Text Prev stays on error."""
    var f = TextFieldState(TF_TEXT)
    f.min_len = 1
    assert_equal(f.key_prev(), TF_NONE)
    assert_true(f.err)
    _ = f.type_text("x")
    assert_equal(f.key_prev(), TF_PREV_FIELD)


def test_form_084_blur_validates() raises:
    """FORM-084, FORM-100: blur validates into err."""
    var f = TextFieldState()
    f.max_len = 2
    f.focus()
    _ = f.type_text("abc")
    f.blur()
    assert_true(f.err)
    assert_false(f.focused)


def test_form_char_limit_counts_runes() raises:
    """Char limit truncates by runes (FORM-177 / D6)."""
    var f = TextFieldState()
    f.char_limit = 3
    _ = f.type_text("日本語です")
    assert_equal(f.value, "日本語")


def test_form_094_095_editor_helpers() raises:
    """FORM-094: $EDITOR words, nano by default, a leading `.` stripped from
    the extension; FORM-095: the process line ends with the temp file."""
    var e = get_editor("code -w --new")
    assert_equal(e[0], "code")
    assert_equal(len(e[1]), 2)
    assert_equal(e[1][0], "-w")
    var d = get_editor("")
    assert_equal(d[0], "nano")
    assert_equal(len(d[1]), 0)
    assert_equal(editor_file_pattern(".md"), "*.md")
    assert_equal(editor_file_pattern("txt"), "*.txt")
    var argv = editor_argv("vim", e[1], "/tmp/x.md")
    assert_equal(len(argv), 4)
    assert_equal(argv[3], "/tmp/x.md")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
