"""CMP-TMR-001..009, CMP-SW-001..006 and Go Duration.String() (CMP-TMR-008)."""

from std.testing import TestSuite, assert_equal, assert_true, assert_false

from tui.bubbles import (
    format_duration,
    Timer,
    TimerStartStopMsg,
    TimerTickMsg,
    Stopwatch,
    StopwatchTickMsg,
    StopwatchStartStopMsg,
    StopwatchResetMsg,
)

comptime SEC = 1_000_000_000
comptime MS = 1_000_000


def test_cmp_tmr_008_go_duration_string() raises:
    assert_equal(format_duration(0), "0s")
    assert_equal(format_duration(10 * SEC), "10s")
    assert_equal(format_duration(60 * SEC), "1m0s")
    assert_equal(format_duration(SEC + 500 * MS), "1.5s")
    assert_equal(format_duration(500 * MS), "500ms")
    assert_equal(format_duration(-500 * MS), "-500ms")
    assert_equal(format_duration(100_000), "100µs")
    assert_equal(format_duration(1_500), "1.5µs")
    assert_equal(format_duration(7), "7ns")
    assert_equal(
        format_duration(3600 * SEC + 2 * 60 * SEC + 3 * SEC + 500 * MS), "1h2m3.5s"
    )
    assert_equal(format_duration(3600 * SEC), "1h0m0s")
    assert_equal(format_duration(2 * MS + 300_000), "2.3ms")
    assert_equal(format_duration(-90 * SEC), "-1m30s")


def test_cmp_tmr_001_002_defaults() raises:
    var t = Timer(5 * SEC)
    assert_equal(t.interval_ns, SEC)
    assert_true(t.running())
    assert_false(t.timedout())
    assert_true(t.id() > 0)
    assert_false(Timer(0).running())
    assert_true(Timer(0).timedout())
    assert_equal(Timer(SEC, 250 * MS).interval_ns, 250 * MS)


def test_cmp_tmr_003_init_tick() raises:
    var t = Timer(5 * SEC)
    var e = t.init()
    assert_true(Bool(e.tick))
    assert_equal(e.tick.value().id, t.id())
    assert_equal(e.tick.value().tag, 0)
    assert_false(e.tick.value().timeout)
    assert_equal(e.delay_ns, SEC)


def test_cmp_tmr_004_start_stop() raises:
    var t = Timer(5 * SEC)
    # foreign id ignored
    var e0 = t.update_start_stop(TimerStartStopMsg(t.id() + 999, False))
    assert_false(Bool(e0.tick))
    assert_true(t.running())
    # stop: no command
    var e1 = t.update_start_stop(TimerStartStopMsg(t.id(), False))
    assert_false(Bool(e1.tick))
    assert_false(t.running())
    # stopping again is a no-op
    var e2 = t.update_start_stop(TimerStartStopMsg(t.id(), False))
    assert_false(Bool(e2.tick))
    # start resumes with a tick; id 0 is a wildcard
    var e3 = t.update_start_stop(TimerStartStopMsg(0, True))
    assert_true(Bool(e3.tick))
    assert_true(t.running())


def test_cmp_tmr_005_006_009_ticks_and_timeout() raises:
    var t = Timer(2 * SEC)
    var tick = t.init().tick.value().copy()
    var e1 = t.update_tick(tick)
    assert_equal(t.timeout_ns, SEC)
    assert_true(Bool(e1.tick))
    assert_false(Bool(e1.timeout))
    var e2 = t.update_tick(TimerTickMsg(t.id(), False, 0))
    assert_equal(t.timeout_ns, 0)
    assert_true(Bool(e2.timeout))
    assert_true(e2.tick.value().timeout)  # flag evaluated at creation
    assert_equal(e2.timeout.value().id, t.id())
    # timed out: later ticks are ignored, so the timeout fires once
    var e3 = t.update_tick(TimerTickMsg(t.id(), True, 0))
    assert_false(Bool(e3.tick))
    assert_false(Bool(e3.timeout))
    assert_equal(t.timeout_ns, 0)
    assert_equal(t.view(), "0s")


def test_cmp_tmr_005_foreign_and_stopped() raises:
    var t = Timer(3 * SEC)
    _ = t.update_tick(TimerTickMsg(t.id() + 5, False, 0))
    assert_equal(t.timeout_ns, 3 * SEC)
    _ = t.update_start_stop(TimerStartStopMsg(t.id(), False))
    _ = t.update_tick(TimerTickMsg(t.id(), False, 0))
    assert_equal(t.timeout_ns, 3 * SEC)
    assert_equal(t.view(), "3s")


def test_cmp_tmr_007_commands() raises:
    var t = Timer(SEC)
    assert_true(t.start().value().running)
    assert_false(t.stop().value().running)
    assert_false(t.toggle().value().running)  # running -> stop
    var done = Timer(0)
    assert_false(Bool(done.start()))  # cannot start a timed-out timer
    assert_true(Bool(done.stop()))


def test_cmp_tmr_overshoot_negative() raises:
    var t = Timer(300 * MS, SEC)
    _ = t.update_tick(TimerTickMsg(t.id(), False, 0))
    assert_equal(t.view(), "-700ms")


def test_cmp_sw_001_003_defaults_and_start() raises:
    var s = Stopwatch()
    assert_equal(s.interval_ns, SEC)
    assert_false(s.running())
    assert_true(s.id() > 0)
    var st = s.start()
    assert_true(st[0].running)
    assert_equal(st[0].id, s.id())
    assert_equal(st[1].delay_ns, SEC)
    assert_equal(st[1].tick.id, s.id())
    assert_false(s.stop().running)
    assert_equal(s.reset().id, s.id())


def test_cmp_sw_004_005_006_run_and_stop() raises:
    var s = Stopwatch()
    s.update_start_stop(StopwatchStartStopMsg(s.id(), True))
    assert_true(s.running())
    var nxt = s.update_tick(StopwatchTickMsg(s.id(), 0))
    assert_true(Bool(nxt))
    assert_equal(nxt.value().tick.tag, 1)
    assert_equal(s.elapsed(), SEC)
    # stale tag is ignored
    assert_false(Bool(s.update_tick(StopwatchTickMsg(s.id(), 7))))
    _ = s.update_tick(StopwatchTickMsg(s.id(), 1))
    assert_equal(s.view(), "2s")
    s.update_start_stop(StopwatchStartStopMsg(s.id(), False))
    assert_false(s.running())
    assert_equal(s.elapsed(), 2 * SEC)
    # ticks while stopped are ignored
    assert_false(Bool(s.update_tick(StopwatchTickMsg(s.id(), 0))))
    assert_equal(s.elapsed(), 2 * SEC)


def test_cmp_sw_004_exact_id_and_reset() raises:
    var s = Stopwatch(250 * MS)
    s.update_start_stop(StopwatchStartStopMsg(0, True))  # no wildcard
    assert_false(s.running())
    s.update_start_stop(StopwatchStartStopMsg(s.id(), True))
    _ = s.update_tick(StopwatchTickMsg(s.id(), 0))
    s.update_reset(StopwatchResetMsg(s.id() + 1))  # foreign: ignored
    assert_equal(s.elapsed(), 250 * MS)
    s.update_reset(StopwatchResetMsg(s.id()))
    assert_true(s.running())  # reset keeps running
    assert_equal(s.elapsed(), 0)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
