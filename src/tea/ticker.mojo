"""tui.tea.ticker: the renderer frame ticker with idle parking (task W3.7).

Port of the frame-rate slice of bubbletea `tea.go` at the pinned commit
6b30ecf3280d88d949dcc916bb91fc5e9d56f667 (startRenderer's ticker
goroutine, stopRenderer, wakeRenderer), covering spec 02 §4.13
(RT-150..RT-155). Upstream is read for behaviour only.

Upstream runs the ticker as a goroutine over a 1s/fps Ticker with three
select arms (done / wake / tick). This port is the same state machine
with the clock injected: the program loop (task W3.1) advances it with
`resume()`/`fire()` per event, so tests are deterministic instead of
sleeping (02 §5 "tick/every timing (inject clock)"). The caller owns the
flush side effects in upstream order — on every fired tick, flush the
query buffer first, then the renderer (RT-150), and report whether the
renderer drew anything:

    if t.wake_pending():            # RT-152: any activity wakes a parked
        t.resume(now_ns)            # ticker, realigned to the original
    elif t.due(now_ns):             # frame boundaries (RT-153)
        drew = flush_queries_then_renderer()
        t.fire(now_ns, drew)        # parks after idle_limit idle ticks
                                    # (RT-151)

`stop()` is the rendererDone signal: stopRenderer signals the ticker
thread *before* taking the renderer lock (RT-155's deadlock rule), then
performs the final `flush(True)` — so a quit while parked still draws the
last frame and returns (RT-154) — and closes the renderer. The thread
wiring itself lands with the W3.1 run loop; this module is the logic it
drives.
"""

comptime DEFAULT_FPS = 60  # renderer.go defaultFPS
comptime MAX_FPS = 120  # renderer.go maxFPS
comptime NS_PER_SECOND: Int = 1_000_000_000


struct FrameTicker(Movable):
    """The frame ticker state machine (tea.go startRenderer)."""

    var period_ns: Int
    var idle_limit: Int
    var idle: Int
    var parked_: Bool
    var realign: Bool
    var last_fire_ns: Int
    var deadline_ns: Int
    var wake_pending_: Bool
    var stopped_: Bool

    def __init__(out self, fps: Int, now_ns: Int = 0):
        """Clamp fps exactly like Program.Run: < 1 becomes the default 60,
        > 120 becomes 120. The period is 1s / fps (RT-150) and the ticker
        parks after max(fps/2, 1) consecutive nothing-drawn ticks
        (RT-151)."""
        var f = fps
        if f < 1:
            f = DEFAULT_FPS
        elif f > MAX_FPS:
            f = MAX_FPS
        self.period_ns = NS_PER_SECOND // f
        self.idle_limit = max(f // 2, 1)
        self.idle = 0
        self.parked_ = False
        self.realign = False
        self.last_fire_ns = now_ns
        self.deadline_ns = now_ns + self.period_ns
        self.wake_pending_ = False
        self.stopped_ = False

    # --- configuration / state ------------------------------------------------

    def period(self) -> Int:
        """The ticker period in nanoseconds (RT-150)."""
        return self.period_ns

    def idle_frame_limit(self) -> Int:
        """max(fps/2, 1): consecutive idle ticks before parking (RT-151)."""
        return self.idle_limit

    def parked(self) -> Bool:
        """Whether the ticker is parked (stopped until woken)."""
        return self.parked_

    def stopped(self) -> Bool:
        """Whether the rendererDone signal fired (stopRenderer, RT-155)."""
        return self.stopped_

    def deadline(self) -> Int:
        """When the next tick fires (valid while not parked/stopped)."""
        return self.deadline_ns

    def idle_ticks(self) -> Int:
        """Consecutive ticks that drew nothing so far (test access)."""
        return self.idle

    # --- events ------------------------------------------------------------------

    def wake(mut self):
        """wakeRenderer (RT-152): signal activity. Never blocks: a wake
        while ticking is dropped (the ticker is already running); a wake
        while parked resumes on the next `resume()`."""
        if not self.parked_:
            return
        self.wake_pending_ = True

    def wake_pending(self) -> Bool:
        """Whether a parked wake is waiting to be resumed."""
        return self.wake_pending_ and self.parked_

    def resume(mut self, now_ns: Int):
        """Resume a parked ticker (RT-152/RT-153): realign to the original
        frame boundaries — the next tick fires at
        `period - elapsed % period` after the last fire, exactly where it
        would have been had the ticker never stopped."""
        if not self.wake_pending_ or not self.parked_:
            return
        self.wake_pending_ = False
        self.parked_ = False
        self.realign = True
        var elapsed = now_ns - self.last_fire_ns
        if elapsed < 0:
            elapsed = 0
        self.deadline_ns = now_ns + (self.period_ns - elapsed % self.period_ns)

    def due(self, now_ns: Int) -> Bool:
        """Whether a tick is pending at `now_ns` (the ticker.C arm)."""
        if self.stopped_ or self.parked_:
            return False
        return now_ns >= self.deadline_ns

    def fire(mut self, now_ns: Int, drew: Bool):
        """One tick fired at `now_ns` after the caller flushed the query
        buffer and the renderer (RT-150); `drew` is whether the renderer
        wrote anything. A realigned tick returns to the full period;
        a drawn frame resets the idle count; max(fps/2, 1) idle ticks in
        a row park the ticker (RT-151)."""
        self.last_fire_ns = now_ns
        self.deadline_ns = now_ns + self.period_ns
        self.realign = False
        if drew:
            self.idle = 0
        else:
            self.idle += 1
            if self.idle >= self.idle_limit:
                self.parked_ = True

    def stop(mut self):
        """stopRenderer's rendererDone signal (RT-155): fires *before* the
        final flush and close (which the caller performs — a quit while
        parked still draws the last frame, RT-154), so the ticker never
        competes with the closer for the renderer lock."""
        self.stopped_ = True


def new_frame_ticker(fps: Int, now_ns: Int = 0) -> FrameTicker:
    """The ticker for a renderer running at `fps`."""
    return FrameTicker(fps, now_ns)
