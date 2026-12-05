"""D16 golden conformance for the bubbles ports: Go duration strings
(CMP-TMR-008), timer (CMP-TMR-001, TMR-002, TMR-004, TMR-005, TMR-009), stopwatch
(CMP-SW-003..006), spinner (CMP-SPN-001, SPN-003, SPN-004, SPN-006), paginator
(CMP-PAG-003, PAG-005, PAG-007, PAG-008, PAG-009). Expectations come from
tests/goldens/bubbles via tools/bubbles/gen_golden_data.py."""

from std.testing import TestSuite, assert_equal, assert_true

from tui.style import Style
from tui.bubbles import (
    format_duration,
    Timer,
    TimerStartStopMsg,
    TimerTickMsg,
    Stopwatch,
    StopwatchTickMsg,
    StopwatchStartStopMsg,
    StopwatchResetMsg,
    Spinner,
    SpinnerDef,
    SpinnerTickMsg,
    Paginator,
    DOTS,
    ARABIC,
    spinner_line,
    spinner_dot,
    spinner_mini_dot,
    spinner_jump,
    spinner_pulse,
    spinner_points,
    spinner_globe,
    spinner_moon,
    spinner_monkey,
    spinner_meter,
    spinner_hamburger,
    spinner_ellipsis,
)
from tests.bubbles_golden_data import (
    Step,
    duration_cases,
    timer_3s_by_1s,
    timer_1s_by_100ms,
    timer_2500ms_by_1s,
    timer_routing,
    stopwatch_1s,
    spinner_cases,
    spinner_routing,
    pag_set_total_pages,
    pag_slice_bounds,
    pag_keys_and_views,
)

comptime SEC = 1_000_000_000
comptime MS = 1_000_000


def test_cmp_tmr_008_duration_strings_golden() raises:
    for c in duration_cases():
        assert_equal(format_duration(c.ns), c.view, "ns=" + String(c.ns))


def _run_countdown(steps: List[Step], timeout_ns: Int, interval_ns: Int) raises:
    var t = Timer(timeout_ns, interval_ns)
    for i in range(len(steps)):
        var s = steps[i].copy()
        var returned = False
        if i > 0:
            var e = t.update_tick(TimerTickMsg(t.id(), False, 0))
            returned = Bool(e.tick) or Bool(e.timeout)
            assert_equal(returned, s.returned_cmd, s.step + ": returned_cmd")
        assert_equal(t.view(), s.view, s.step + ": view")
        assert_equal(t.running(), s.running, s.step + ": running")
        assert_equal(t.timedout(), s.timedout, s.step + ": timedout")


def test_cmp_tmr_001_005_009_countdown_goldens() raises:
    _run_countdown(timer_3s_by_1s(), 3 * SEC, SEC)
    _run_countdown(timer_1s_by_100ms(), SEC, 100 * MS)
    _run_countdown(timer_2500ms_by_1s(), 2500 * MS, SEC)


def test_cmp_tmr_004_routing_golden() raises:
    var steps = timer_routing()
    var t = Timer(5 * SEC)
    for i in range(len(steps)):
        var s = steps[i].copy()
        if s.step == "foreign id tick":
            _ = t.update_tick(TimerTickMsg(t.id() + 999, False, 0))
        elif (
            s.step == "ID 0 tick" or s.step == "tick" or s.step == "tick while stopped"
        ):
            var id = 0 if s.step == "ID 0 tick" else t.id()
            _ = t.update_tick(TimerTickMsg(id, False, 0))
        elif s.step == "Stop() message":
            _ = t.update_start_stop(TimerStartStopMsg(t.id(), False))
        elif s.step == "Start() message":
            _ = t.update_start_stop(TimerStartStopMsg(t.id(), True))
        assert_equal(t.view(), s.view, s.step + ": view")
        assert_equal(t.running(), s.running, s.step + ": running")


def test_cmp_sw_003_006_interval_1s_golden() raises:
    var steps = stopwatch_1s()
    var s = Stopwatch(SEC)
    for i in range(len(steps)):
        var st = steps[i].copy()
        if st.step.startswith("tick before start") or st.step.startswith("tick "):
            _ = s.update_tick(StopwatchTickMsg(s.id(), 0))
        elif st.step.startswith("tick while stopped"):
            _ = s.update_tick(StopwatchTickMsg(s.id(), 0))
        elif st.step.startswith("ID 0 tick"):
            _ = s.update_tick(StopwatchTickMsg(0, 0))
        elif st.step.startswith("StartStopMsg"):
            s.update_start_stop(StopwatchStartStopMsg(s.id(), True))
        elif st.step == "Stop()":
            s.update_start_stop(StopwatchStartStopMsg(s.id(), False))
        elif st.step == "Reset()":
            s.update_reset(StopwatchResetMsg(s.id()))
        assert_equal(s.view(), st.view, st.step + ": view")
        assert_equal(s.running(), st.running, st.step + ": running")


def _builtin(name: String) raises -> SpinnerDef:
    if name == "Line":
        return spinner_line()
    if name == "Dot":
        return spinner_dot()
    if name == "MiniDot":
        return spinner_mini_dot()
    if name == "Jump":
        return spinner_jump()
    if name == "Pulse":
        return spinner_pulse()
    if name == "Points":
        return spinner_points()
    if name == "Globe":
        return spinner_globe()
    if name == "Moon":
        return spinner_moon()
    if name == "Monkey":
        return spinner_monkey()
    if name == "Meter":
        return spinner_meter()
    if name == "Hamburger":
        return spinner_hamburger()
    if name == "Ellipsis":
        return spinner_ellipsis()
    raise Error("unknown spinner " + name)


def test_cmp_spn_001_builtin_golden() raises:
    var cases = spinner_cases()
    assert_equal(len(cases), 12)
    for c in cases:
        var d = _builtin(c.name)
        assert_equal(d.fps_ns, c.fps_ns, c.name + ": fps_ns")
        assert_equal(len(d.frames), len(c.frames), c.name + ": frame count")
        for i in range(len(c.frames)):
            assert_equal(d.frames[i], c.frames[i], c.name + ": frame")
        # CMP-SPN-004: views after 0..len(frames) ticks wrap to frame 0
        var sp = Spinner(_builtin(c.name), Style())
        for k in range(len(c.frames) + 1):
            assert_equal(sp.view(), c.frames[k % len(c.frames)], c.name + ": view")
            _ = sp.update_tick(SpinnerTickMsg(0, sp.id(), 0))


def test_cmp_spn_003_006_routing_golden() raises:
    var steps = spinner_routing()
    var a = Spinner()
    var b = Spinner()
    for i in range(len(steps)):
        var s = steps[i].copy()
        var a_cmd = False
        var b_cmd = False
        if i > 0:
            var msg = SpinnerTickMsg(0, 0, 0)
            if s.step.startswith("a.Tick()"):
                msg = a.tick()
            elif s.step.startswith("replay stale"):
                msg = SpinnerTickMsg(0, a.id(), 1)
            elif s.step.startswith("TickMsg{ID: 0}"):
                msg = SpinnerTickMsg(0, 0, 0)
            elif s.step == "b.Tick()":
                msg = b.tick()
            elif s.step.startswith("TickMsg{ID: 9999}"):
                msg = SpinnerTickMsg(0, 9999, 0)
            a_cmd = Bool(a.update_tick(msg))
            b_cmd = Bool(b.update_tick(msg))
        assert_equal(a.view(), s.a_view, s.step + ": a_view")
        assert_equal(b.view(), s.b_view, s.step + ": b_view")
        assert_equal(a_cmd, s.a_cmd, s.step + ": a_cmd")
        assert_equal(b_cmd, s.b_cmd, s.step + ": b_cmd")


def test_cmp_pag_003_set_total_pages_golden() raises:
    for r in pag_set_total_pages():
        var p = Paginator(per_page=r.per_page, total_pages=4)
        assert_equal(p.set_total_pages(r.items), r.returns)
        assert_equal(p.total_pages, r.total_pages)


def test_cmp_pag_005_007_slice_bounds_golden() raises:
    for r in pag_slice_bounds():
        var p = Paginator(per_page=r.per_page, total_pages=100)
        p.page = r.page
        var b = p.slice_bounds(r.length)
        assert_equal(b[0], r.start)
        assert_equal(b[1], r.end)
        assert_equal(p.items_on_page(r.length), r.items_on_page)
        assert_equal(p.on_first_page(), r.on_first)


def test_cmp_pag_007_008_009_keys_and_views_golden() raises:
    var p = Paginator(per_page=1, total_pages=5)
    for r in pag_keys_and_views():
        if r.key != "(initial)":
            p.update_key(r.key)
        assert_equal(p.page, r.page, r.key + ": page")
        p.type = ARABIC
        assert_equal(p.view(), r.arabic, r.key + ": arabic")
        p.type = DOTS
        assert_equal(p.view(), r.dots, r.key + ": dots")
        p.type = ARABIC


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
