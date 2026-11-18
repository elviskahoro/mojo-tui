"""tui.term.events: the events the terminal lifecycle itself produces
(task W1.1, spec 00 §4.2).

Wave 1.1 only produces window/pixel sizes and forwards mode reports; the
input-decoding events (keys, mice, paste, replies) join the `Event`
variant when their decoder lands (W1.3+), exactly as ultraviolet's closed
event set grows through `decoder.go`/`event.go`.
"""

from std.utils import Variant


@fieldwise_init
struct WindowSize(Copyable, Movable):
    """terminal.go WindowSizeEvent: size in cells."""

    var width: Int
    var height: Int


@fieldwise_init
struct PixelSize(Copyable, Movable):
    """terminal.go PixelSizeEvent: size in pixels."""

    var width: Int
    var height: Int


# DEC/RPM mode-setting values as x/ansi ModeSetting encodes them
# (mode.go: ModeNotRecognized=0, ModeSet=1, ModeReset=2,
# ModePermanentlySet=3, ModePermanentlyReset=4).
comptime MODE_NOT_RECOGNIZED = 0
comptime MODE_SET = 1
comptime MODE_RESET = 2
comptime MODE_PERMANENTLY_SET = 3
comptime MODE_PERMANENTLY_RESET = 4

# DEC mode 2027 (Unicode core / grapheme-cluster width) — the only mode the
# terminal lifecycle itself negotiates (TERM-017/018).
comptime MODE_UNICODE_CORE = 2027


@fieldwise_init
struct ModeReport(Copyable, Movable):
    """decoder.go ModeReportEvent: a DECRPM reply. `is_private` selects the
    DEC (`?`) namespace; `value` is one of the MODE_* settings above."""

    var mode: Int
    var is_private: Bool
    var value: Int


def mode_setting_is_set(value: Int) -> Bool:
    """x/ansi ModeSetting.IsSet: set or permanently set (1 or 3)."""
    return value == MODE_SET or value == MODE_PERMANENTLY_SET


comptime Event = Variant[WindowSize, PixelSize, ModeReport]
