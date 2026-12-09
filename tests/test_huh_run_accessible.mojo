"""FORM-003, FORM-021: a form built under TERM=dumb runs in accessible mode
on plain streams: answers are read from the input fd, prompts written to the
output fd, with no raw mode or redraw sequences (FORM-210)."""

from std.os import setenv
from std.testing import TestSuite, assert_equal, assert_true

from tui.huh.form import Form, FormField
from tui.huh.run import run_tty
from tui.term.tty import close_fd, drain_fd, pipe_fds, write_fd


def _form() -> Form:
    var g = List[FormField]()
    var name = FormField.input("name")
    name.title = "Name"
    g.append(name^)
    var ok = FormField.confirm_field("ok")
    ok.title = "Proceed?"
    g.append(ok^)
    var gs = List[List[FormField]]()
    gs.append(g^)
    return Form(gs^)


def test_accessible_run_reads_and_writes_plain_streams() raises:
    _ = setenv("TERM", "dumb", True)
    var f = _form()
    var reference = _form()
    _ = setenv("TERM", "xterm-256color", True)
    assert_true(f.accessible)

    var answers = "Ada\ny\n"
    var inp = pipe_fds()
    var out = pipe_fds()
    _ = write_fd(inp[1], answers)
    close_fd(inp[1])
    assert_true(run_tty(f, inp[0], out[1]))
    close_fd(out[1])
    var transcript = drain_fd(out[0], 200)
    close_fd(inp[0])
    close_fd(out[0])

    var expected = String()
    var err = reference.run_accessible(answers, expected)
    assert_equal(err, "")
    assert_equal(transcript, expected)
    assert_true("\x1b[" not in transcript)
    assert_equal(f.groups[0][0].value(), "Ada")
    assert_equal(f.groups[0][1].value(), "true")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
