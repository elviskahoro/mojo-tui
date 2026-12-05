"""tui.tea.filters: the message filter protocol (02-runtime §4.8; task
W3.5) and window-size plausibility (RT-072/RT-099, shared with W3.4).

Upstream order (tea.go ~L786, the head of the message loop):

1. translate the input event (W3.6);
2. **drop implausible WindowSizeMsg before anything else** (RT-099);
3. run the filter — `msg = p.filter(model, msg)` — on the *current*
   model, before internal handling and before `update` (RT-097);
4. a `nil` return drops the message (RT-097);
5. internal handling (QuitMsg etc.), then `update`.

Because Mojo 1.2 cannot store closures in struct fields (W0.2 spike), the
filter is not a library-held option: each concrete run loop takes its
filter as a local callable with the shape

    def my_filter(model: Model, msg: Msg[AppMsg]) -> Optional[Msg[AppMsg]]

returning `None` to drop the message (the `nil` veto). The loop calls it
exactly at step 3; tests/test_w35_filters.mojo pins the protocol on a
concrete loop, including the Quit veto (RT-098, TestTeaWithFilter).
"""

from tui.tea.messages import Msg

comptime MAX_WINDOW_DIMENSION = 4096
comptime MAX_WINDOW_CELLS = 1 << 20


def is_plausible_window_size(width: Int, height: Int) -> Bool:
    """`isPlausibleWindowSize` (screen.go; RT-072/RT-099).

    Negative dims, any dim over 4096, or more than 1<<20 cells is
    implausible; 0x0 is plausible. Pinned by goldens
    lifecycle/lifecycle.json RT-072_plausible_window_size and
    program/resize_implausible_dropped.json (5000x1 and -1x5 dropped,
    15x5 delivered)."""
    if width < 0 or height < 0:
        return False
    if width > MAX_WINDOW_DIMENSION or height > MAX_WINDOW_DIMENSION:
        return False
    return width * height <= MAX_WINDOW_CELLS


# ---------------------------------------------------------------------------
# Storable filters (closed kinds, #126 / docs/decisions/w0-3-stored-callbacks)

comptime FILTER_PASS = 0
comptime FILTER_VETO_QUIT = 1  # veto the first `count` QuitMsgs (RT-098)
comptime FILTER_DROP_TICKS = 2
comptime FILTER_DROP_KEYS = 3  # drop key presses whose code is in `key_codes`


struct MsgFilter(Copyable, Movable):
    """A filter a program option can hold: data, not a closure. `apply`
    returns None to drop the message (the `nil` veto of RT-097)."""

    var kind: Int
    var count: Int
    var key_codes: List[Int]

    def __init__(out self, kind: Int = FILTER_PASS, count: Int = 0):
        self.kind = kind
        self.count = count
        self.key_codes = List[Int]()

    def apply[A: Copyable & Deinitable](mut self, var msg: Msg[A]) -> Optional[Msg[A]]:
        if self.kind == FILTER_VETO_QUIT and msg.is_quit() and self.count > 0:
            self.count -= 1
            return Optional[Msg[A]](None)
        if self.kind == FILTER_DROP_TICKS and msg.is_tick():
            return Optional[Msg[A]](None)
        if self.kind == FILTER_DROP_KEYS and msg.is_key():
            for c in self.key_codes:
                if msg.key_code() == c:
                    return Optional[Msg[A]](None)
        return Optional[Msg[A]](msg^)
