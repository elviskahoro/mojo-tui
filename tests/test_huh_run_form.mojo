"""FORM-020..024: running a form on streams: a result string (`user aborted`,
`timeout`), a deadline, and raw key bytes piped in when the input is not a
terminal."""

from std.os import setenv
from std.testing import TestSuite, assert_equal, assert_true

from tui.huh.form import Form, FormField
from tui.huh.run import run_form
from tui.term.tty import close_fd, pipe_fds, write_fd


def _form() -> Form:
    var g = List[FormField]()
    var name = FormField.input("name")
    name.title = "Name"
    g.append(name^)
    var gs = List[List[FormField]]()
    gs.append(g^)
    return Form(gs^)


def test_form_completes_from_piped_keys() raises:
    """Typed text and enter complete the form; the result is empty."""
    var f = _form()
    var inp = pipe_fds()
    var out = pipe_fds()
    _ = write_fd(inp[1], "Ada\r")
    assert_equal(run_form(f, inp[0], out[1]), "")
    assert_equal(f.groups[0][0].value(), "Ada")
    close_fd(inp[0])
    close_fd(inp[1])
    close_fd(out[0])
    close_fd(out[1])


def test_form_024_ctrl_c_is_user_aborted() raises:
    """FORM-024/025: ctrl+c aborts and the result says so."""
    var f = _form()
    var inp = pipe_fds()
    var out = pipe_fds()
    _ = write_fd(inp[1], "\x03")
    assert_equal(run_form(f, inp[0], out[1]), "user aborted")
    close_fd(inp[0])
    close_fd(inp[1])
    close_fd(out[0])
    close_fd(out[1])


def test_form_end_of_input_is_user_aborted() raises:
    """Nobody can answer once input ends, so the form aborts."""
    var f = _form()
    var inp = pipe_fds()
    var out = pipe_fds()
    close_fd(inp[1])
    assert_equal(run_form(f, inp[0], out[1]), "user aborted")
    close_fd(inp[0])
    close_fd(out[0])
    close_fd(out[1])


def test_form_023_024_deadline_is_timeout() raises:
    """FORM-023/024: with no input before the deadline the result is timeout."""
    var f = _form()
    var inp = pipe_fds()
    var out = pipe_fds()
    assert_equal(run_form(f, inp[0], out[1], 300), "timeout")
    close_fd(inp[0])
    close_fd(inp[1])
    close_fd(out[0])
    close_fd(out[1])


def test_form_022_timeout_unsupported_in_accessible_mode() raises:
    """FORM-022: a timeout in accessible mode fails before any prompt."""
    _ = setenv("TERM", "dumb", True)
    var f = _form()
    _ = setenv("TERM", "xterm-256color", True)
    var inp = pipe_fds()
    var out = pipe_fds()
    assert_equal(
        run_form(f, inp[0], out[1], 500),
        "timeout is not supported in accessible mode",
    )
    close_fd(inp[0])
    close_fd(inp[1])
    close_fd(out[0])
    close_fd(out[1])


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
