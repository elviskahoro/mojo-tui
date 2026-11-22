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
