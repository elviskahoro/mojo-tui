"""RT-109, RT-110: OSC 52 clipboard write and read sequences."""

from std.testing import TestSuite, assert_equal

from tui.tea.terminal import (
    read_clipboard_seq,
    read_primary_clipboard_seq,
    set_clipboard_seq,
    set_primary_clipboard_seq,
)


def test_rt_109_set_clipboard() raises:
    """RT-109: 'c' for the system clipboard, 'p' for the primary one."""
    assert_equal(set_clipboard_seq("hello"), "\x1b]52;c;aGVsbG8=\x07")
    assert_equal(set_primary_clipboard_seq("hi"), "\x1b]52;p;aGk=\x07")


def test_rt_110_read_clipboard() raises:
    """RT-110: the query payload is `?`."""
    assert_equal(read_clipboard_seq(), "\x1b]52;c;?\x07")
    assert_equal(read_primary_clipboard_seq(), "\x1b]52;p;?\x07")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
