"""RT-104, RT-107, RT-116, RT-117, RT-160 (non-tty half), RT-161: the
renderer-side and output-buffer parts of the runtime requirements.

The program-loop halves (RT-100 event conversion, RT-102 on_mouse, the full
in-memory run of RT-160, wiring ModeReportMsg/ColorProfileMsg from the loop
into the renderer) need the W3.6 integration of Program with the cursed
renderer and are NOT covered here; see the PR description."""

from std.testing import TestSuite, assert_equal, assert_false, assert_true

from tui.term.cellcolor import PROFILE_ASCII, PROFILE_TRUE_COLOR
from tui.term.screen import Environ
from tui.term.tty import close_fd, drain_fd, pipe_fds
from tui.tea.renderer import CursedRenderer, View, new_cursed_renderer
from tui.tea.terminal import (
    TerminalSession,
    read_clipboard_seq,
    request_background_color_seq,
    request_cursor_color_seq,
    request_foreground_color_seq,
    set_clipboard_seq,
)
from tui.tea.ticker import FrameTicker


def _renderer() raises -> CursedRenderer:
    var env = Environ(term="xterm-256color")
    var r = new_cursed_renderer(env, 20, 5)
    r.set_no_input(True)
    r.set_optimizations(False, False, True)
    r.set_color_profile(PROFILE_TRUE_COLOR)
    r.resize(20, 5)
    r.start()
    return r^


def _frames(mut r: CursedRenderer) raises -> String:
    r.render(View("one"))
    _ = r.flush(False)
    r.render(View("two"))
    _ = r.flush(False)
    return r.take_output()


def test_rt_104_mode_2026_reset_enables_sync() raises:
    """RT-104: ModeReport 2026 with value Reset enables synchronized
    updates; other values (Set, NotRecognized) and modes do not."""
    var r = _renderer()
    r.handle_mode_report(2026, 1)  # Set: not Reset
    r.handle_mode_report(2026, 0)
    r.handle_mode_report(2004, 2)
    assert_false(r.syncd_updates)
    assert_false("\x1b[?2026h" in _frames(r))
    r.handle_mode_report(2026, 2)  # Reset
    assert_true(r.syncd_updates)
    r.render(View("three"))
    _ = r.flush(False)
    var out = r.take_output()
    assert_true("\x1b[?2026h" in out)
    assert_true("\x1b[?2026l" in out)


def test_rt_105_mode_2027_switches_to_grapheme() raises:
    """RT-105 (renderer half): 2027 Reset/Set/PermanentlySet emit
    enable-2027; NotRecognized does not."""
    var r = _renderer()
    r.handle_mode_report(2027, 0)
    assert_false("\x1b[?2027h" in r.take_output())
    r.handle_mode_report(2027, 2)
    r.render(View("x"))
    _ = r.flush(False)
    assert_true("\x1b[?2027h" in r.take_output())


def test_rt_107_profile_applies_before_next_frame() raises:
    """RT-107 (renderer half): the profile set from a ColorProfileMsg takes
    effect for the next frame; TrueColor emits SGR, Ascii emits none."""
    var styled = "\x1b[38;2;255;0;0mred\x1b[m"
    var r = _renderer()
    r.render(View(styled))
    _ = r.flush(False)
    assert_true("38;2;255;0;0" in r.take_output())
    var r2 = _renderer()
    r2.set_color_profile(PROFILE_ASCII)
    r2.render(View(styled))
    _ = r2.flush(False)
    var plain = r2.take_output()
    assert_false("38;2" in plain)
    assert_true("red" in plain)


def test_rt_161_deterministic_output() raises:
    """RT-161: the same view sequence under the same env and size yields
    byte-identical output."""
    var a = _renderer()
    var b = _renderer()
    var oa = _frames(a)
    var ob = _frames(b)
    assert_true(oa.byte_length() > 0)
    assert_equal(oa, ob)


def test_rt_116_output_buffer_flushed_on_flush() raises:
    """RT-116: queued query/raw writes sit in an output buffer until the
    flush (next render tick / restore), then reach the output in order."""
    var p = pipe_fds()
    var s = TerminalSession(-1, p[1])
    s.queue_out(read_clipboard_seq())
    s.queue_out(set_clipboard_seq("success"))
    assert_equal(drain_fd(p[0], 30), "")  # nothing written before the flush
    s.flush()
    assert_equal(
        drain_fd(p[0], 200), read_clipboard_seq() + set_clipboard_seq("success")
    )
    assert_equal(s.pending_out, "")
    close_fd(p[0])
    close_fd(p[1])


def test_rt_116_write_wakes_parked_renderer() raises:
    """RT-116: activity wakes a parked renderer ticker."""
    var t = FrameTicker(60, 0)
    var now = 0
    # park after enough idle ticks
    for _ in range(100):
        now += t.period_ns
        t.fire(now, False)
        if t.parked_:
            break
    assert_true(t.parked_)
    t.wake()
    assert_true(t.wake_pending())


def _golden(rel: String) raises -> String:
    with open(
        "tests/goldens/bubbletea/upstream/testdata/TestClearMsg/" + rel, "r"
    ) as f:
        return f.read()


def test_rt_117_clipboard_golden_tail() raises:
    """RT-117: the queries and writes of read_set_clipboard.golden and
    bg_fg_cur_color.golden are byte-identical to the tail the port's
    sequence builders produce (the golden prefix is the renderer's startup
    output, covered by test_w37_renderer.mojo)."""
    assert_true(
        _golden("read_set_clipboard.golden").endswith(
            read_clipboard_seq() + set_clipboard_seq("success")
        )
    )
    assert_true(
        _golden("bg_fg_cur_color.golden").endswith(
            request_foreground_color_seq()
            + request_background_color_seq()
            + request_cursor_color_seq()
        )
    )


def test_rt_160_non_tty_session_is_not_raw() raises:
    """RT-160 (session half): with in-memory (non-tty) input and output no
    raw mode is entered and output is captured in the writer."""
    var inp = pipe_fds()
    var out = pipe_fds()
    var s = TerminalSession(inp[0], out[1])
    assert_false(s.input_is_tty)
    assert_false(s.output_is_tty)
    assert_false(s.raw_active)
    s.queue_out("hello")
    s.flush()
    assert_equal(drain_fd(out[0], 200), "hello")
    close_fd(inp[0])
    close_fd(inp[1])
    close_fd(out[0])
    close_fd(out[1])


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
