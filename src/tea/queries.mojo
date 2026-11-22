"""tui.tea.query: clipboard, colour and terminal queries (02 §4.10).

Ports the query/emitter side of upstream bubbletea:

- `set_clipboard`/`set_primary_clipboard` emit OSC 52 writes (base64
  payload), `read_clipboard`/`read_primary_clipboard` emit the OSC 52
  queries (RT-109, RT-110),
- `request_background_color`/`request_foreground_color`/
  `request_cursor_color` emit the OSC 11/10/12 queries (RT-111),
- `request_cursor_position` emits DSR 6 (RT-112),
- `request_terminal_version` emits XTVERSION (RT-113),
- `request_capability` emits XTGETTCAP with the hex-encoded capability
  name (RT-114),
- `request_program_status_support` emits the OSC 7501 support query
  (RT-115),
- `PendingOutput` buffers query and raw writes until the next render
  tick (or restore) and wakes a parked renderer (RT-116),
- `should_query_synchronized_output` decides whether the startup DECRQM
  2026/2027 queries are sent for an environment (RT-106),
- `apply_capability` and `handle_mode_report` are the reply handlers:
  XTGETTCAP "RGB"/"Tc" upgrades the colour profile to TrueColor and
  emits ColorProfileMsg (RT-103), a DECRPM 2026 reset enables
  synchronized updates in the renderer (RT-104), and a DECRPM 2027
  reset/set/permanently-set reply switches the width method to grapheme
  clusters and emits the `?2027h` enable sequence (RT-105).

The emitters return plain strings; a program writes them through
`PendingOutput` (Go's `executeQuery`/`execute`), so the byte order a
terminal sees is exactly what these functions produce, which is what the
query goldens pin.
"""

from std.collections import List, Optional
from std import base64

from tui.term.renderer import TerminalRenderer
from tui.term.screen import TerminalScreen
from tui.style.color import PROFILE_TRUECOLOR
from tui.tea.messages import (
    ColorProfileMsg,
    ModeReportMsg,
    MODE_SYNCHRONIZED_OUTPUT,
    MODE_UNICODE_CORE,
    MODE_SET,
    MODE_RESET,
    MODE_PERMANENTLY_SET,
)


# ---------------------------------------------------------------------------
# Query emitters (x/ansi request sequences; RT-109 .. RT-115).
# ---------------------------------------------------------------------------

comptime ENABLE_MODE_UNICODE_CORE = "\x1b[?2027h"


def set_clipboard(s: String) -> String:
    """SetClipboard: OSC 52 system-clipboard write ('c'), base64 payload."""
    return "\x1b]52;c;" + base64.b64encode(s) + "\x07"


def set_primary_clipboard(s: String) -> String:
    """SetPrimaryClipboard: OSC 52 primary-clipboard write ('p')."""
    return "\x1b]52;p;" + base64.b64encode(s) + "\x07"


def read_clipboard() -> String:
    """ReadClipboard: OSC 52 system-clipboard query."""
    return "\x1b]52;c;?\x07"


def read_primary_clipboard() -> String:
    """ReadPrimaryClipboard: OSC 52 primary-clipboard query."""
    return "\x1b]52;p;?\x07"


def request_background_color() -> String:
    """OSC 11 background colour query."""
    return "\x1b]11;?\x07"


def request_foreground_color() -> String:
    """OSC 10 foreground colour query."""
    return "\x1b]10;?\x07"


def request_cursor_color() -> String:
    """OSC 12 cursor colour query."""
    return "\x1b]12;?\x07"


def request_cursor_position() -> String:
    """DSR 6 cursor position report request (CPR)."""
    return "\x1b[6n"


def request_terminal_version() -> String:
    """XTVERSION terminal name/version query."""
    return "\x1b[>q"


def request_capability(name: String) -> String:
    """XTGETTCAP query for one capability, name hex-encoded (DCS + q)."""
    var out = "\x1bP+q"
    for b in name.bytes():
        var hi = (Int(b) >> 4) & 0xF
        var lo = Int(b) & 0xF
        out += chr(hi + 48) if hi < 10 else chr(hi + 87)
        out += chr(lo + 48) if lo < 10 else chr(lo + 87)
    return out + "\x1b\\"


def request_program_status_support() -> String:
    """OSC 7501 program-status support query."""
    return "\x1b]7501;?\x07"


def request_synchronized_output_modes() -> String:
    """The startup DECRQM 2026 + 2027 pair (sent only when
    should_query_synchronized_output says so; RT-106)."""
    return "\x1b[?2026$p\x1b[?2027$p"


# ---------------------------------------------------------------------------
# Buffered output (RT-116): writes wait for the next render tick.
# ---------------------------------------------------------------------------


@fieldwise_init
struct PendingOutput(Copyable, Movable):
    """The program's pending output buffer (Go p.outputBuf).

    Query and raw writes accumulate here and are flushed on the next
    render tick (and on restore); any write wakes a parked renderer (the
    `take_wake` flag the render loop consumes). Queries are dropped when
    input is disabled, mirroring executeQuery (the reply could never be
    read).
    """

    var buf: String
    var input_enabled: Bool
    var _wake: Bool

    def __init__(out self, input_enabled: Bool = True):
        self.buf = String()
        self.input_enabled = input_enabled
        self._wake = False

    def write_raw(mut self, s: String):
        """execute: a raw write, buffered until the next flush."""
        self.buf += s
        self._wake = True

    def write_query(mut self, s: String):
        """executeQuery: buffered, but dropped when input is disabled."""
        if not self.input_enabled:
            return
        self.buf += s
        self._wake = True

    def is_empty(self) -> Bool:
        return self.buf == ""

    def take_wake(mut self) -> Bool:
        """Whether a write happened since the last check (render-loop
        wake); consuming the flag parks the renderer again."""
        var w = self._wake
        self._wake = False
        return w

    def flush(mut self) -> String:
        """Flush the buffer (next render tick / restore)."""
        var out = self.buf
        self.buf = String()
        return out


# ---------------------------------------------------------------------------
# Startup query decision (RT-106).
# ---------------------------------------------------------------------------


def _env_lookup(env: List[String], key: String) -> Optional[String]:
    var prefix = key + "="
    for e in env:
        if e.startswith(prefix):
            return Optional[String](String(e[byte = prefix.byte_length() :]))
    return Optional[String](None)


def env_get(env: List[String], key: String) raises -> String:
    """Getenv: the value or "" (uv Environ over KEY=VALUE pairs)."""
    var v = _env_lookup(env, key)
    if v is None:
        return ""
    return v[]


def should_query_synchronized_output(env: List[String]) raises -> Bool:
    """shouldQuerySynchronizedOutput: query DECRQM 2026/2027 only for

    - terminals without TERM_PROGRAM and not in an SSH session,
    - Windows Terminal (WT_SESSION set),
    - TERM_PROGRAM set (except Apple Terminal) without an SSH session,
    - TERM containing ghostty/wezterm/alacritty/kitty/rio.
    """
    var term_type = env_get(env, "TERM")
    var term_prog = _env_lookup(env, "TERM_PROGRAM")
    var ssh_tty = _env_lookup(env, "SSH_TTY")
    var wt_session = _env_lookup(env, "WT_SESSION")

    if term_prog is None and ssh_tty is None:
        return True
    if wt_session is not None:
        return True
    if term_prog is not None and term_prog[].find("Apple") < 0 and ssh_tty is None:
        return True
    if term_type.find("ghostty") >= 0:
        return True
    if term_type.find("wezterm") >= 0:
        return True
    if term_type.find("alacritty") >= 0:
        return True
    if term_type.find("kitty") >= 0:
        return True
    if term_type.find("rio") >= 0:
        return True
    return False


# ---------------------------------------------------------------------------
# Reply handlers (RT-103, RT-104, RT-105).
# ---------------------------------------------------------------------------


def apply_capability(
    content: String, current_profile: Int
) -> Optional[ColorProfileMsg]:
    """A CapabilityMsg reply: "RGB" or "Tc" upgrades the profile to
    TrueColor (emitting ColorProfileMsg) unless it already is."""
    var truecolor = Int(PROFILE_TRUECOLOR.value)
    if content != "RGB" and content != "Tc":
        return Optional[ColorProfileMsg](None)
    if current_profile == truecolor:
        return Optional[ColorProfileMsg](None)
    return Optional[ColorProfileMsg](ColorProfileMsg(profile=truecolor))


@fieldwise_init
struct ModeReportAction(Copyable, ImplicitlyCopyable, Movable):
    """What a ModeReportMsg asks the renderer/screen to do."""

    var enable_sync_updates: Bool
    var switch_grapheme_width: Bool


def handle_mode_report(msg: ModeReportMsg) -> ModeReportAction:
    """A ModeReportMsg reply:

    - mode 2026 (synchronized output) with value Reset enables
      synchronized updates in the renderer (RT-104),
    - mode 2027 (unicode core) with value Reset, Set or PermanentlySet
      switches the width method to grapheme clusters; the caller emits
      ENABLE_MODE_UNICODE_CORE alongside (RT-105).
    """
    var action = ModeReportAction(
        enable_sync_updates=False, switch_grapheme_width=False
    )
    if msg.mode == MODE_SYNCHRONIZED_OUTPUT and msg.value == MODE_RESET:
        action.enable_sync_updates = True
    if msg.mode == MODE_UNICODE_CORE:
        if (
            msg.value == MODE_RESET
            or msg.value == MODE_SET
            or msg.value == MODE_PERMANENTLY_SET
        ):
            action.switch_grapheme_width = True
    return action


def apply_mode_report(
    msg: ModeReportMsg, mut screen: TerminalScreen, mut renderer: TerminalRenderer
):
    """Apply a ModeReportMsg to the program's screen and renderer (the
    loop calls this before Update sees the message; RT-104/RT-105)."""
    var action = handle_mode_report(msg)
    if action.enable_sync_updates:
        screen.set_synchronized_updates(True)
    if action.switch_grapheme_width:
        renderer.set_grapheme_width(True)
