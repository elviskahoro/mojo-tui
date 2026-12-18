"""W3.4 window-size tests (spec 02 §4.5; RT-069..RT-075).

Terminal-dependent behaviour is not golden-covered (issue #20 §1), so
the size policy is driven against real pty pairs:

- RT-069: the initial size on a tty output is the queried winsize.
- RT-070: non-positive queried dims fall back to $COLUMNS/$LINES (when
  positive integers) else 80x24.
- RT-071: a failed size query raises (the caller aborts run() after
  restoring the terminal).
- RT-072: implausible sizes (negative, any dim > 4096, w*h > 1<<20)
  are dropped before filter and update — `apply_window_size` refuses
  them, so the renderer never sees them either.
- RT-073: non-tty output reports the configured dims as-is (default
  0x0), no query attempted.
- RT-074/RT-075: a WindowSizeMsg resizes the renderer (erase + stale
  latch) *before* update sees it, and after a resize no stale
  pre-resize frame is drawn — the renderer waits for the next render.

The byte-exact resize goldens (program/resize_inline.golden,
program/resize_altscreen.golden, program/resize_implausible_dropped)
pin the cursed renderer's full output stream (RT-122 mode re-emission
included) and are blocked on wave 3.1 (program loop) + 3.7 (cursed
renderer); they are listed as missing goldens in the task summary.
"""

from std.testing import TestSuite, assert_equal, assert_true

from tui.term.buffer import ScreenBuffer
from tui.term.renderer import TerminalRenderer
from tui.term.styled import StyledString
from tui.term.tty import close_fd, open_pty, set_window_size_fd
from tui.tea.terminal import (
    WindowSize,
    apply_window_size,
    is_plausible_window_size,
    query_initial_size,
    setenv_str,
    unsetenv_str,
)


def test_w34_rt_069_initial_size_queried_from_tty() raises:
    var pty = open_pty()
    set_window_size_fd(pty[1], 100, 40)
    var size = query_initial_size(pty[1], True, WindowSize(width=0, height=0))
    assert_equal(size.width, 100)
    assert_equal(size.height, 40)
    close_fd(pty[0])
    close_fd(pty[1])


def test_w34_rt_070_fallback_dimensions() raises:
    var pty = open_pty()
    # a fresh pty with winsize 0x0: non-positive dims
    set_window_size_fd(pty[1], 0, 0)

    # COLUMNS/LINES win when positive integers
    setenv_str("COLUMNS", "123")
    setenv_str("LINES", "45")
    var env_size = query_initial_size(pty[1], True, WindowSize(width=0, height=0))
    assert_equal(env_size.width, 123)
    assert_equal(env_size.height, 45)

    # garbage values are misses
    setenv_str("COLUMNS", "not-a-number")
    setenv_str("LINES", "-7")
    var bad_size = query_initial_size(pty[1], True, WindowSize(width=0, height=0))
    assert_equal(bad_size.width, 80)
    assert_equal(bad_size.height, 24)

    unsetenv_str("COLUMNS")
    unsetenv_str("LINES")
    var def_size = query_initial_size(pty[1], True, WindowSize(width=0, height=0))
    assert_equal(def_size.width, 80)
    assert_equal(def_size.height, 24)

    close_fd(pty[0])
    close_fd(pty[1])


def test_w34_rt_071_failed_query_raises() raises:
    # a closed tty fd: the query fails and must raise so run() aborts
    # (after restoring the terminal — the caller's exit path)
    var pty = open_pty()
    var slave = pty[1]
    close_fd(pty[0])
    close_fd(slave)
    var caught = False
    try:
        _ = query_initial_size(slave, True, WindowSize(width=0, height=0))
    except:
        caught = True
    assert_true(caught)


def test_w34_rt_072_plausibility_filter() raises:
    assert_true(is_plausible_window_size(80, 24))
    assert_true(is_plausible_window_size(0, 0))
    assert_true(is_plausible_window_size(4096, 1))
    assert_true(is_plausible_window_size(1024, 1024))  # exactly 1<<20 cells
    assert_true(not is_plausible_window_size(-1, 5))
    assert_true(not is_plausible_window_size(5, -1))
    assert_true(not is_plausible_window_size(4097, 1))
    assert_true(not is_plausible_window_size(1, 4097))
    assert_true(not is_plausible_window_size(1025, 1024))  # > 1<<20 cells
    assert_true(not is_plausible_window_size(5000, 1))


def test_w34_rt_073_non_tty_reports_configured_dims() raises:
    var pty = open_pty()
    var slave = pty[1]
    close_fd(pty[0])
    close_fd(slave)
    # a closed fd is not a tty: configured dims pass through as-is
    var zero = query_initial_size(slave, False, WindowSize(width=0, height=0))
    assert_equal(zero.width, 0)
    assert_equal(zero.height, 0)
    var custom = query_initial_size(slave, False, WindowSize(width=30, height=10))
    assert_equal(custom.width, 30)
    assert_equal(custom.height, 10)


def test_w34_rt_074_rt_075_resize_before_update_no_stale_frame() raises:
    # The event-loop step for a WindowSizeMsg: resize the renderer
    # before update, and never draw the stale pre-resize view.
    var r = TerminalRenderer("xterm-256color")
    r.resize(20, 6)
    var scr = ScreenBuffer(20, 6)
    var view = StyledString("before")
    view.draw(scr, scr.bounds())
    scr.render = r.render(scr.render.copy())
    r.flush()
    var frame1 = r.take_output()
    assert_true(frame1.byte_length() > 0)

    # a plausible WindowSizeMsg: renderer resized and marked stale first
    var delivered = apply_window_size(r, 12, 3)
    assert_true(delivered is not None)
    assert_equal(delivered[].width, 12)
    assert_equal(delivered[].height, 3)
    assert_equal(r.term_w, 12)
    assert_equal(r.term_h, 3)
    assert_true(r.term_resized)

    # RT-075: nothing is drawn after the resize until the next render
    assert_equal(r.take_output().byte_length(), 0)

    # the next render draws the fresh frame, not the stale one
    var scr2 = ScreenBuffer(12, 3)
    var view2 = StyledString("after")
    view2.draw(scr2, scr2.bounds())
    scr2.render = r.render(scr2.render.copy())
    r.flush()
    var frame2 = r.take_output()
    assert_true(frame2.byte_length() > 0)
    assert_true(frame2.find("after").or_else(-1) >= 0)
    assert_true(frame2.find("before").or_else(-1) < 0)

    # implausible sizes are dropped before the renderer ever sees them
    assert_true(apply_window_size(r, 5000, 1) is None)
    assert_true(apply_window_size(r, -1, 5) is None)
    assert_equal(r.term_w, 12)
    assert_equal(r.term_h, 3)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
