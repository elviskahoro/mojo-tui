"""tui.bubbles.timer: countdown timer model (spec 03 CMP-TMR).

Upstream: charm.land/bubbles/v2 timer/timer.go, read for behaviour only.
Where the spec prose and the source disagree the source wins: a stop (or a
no-op start/stop) returns no command; `start()` on a timed-out timer returns
none. The model is runtime-agnostic: `update_*` return a `TimerEffect` that
the glue turns into `Cmd.tick`/`Cmd.emit`.
"""

from std.collections import Optional

from tui.bubbles.ids import next_component_id
from tui.bubbles.duration import format_duration

comptime _SECOND_NS = 1_000_000_000


struct StartStopMsg(Copyable, Movable):
    var id: Int
    var running: Bool

    def __init__(out self, id: Int, running: Bool):
        self.id = id
        self.running = running


struct TickMsg(Copyable, Movable):
    var id: Int
    var timeout: Bool
    var tag: Int

    def __init__(out self, id: Int, timeout: Bool, tag: Int):
        self.id = id
        self.timeout = timeout
        self.tag = tag


struct TimeoutMsg(Copyable, Movable):
    var id: Int

    def __init__(out self, id: Int):
        self.id = id


struct TimerEffect(Copyable, Movable):
    """What an update asks the runtime to do: schedule `tick` after
    `delay_ns`, and/or emit `timeout`."""

    var tick: Optional[TickMsg]
    var delay_ns: Int
    var timeout: Optional[TimeoutMsg]

    def __init__(out self):
        self.tick = None
        self.delay_ns = 0
        self.timeout = None


struct Timer(Copyable, Movable):
    var timeout_ns: Int
    var interval_ns: Int
    var _id: Int
    var _tag: Int
    var _running: Bool

    def __init__(out self, timeout_ns: Int, interval_ns: Int = _SECOND_NS):
        """CMP-TMR-001 (`WithInterval` is the second argument)."""
        self.timeout_ns = timeout_ns
        self.interval_ns = interval_ns
        self._id = next_component_id()
        self._tag = 0
        self._running = True

    def id(self) -> Int:
        return self._id

    def timedout(self) -> Bool:
        return self.timeout_ns <= 0

    def running(self) -> Bool:
        """CMP-TMR-002."""
        return (not self.timedout()) and self._running

    def _tick(self) -> TickMsg:
        # The timeout flag is evaluated when the command is created (CMP-TMR-003).
        return TickMsg(self._id, self.timedout(), self._tag)

    def init(self) -> TimerEffect:
        var e = TimerEffect()
        e.tick = self._tick()
        e.delay_ns = self.interval_ns
        return e^

    def start(self) -> Optional[StartStopMsg]:
        return self._start_stop(True)

    def stop(self) -> Optional[StartStopMsg]:
        return self._start_stop(False)

    def toggle(self) -> Optional[StartStopMsg]:
        return self._start_stop(not self.running())

    def _start_stop(self, v: Bool) -> Optional[StartStopMsg]:
        if v and self.timedout():
            return None
        return StartStopMsg(self._id, v)

    def update_start_stop(mut self, msg: StartStopMsg) -> TimerEffect:
        """CMP-TMR-004 (source behaviour: no command unless it starts)."""
        var e = TimerEffect()
        if msg.id != 0 and msg.id != self._id:
            return e^
        if self._running == msg.running:
            return e^
        self._running = msg.running
        if self._running:
            e.tick = self._tick()
            e.delay_ns = self.interval_ns
        return e^

    def update_tick(mut self, msg: TickMsg) -> TimerEffect:
        """CMP-TMR-005/006/009: the tag never advances, so the guard is inert."""
        var e = TimerEffect()
        if (not self.running()) or (msg.id != 0 and msg.id != self._id):
            return e^
        if msg.tag > 0 and msg.tag != self._tag:
            return e^
        self.timeout_ns -= self.interval_ns
        e.tick = self._tick()
        e.delay_ns = self.interval_ns
        if self.timedout():
            e.timeout = TimeoutMsg(self._id)
        return e^

    def view(self) -> String:
        """CMP-TMR-008."""
        return format_duration(self.timeout_ns)
