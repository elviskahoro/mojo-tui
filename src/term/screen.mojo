"""tui.term.screen: minimal terminal screen state for the lifecycle
(task W1.1, spec 00 §4.1/§4.2).

This is deliberately only the slice of ultraviolet's TerminalScreen that
the W1.1 lifecycle requirements need: the DECST8C tab reset on Restore
(TERM-011), the DECRQM 2027 negotiation bytes (TERM-017/018/019), the
Reset bytes Stop writes (TERM-022), cursor visibility defaults (TERM-178)
and the UV_DEBUG trace hook (TERM-012). The full mode state machine —
alt screen, kitty, mouse modes, titles, progress — is W1.11
(00 §4.18/§4.19) and will extend this module in place.

Byte-for-byte notes (upstream terminal_screen.go):
- `restore` writes `CSI ? 5 W` (DECST8C) when hard tabs are usable, then
  the alt-screen/cursor re-assertions; a default screen hides the cursor
  (`CSI ? 25 l`).
- `reset` shows the cursor when it is not explicitly hidden (upstream:
  `cursor == nil || !cursor.Hidden` — a default screen therefore writes
  `CSI ? 25 h`), then moves to the bottom row. The move-to-bottom here is
  `\r` plus (height-1) newlines — the renderer's cheapest inline down-move
  (TERM-151); the real cost-search cursor mover lands with W1.9.
"""

from std.ffi import external_call, c_int
from std.time import perf_counter_ns

from tui.term.console import I32, I64, OptPtr, NULL
from tui.term.ffi import (
    O_CREAT,
    O_WRONLY,
    c_string_to_string,
    fd_close,
    fd_write_all,
    getenv_c,
    string_to_c_bytes,
)


comptime ESC = 0x1B


def _append_str(mut buf: List[UInt8], s: String):
    for b in s.bytes():
        buf.append(b)


def _append_csi(mut buf: List[UInt8], body: String):
    buf.append(ESC)
    buf.append(UInt8(ord("[")))
    _append_str(buf, body)


comptime DECST8C = "\x1b[?5W"
comptime SHOW_CURSOR = "\x1b[?25h"
comptime HIDE_CURSOR = "\x1b[?25l"
comptime ALT_SCREEN_ON = "\x1b[?1049h"
comptime ALT_SCREEN_OFF = "\x1b[?1049l"
comptime REQUEST_MODE_2027 = "\x1b[?2027$p"
comptime SET_MODE_2027 = "\x1b[?2027h"


struct TerminalScreen:
    """The W1.1 slice of ultraviolet's TerminalScreen (see module doc).
    Pinned: it holds a live output buffer and is owned by one Terminal for
    its lifetime (W0.2 pthread rules)."""

    var out_fd: Int32
    var out_buf: List[UInt8]
    var alt_screen: Bool
    var cursor_hidden: Bool
    var reset_tabs: Bool
    var hard_tabs: Bool
    var backspace: Bool
    var width_method_override: Bool
    var width: Int
    var height: Int
    var debug_fd: Int32

    def __init__(
        out self,
        out_fd: Int32,
        hard_tabs: Bool,
        backspace: Bool,
        uv_debug_path: String,
    ):
        """Mirror NewTerminalScreen's console-dependent setup: hard tabs
        and backspace cursor optimizations follow the console's termios
        (TERM-009/010), and `UV_DEBUG=<path>` opens a trace log
        (TERM-012, MAY)."""
        self.out_fd = out_fd
        self.out_buf = List[UInt8](capacity=256)
        self.alt_screen = False
        # cursor starts as "nil" upstream, which hides on Restore and
        # shows on Reset (TERM-178: hidden initially).
        self.cursor_hidden = True
        self.reset_tabs = hard_tabs
        self.hard_tabs = hard_tabs
        self.backspace = backspace
        self.width_method_override = False
        self.width = 0
        self.height = 0
        self.debug_fd = -1
        if uv_debug_path.byte_length() > 0:
            var path = string_to_c_bytes(uv_debug_path)
            var flags = O_WRONLY | O_CREAT
            var p = (
                Pointer(to=path[0])
                .unsafe_origin_cast[MutUntrackedOrigin]()
                .unsafe_bitcast[I64]()
            )
            var fd = external_call["open", Int, num_fixed_args=2](
                p, c_int(flags), 420
            )
            if fd >= 0:
                self.debug_fd = I32(fd)

    def _trace(mut self, line: String):
        """TERM-012 (MAY): append a trace line to the UV_DEBUG file."""
        if self.debug_fd < 0:
            return
        var data = string_to_c_bytes(String(line, "\n"))
        try:
            fd_write_all(self.debug_fd, data)
        except:
            pass

    def write_str(mut self, s: String):
        _append_str(self.out_buf, s)

    def restore(mut self):
        """The Restore half of the lifecycle (terminal.go Start calls this):
        DECST8C when hard tabs are usable, alt screen and cursor
        re-assertion. Bytes are buffered until flush()."""
        if self.reset_tabs:
            _append_str(self.out_buf, DECST8C)
        if self.alt_screen:
            _append_str(self.out_buf, ALT_SCREEN_ON)
        if self.cursor_hidden:
            _append_str(self.out_buf, HIDE_CURSOR)
        else:
            _append_str(self.out_buf, SHOW_CURSOR)

    def request_grapheme_width(mut self):
        """TERM-017: queue `CSI ? 2027 $ p` (DECRQM for Unicode core)."""
        _append_str(self.out_buf, REQUEST_MODE_2027)

    def set_width_method_override(mut self):
        """TERM-019: an explicit width-method choice suppresses the
        automatic mode-2027 negotiation."""
        self.width_method_override = True

    def enable_grapheme_width(mut self) raises:
        """TERM-018: `CSI ? 2027 h` when the mode is settable/active.
        No-op when the application overrode the width method (upstream
        enableGraphemeWidth). Commits immediately (upstream flushes)."""
        if self.width_method_override:
            return
        _append_str(self.out_buf, SET_MODE_2027)
        self.flush()

    def reset(mut self):
        """The Reset half of the lifecycle (terminal.go Stop calls this):
        the default screen re-shows the cursor (upstream shows when the
        cursor is unset or not hidden), then moves to the bottom row."""
        if self.alt_screen:
            _append_str(self.out_buf, ALT_SCREEN_OFF)
        # A default (nil) cursor shows on Reset; an explicitly hidden one
        # writes nothing upstream — no W1.1 API can hide explicitly yet
        # (that state arrives with W1.11), so Reset always shows.
        _append_str(self.out_buf, SHOW_CURSOR)
        self._move_to_bottom()

    def _move_to_bottom(mut self):
        """Move to the last row. W1.1 approximation of the renderer's
        inline down-move: `\\r` then (height-1) newlines; with the height
        unknown (0) just `\\r`. W1.9's cursor cost search replaces this."""
        _append_str(self.out_buf, "\r")
        var i = 0
        while i < self.height - 1:
            _append_str(self.out_buf, "\n")
            i += 1

    def resize(mut self, width: Int, height: Int):
        self.width = width
        self.height = height

    def take_pending_bytes(mut self) -> List[UInt8]:
        """Consume the output buffer (test seam: exact-byte assertions)."""
        var out = self.out_buf.copy()
        self.out_buf = List[UInt8](capacity=256)
        return out^

    def flush(mut self) raises:
        """One write(2) loop of the queued bytes to the output fd
        (terminal.go Flush)."""
        if len(self.out_buf) == 0:
            return
        var data = self.take_pending_bytes()
        fd_write_all(self.out_fd, data)

    def close_debug(mut self):
        if self.debug_fd >= 0:
            fd_close(self.debug_fd)
            self.debug_fd = -1
