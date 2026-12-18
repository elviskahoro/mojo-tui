"""RT-108, RT-109, RT-110: keyboard-enhancement flags and OSC 52 clipboard
sequences."""

from std.testing import TestSuite, assert_equal, assert_false, assert_true

from tui.tea.messages import KeyboardEnhancementsMsg, profile_after_capability
from tui.tea.terminal import (
    request_background_color_seq,
    request_capability_seq,
    request_cursor_color_seq,
    request_cursor_position_seq,
    request_foreground_color_seq,
    request_program_status_support_seq,
    request_terminal_version_seq,
    read_clipboard_seq,
    read_primary_clipboard_seq,
    set_clipboard_seq,
    set_primary_clipboard_seq,
)


def test_rt_109_set_clipboard() raises:
    """RT-109: 'c' for the system clipboard, 'p' for the primary one."""
    assert_equal(set_clipboard_seq("hi there"), "\x1b]52;c;aGkgdGhlcmU=\x07")
    assert_equal(set_clipboard_seq("hello"), "\x1b]52;c;aGVsbG8=\x07")
    assert_equal(set_primary_clipboard_seq("hi"), "\x1b]52;p;aGk=\x07")


def test_rt_110_read_clipboard() raises:
    """RT-110: the query payload is `?`."""
    assert_equal(read_clipboard_seq(), "\x1b]52;c;?\x07")
    assert_equal(read_primary_clipboard_seq(), "\x1b]52;p;?\x07")


def test_rt_108_keyboard_enhancements_flags() raises:
    """RT-108: disambiguation is flags>0; 2/4/8/16 are the other four."""
    var none = KeyboardEnhancementsMsg(0)
    assert_false(none.supports_key_disambiguation())
    var m = KeyboardEnhancementsMsg(1 | 2 | 8)
    assert_true(m.supports_key_disambiguation())
    assert_true(m.supports_event_types())
    assert_false(m.supports_alternate_keys())
    assert_true(m.supports_all_keys_as_escape_codes())
    assert_false(m.supports_associated_text())
    assert_true(KeyboardEnhancementsMsg(16).supports_associated_text())


def test_rt_103_capability_upgrades_profile() raises:
    """RT-103: RGB and Tc upgrade to TrueColor (5); others change nothing."""
    assert_equal(profile_after_capability(3, "RGB"), 5)
    assert_equal(profile_after_capability(4, "Tc"), 5)
    assert_equal(profile_after_capability(5, "RGB"), 5)
    assert_equal(profile_after_capability(3, "Su"), 3)


def test_rt_111_115_query_sequences() raises:
    """RT-111, RT-112, RT-113, RT-114, RT-115: the query bytes of tests/goldens/bubbletea/query.
    """
    assert_equal(request_background_color_seq(), "\x1b]11;?\x07")
    assert_equal(request_foreground_color_seq(), "\x1b]10;?\x07")
    assert_equal(request_cursor_color_seq(), "\x1b]12;?\x07")
    assert_equal(request_cursor_position_seq(), "\x1b[6n")
    assert_equal(request_terminal_version_seq(), "\x1b[>q")
    assert_equal(request_capability_seq("RGB"), "\x1bP+q524742\x1b\\")
    assert_equal(request_program_status_support_seq(), "\x1b]7501;?\x07")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
