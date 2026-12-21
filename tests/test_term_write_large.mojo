"""Regression: write_fd chunking past the 4 KiB stack buffer.

The chunk copy used the absolute `written` offset into a 4096-byte
stack buffer, smashing the stack (segfault) on payloads over one
chunk — found via vhs HTML output.
"""

from std.testing import TestSuite, assert_equal, assert_true

from tui.term.tty import pipe_fds, poll_fd, read_fd, write_fd


def test_write_fd_large_payload() raises:
    var fds = pipe_fds()
    var payload = String()
    for i in range(3000):
        payload += String(i % 10)
    assert_equal(payload.byte_length(), 3000)
    var big = String()
    for _ in range(4):
        big += payload
    assert_equal(big.byte_length(), 12000)
    var written = write_fd(fds[1], big)
    assert_equal(written, 12000)
    var acc = List[UInt8]()
    while len(acc) < 12000:
        if poll_fd(fds[0], 100) <= 0:
            break
        var n = read_fd(fds[0], acc)
        assert_true(n > 0)
    assert_equal(len(acc), 12000)
    assert_equal(String(unsafe_from_utf8=Span[UInt8](acc)), big)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
