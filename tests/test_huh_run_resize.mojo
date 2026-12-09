"""FORM-029, FORM-030, FORM-222: the run loop reflows the form when the
terminal is resized, unless the width was set explicitly."""

from std.testing import TestSuite, assert_equal, assert_false, assert_true

from tui.huh.form import Form, FormField
from tui.huh.run import sync_window_size
from tui.term.tty import close_fd, open_pty, pipe_fds, set_window_size_fd


def _form() -> Form:
    var g = List[FormField]()
    var name = FormField.input("name")
    name.title = "Name"
    g.append(name^)
    var gs = List[List[FormField]]()
    gs.append(g^)
    return Form(gs^)


def test_resize_reflows_the_form() raises:
    var pty = open_pty()
    var f = _form()
    var w = 0
    var h = 0
    set_window_size_fd(pty[1], 40, 20)
    assert_true(sync_window_size(f, pty[1], w, h))
    assert_equal(f.width, 40)
    assert_false(sync_window_size(f, pty[1], w, h))
    set_window_size_fd(pty[1], 30, 10)
    assert_true(sync_window_size(f, pty[1], w, h))
    assert_equal(f.width, 30)
    close_fd(pty[0])
    close_fd(pty[1])


def test_explicit_width_survives_a_resize() raises:
    var pty = open_pty()
    var f = _form()
    f.set_width(50)
    var w = 0
    var h = 0
    set_window_size_fd(pty[1], 20, 10)
    assert_true(sync_window_size(f, pty[1], w, h))
    assert_equal(f.width, 50)
    close_fd(pty[0])
    close_fd(pty[1])


def test_a_pipe_has_no_size() raises:
    var p = pipe_fds()
    var f = _form()
    var w = 0
    var h = 0
    assert_false(sync_window_size(f, p[1], w, h))
    assert_equal(f.width, 80)
    close_fd(p[0])
    close_fd(p[1])


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
