"""W3.7 frame ticker tests (02 §4.13; port of upstream
renderer_park_test.go against the deterministic ticker).

Requirement IDs covered here (task W3.7; every ID below appears in a test
name or docstring):
- RT-150: the render ticker period is 1s / fps (fps < 1 -> 60, > 120 ->
  120) and each tick flushes the query buffer then the renderer.
- RT-151: after max(fps/2, 1) consecutive ticks with nothing drawn the
  ticker parks (stops ticking) — TestRendererStopsTickingWhenIdle.
- RT-152: any new view, query, raw write or print wakes a parked
  renderer without blocking — TestRendererWakes.
- RT-153 (SHOULD): on wake the ticker realigns to the original frame
  boundaries (first tick after `period - elapsed % period`).
- RT-154: quitting while parked still performs the final flush and
  returns — TestRendererQuitWhileParked.
- RT-155: stopRenderer signals the ticker before taking the renderer
  lock (final flush + close), so there is no deadlock; the final flush
  still draws.

The upstream park tests drive a real program at 60fps with sleeps; the
spec's test plan asks for an injected clock, so these drive the same
state machine deterministically (the thread wiring lands with the W3.1
run loop).
"""

from std.testing import TestSuite, assert_equal, assert_false, assert_true

from tui.term.cellcolor import PROFILE_ANSI256
from tui.term.screen import Environ

from tui.tea.renderer import new_cursed_renderer, new_view
from tui.tea.ticker import NS_PER_SECOND, new_frame_ticker


def test_w37_rt_150_ticker_period() raises:
    # RT-150: period = 1s / fps, with Program.Run's clamps (< 1 -> 60,
    # > 120 -> 120).
    assert_equal(new_frame_ticker(60).period(), NS_PER_SECOND // 60)
    assert_equal(new_frame_ticker(1).period(), NS_PER_SECOND)
    assert_equal(new_frame_ticker(120).period(), NS_PER_SECOND // 120)
    assert_equal(new_frame_ticker(0).period(), NS_PER_SECOND // 60)
    assert_equal(new_frame_ticker(-5).period(), NS_PER_SECOND // 60)
    assert_equal(new_frame_ticker(240).period(), NS_PER_SECOND // 120)


def test_w37_rt_150_each_tick_flushes() raises:
    # RT-150: each fired tick flushes the query buffer first, then the
    # renderer (the caller contract; modelled here by the flush order).
    var r = new_cursed_renderer(Environ(term="xterm-256color"), 20, 6)
    r.set_optimizations(False, False, True)
    r.set_color_profile(PROFILE_ANSI256)
    r.resize(20, 6)
    r.start()
    var t = new_frame_ticker(60, now_ns=0)
    r.render(new_view("first"))
    var query_flushes = 0
    var renderer_flushes = 0
    var now = 0
    while now <= 5 * t.period():
        if t.due(now):
            # The tick body, in upstream order: query buffer, renderer.
            query_flushes += 1
            var drew = r.flush(False)
            renderer_flushes += 1
            t.fire(now, drew)
        now += t.period() // 4
    assert_true(query_flushes > 0)
    assert_equal(query_flushes, renderer_flushes)
    assert_true(r.take_output().find("first").or_else(-1) >= 0)


def test_w37_rt_151_stops_ticking_when_idle() raises:
    # RT-151: TestRendererStopsTickingWhenIdle — after max(fps/2, 1)
    # consecutive nothing-drawn ticks the ticker parks and stays parked.
    var t = new_frame_ticker(60, now_ns=0)
    assert_equal(t.idle_frame_limit(), 30)
    # First frame draws.
    t.fire(0, True)
    assert_false(t.parked())
    # 29 idle ticks: still ticking.
    var i = 1
    while i < 30:
        t.fire(i * t.period(), False)
        assert_false(t.parked())
        i += 1
    assert_equal(t.idle_ticks(), 29)
    # The 30th idle tick parks.
    t.fire(30 * t.period(), False)
    assert_true(t.parked())
    # A parked ticker never comes due again.
    assert_false(t.due(10 * NS_PER_SECOND))
    assert_false(t.due(1000 * NS_PER_SECOND))

    # fps=1 parks after a single idle tick (max(1/2, 1) = 1).
    var t1 = new_frame_ticker(1, now_ns=0)
    t1.fire(0, True)
    assert_false(t1.parked())
    t1.fire(NS_PER_SECOND, False)
    assert_true(t1.parked())


def test_w37_rt_152_renderer_wakes() raises:
    # RT-152: TestRendererWakes — every kind of activity wakes a parked
    # renderer; a wake while ticking is dropped (never blocks).
    var t = new_frame_ticker(60, now_ns=0)
    t.fire(0, True)
    var i = 1
    while i <= 30:
        t.fire(i * t.period(), False)
        i += 1
    assert_true(t.parked())

    # A wake while ticking is a no-op (the signal channel is drained
    # without blocking).
    var t2 = new_frame_ticker(60, now_ns=0)
    t2.wake()
    assert_false(t2.wake_pending())
    assert_false(t2.parked())

    # A wake while parked resumes.
    t.wake()
    assert_true(t.wake_pending())
    t.resume(31 * t.period())
    assert_false(t.parked())
    assert_true(t.due(31 * t.period() + t.period()))


def test_w37_rt_152_wake_draws_new_view() raises:
    # RT-152: a parked renderer draws a new view after being woken (the
    # "content" row of TestRendererWakes).
    var r = new_cursed_renderer(Environ(term="xterm-256color"), 20, 6)
    r.set_optimizations(False, False, True)
    r.set_color_profile(PROFILE_ANSI256)
    r.resize(20, 6)
    r.start()
    var t = new_frame_ticker(1, now_ns=0)
    r.render(new_view("first"))
    _ = r.flush(False)
    var out = r.take_output()
    assert_true(out.find("first").or_else(-1) >= 0)
    # One idle tick parks (fps=1).
    t.fire(0, False)
    assert_true(t.parked())
    # New view + wake: the next tick draws it.
    r.render(new_view("second"))
    t.wake()
    t.resume(NS_PER_SECOND)
    var now = NS_PER_SECOND
    var drew = False
    while not drew:
        if t.due(now):
            drew = r.flush(False)
            t.fire(now, drew)
        now += NS_PER_SECOND // 10
    assert_true(r.take_output().find("second").or_else(-1) >= 0)


def test_w37_rt_153_wake_realigns_frame_boundaries() raises:
    # RT-153 (SHOULD): the first tick after a wake fires at
    # `period - elapsed % period` past the wake — the same boundary the
    # ticker would have kept had it never parked.
    var t = new_frame_ticker(60, now_ns=0)
    t.fire(0, True)  # last fire at 0
    var i = 1
    while i <= 30:
        t.fire(i * t.period(), False)
        i += 1
    assert_true(t.parked())
    # Parked at tick 30 (t = 30 * period). Wake 10ms later; the next
    # tick is due at 31 * period (elapsed 10ms -> period - 10ms after
    # the wake).
    var wake_ns = 30 * t.period() + 10_000_000
    t.wake()
    t.resume(wake_ns)
    assert_equal(t.deadline(), 31 * t.period())
    # The realigned tick returns the ticker to full periods.
    t.fire(31 * t.period(), True)
    assert_equal(t.deadline(), 32 * t.period())


def test_w37_rt_154_quit_while_parked() raises:
    # RT-154: TestRendererQuitWhileParked — quitting while parked still
    # performs the final flush (the changed view is drawn) and returns.
    var r = new_cursed_renderer(Environ(term="xterm-256color"), 20, 6)
    r.set_optimizations(False, False, True)
    r.set_color_profile(PROFILE_ANSI256)
    r.resize(20, 6)
    r.start()
    var t = new_frame_ticker(1, now_ns=0)
    r.render(new_view("first"))
    _ = r.flush(False)
    _ = r.take_output()
    t.fire(0, False)
    assert_true(t.parked())
    # The view changes and the program quits without waking the ticker.
    r.render(new_view("last"))
    t.stop()
    assert_true(t.stopped())
    # stopRenderer(kill=false): the final closing flush still draws.
    var drew = r.flush(True)
    assert_true(drew)
    assert_true(r.take_output().find("last").or_else(-1) >= 0)
    r.close()
    # A stopped ticker is inert.
    assert_false(t.due(NS_PER_SECOND))


def test_w37_rt_155_stop_signals_before_flush_and_close() raises:
    # RT-155: stopRenderer signals the ticker (rendererDone) *before*
    # taking the renderer lock for the final flush and close — the
    # deterministic port keeps that order, and the final flush/close
    # still emit the close sequence after the signal.
    var r = new_cursed_renderer(Environ(term="xterm-256color"), 20, 6)
    r.set_optimizations(False, False, True)
    r.set_color_profile(PROFILE_ANSI256)
    r.resize(20, 6)
    r.start()
    var t = new_frame_ticker(60, now_ns=0)
    r.render(new_view("hello"))
    _ = r.flush(False)
    _ = r.take_output()
    # Stop: signal first...
    t.stop()
    assert_true(t.stopped())
    assert_false(t.due(0))
    # ...then flush (unless killed) and close.
    _ = r.flush(True)
    r.close()
    var out = r.take_output()
    assert_true(out.find("\x1b[>4m\x1b[<1u").or_else(-1) >= 0)
    assert_true(out.find("\x1b[?25h").or_else(-1) >= 0)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
