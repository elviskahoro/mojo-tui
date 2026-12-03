"""tui.bubbles.stopwatch: elapsed-time model (spec 03 CMP-SW).

Behaviour is pinned to the D16 goldens (tests/goldens/bubbles/stopwatch) and
spec 03, generated at charmbracelet/bubbles@1deada9: each accepted tick adds
`Interval` to the elapsed time (the `charm/bubbles` submodule is a shallow
clone of a newer commit that measures wall-clock instead; the goldens win).
The default interval is 1 s (CMP-SW-002), unlike upstream's zero value.
"""

from std.collections import Optional

from tui.bubbles.ids import next_component_id
from tui.bubbles.duration import format_duration

comptime _SECOND_NS = 1_000_000_000


struct TickMsg(Copyable, Movable):
    var id: Int
    var tag: Int

    def __init__(out self, id: Int, tag: Int):
        self.id = id
        self.tag = tag


struct StartStopMsg(Copyable, Movable):
    var id: Int
    var running: Bool

    def __init__(out self, id: Int, running: Bool):
        self.id = id
        self.running = running


struct ResetMsg(Copyable, Movable):
    var id: Int

    def __init__(out self, id: Int):
        self.id = id


struct TickCmd(Copyable, Movable):
    """Schedule `tick` after `delay_ns`."""

    var delay_ns: Int
    var tick: TickMsg

    def __init__(out self, delay_ns: Int, tick: TickMsg):
        self.delay_ns = delay_ns
        self.tick = tick.copy()


struct Stopwatch(Copyable, Movable):
    var interval_ns: Int
    var _d: Int
    var _id: Int
    var _tag: Int
    var _running: Bool

    def __init__(out self, interval_ns: Int = _SECOND_NS):
        self.interval_ns = interval_ns
        self._d = 0
        self._id = next_component_id()
        self._tag = 0
        self._running = False

    def id(self) -> Int:
        return self._id

    def running(self) -> Bool:
        return self._running

    def start(self) -> Tuple[StartStopMsg, TickCmd]:
        """Go `Sequence(emit StartStop(true), tick)` (CMP-SW-003)."""
        return (
            StartStopMsg(self._id, True),
            TickCmd(self.interval_ns, TickMsg(self._id, self._tag)),
        )

    def stop(self) -> StartStopMsg:
        return StartStopMsg(self._id, False)

    def reset(self) -> ResetMsg:
        return ResetMsg(self._id)

    def update_start_stop(mut self, msg: StartStopMsg):
        """CMP-SW-004: the id must match exactly (no zero wildcard)."""
        if msg.id != self._id:
            return
        self._running = msg.running

    def update_reset(mut self, msg: ResetMsg):
        """Zero the elapsed time without changing `running` (CMP-SW-004)."""
        if msg.id != self._id:
            return
        self._d = 0

    def update_tick(mut self, msg: TickMsg) -> Optional[TickCmd]:
        """CMP-SW-005: ignore when stopped, foreign or stale; else add
        `Interval`, bump the tag and schedule the next tick."""
        if (not self._running) or msg.id != self._id:
            return None
        if msg.tag > 0 and msg.tag != self._tag:
            return None
        self._d += self.interval_ns
        self._tag += 1
        return TickCmd(self.interval_ns, TickMsg(self._id, self._tag))

    def elapsed(self) -> Int:
        return self._d

    def view(self) -> String:
        """CMP-SW-006: Go duration string of `elapsed`."""
        return format_duration(self._d)
