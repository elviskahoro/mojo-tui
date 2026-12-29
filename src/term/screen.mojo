"""tui.term.screen: the TerminalScreen surface (task W1.11).

Port of charmbracelet/ultraviolet `terminal_screen.go` at the pinned commit
a45b7c86333f9dfedb95f81064e80259b02937f0, covering spec 00 §4.18
(TerminalScreen: alt screen, cursor, synchronized output, flush,
TERM-178..TERM-189) and §4.19 (tab stops, TERM-190 — the TabStops
Set/Reset/Clear methods land on `tui.term.renderer.TabStops`, which the
movement code already shares). Upstream is read for behaviour only; the
byte formats of the emitted sequences come from the pinned x/ansi v0.11.9
(mode.go, cursor.go, kitty.go, screen.go) and colorprofile v0.4.3 (env.go).

Structural notes (Go -> Mojo):
- Go's `*Cursor` is `Optional[Cursor]`; a None cursor is "hidden by
  default" exactly like upstream's nil.
- Go's io.Writer is the `w_out` accumulator; `Flush` moves wrapped `buf`
  bytes into it. Tests read and clear it with `take_output`.
- The renderer's writer side is drained into `buf` after every render, so
  the screen's `buf` interleaves direct setter writes and renderer flushes
  in upstream order. A cursor `MoveTo` issued by `Flush` stays queued in
  the renderer (upstream defers it to the next Render; the goldens pin
  this, see docs/spec-corrections.md TERM-181/TERM-185).
- The bracketed-paste and mouse sequences now come from `tui.term.mouse`'s
  public encoders (W1.5, TERM-074/TERM-075/TERM-082) — the private helpers
  this module carried until W1.5 landed are gone. The kitty keyboard
  sequences are still emitted by private helpers here: W1.4 landed the
  decode surface only, and no public encoder exists to call yet.
- `reset_tabs` (DECST8C on Restore) follows the caller's `hard_tabs`
  (upstream NewTerminalScreen derives it from the console's termios via
  optimizeMovements; the W1.1 Terminal passes its console's state,
  TERM-009/TERM-011). The default is False (the writer-model tests).
- Mode 2027 (grapheme width) negotiation: `request_grapheme_width` /
  `enable_grapheme_width` (ported from W1.1's slice, TERM-017/TERM-018)
  queue the DECRST/DECRQM bytes for the next flush; `set_width_method`
  remains the explicit override this side owns (TERM-019).
- Color-profile detection (TERM-189) ports colorprofile v0.4.3
  `Detect`'s env rules with an explicit tty flag. The terminfo/tmux
  maximum is not ported (no terminfo database yet); the spec's enumerated
  inputs (NO_COLOR, CLICOLOR_FORCE, COLORTERM, TERM, non-tty -> NoTTY)
  are all covered.
- Mode 2027 (grapheme width) negotiation (`requestGraphemeWidth` /
  `enableGraphemeWidth`) is the input loop's job (W1.2+); `set_width_method`
  is the explicit override this side owns.
"""

from std.collections import List

from tui.term.buffer import (
    Rectangle,
    RenderBuffer,
    Screen,
    new_render_buffer,
)
from tui.term.cell import Cell
from tui.term.cellcolor import (
    PROFILE_ANSI,
    PROFILE_ANSI256,
    PROFILE_ASCII,
    PROFILE_NO_TTY,
    PROFILE_TRUE_COLOR,
)
from tui.term.color import Color, NoColor, RGB
from tui.term.mode_encoders import (
    CURSOR_BLOCK,
    CursorShape,
    PROGRESS_NONE,
    ProgressBar,
    ProgressBarState,
    ProgramStatus,
    encode_background_color,
    encode_cursor_color,
    encode_cursor_style,
    encode_foreground_color,
    encode_progress_bar,
    encode_program_status,
    encode_window_title,
)
from tui.term.mouse import (
    MOUSE_ENCODING_LEGACY,
    MOUSE_ENCODING_SGR,
    MOUSE_ENCODING_SGR_PIXEL,
    MOUSE_MODE_CLICK,
    MOUSE_MODE_DRAG,
    MOUSE_MODE_MOTION,
    MOUSE_MODE_NONE,
    MOUSE_MODE_PRESS,
    encode_bracketed_paste,
    encode_mouse_encoding,
    encode_mouse_mode,
)
from tui.term.renderer import (
    ERASE_LINE_RIGHT,
    TerminalRenderer,
    cursor_down,
    cursor_up,
    insert_line,
)
from tui.term.styled import StyledString
from tui.term.width import WidthMethod
from tui.term.window import Window


def _repeat(s: String, n: Int) -> String:
    var out = String()
    var i = 0
    while i < n:
        out += s
        i += 1
    return out


# --- mode sequences (x/ansi v0.11.9 mode.go / cursor.go / screen.go) -----------

comptime SET_MODE_ALT_SCREEN = "\x1b[?1049h"  # SetModeAltScreenSaveCursor
comptime RESET_MODE_ALT_SCREEN = "\x1b[?1049l"  # ResetModeAltScreenSaveCursor
comptime SHOW_CURSOR = "\x1b[?25h"  # SetModeTextCursorEnable
comptime HIDE_CURSOR = "\x1b[?25l"  # ResetModeTextCursorEnable
comptime SET_MODE_SYNCHRONIZED_OUTPUT = "\x1b[?2026h"
comptime RESET_MODE_SYNCHRONIZED_OUTPUT = "\x1b[?2026l"
comptime SET_CURSOR_STYLE_DEFAULT = "\x1b[0 q"  # ansi.SetCursorStyle(0)
comptime SET_TAB_EVERY_8_COLUMNS = "\x1b[?5W"  # DECST8C (Restore, reset_tabs)
comptime REQUEST_MODE_2027 = "\x1b[?2027$p"  # DECRQM, Unicode core (W1.1)
comptime SET_MODE_2027 = "\x1b[?2027h"  # DECSET, Unicode core (W1.1)


# --- TERM-189: colour-profile detection (colorprofile v0.4.3 env.go) ----------


struct Environ(Copyable, Movable):
    """The environment slice colour detection reads (upstream passes
    os.Environ to NewTerminalScreen). Empty strings mean unset; `term`
    empty stands in for Go's "TERM missing" (both are dumb)."""

    var term: String
    var no_color: String
    var clicolor: String
    var clicolor_force: String
    var colorterm: String
    var tty_force: String
    var wt_session: String
    var google_cloud_shell: String

    def __init__(
        out self,
        term: String = "",
        no_color: String = "",
        clicolor: String = "",
        clicolor_force: String = "",
        colorterm: String = "",
        tty_force: String = "",
        wt_session: String = "",
        google_cloud_shell: String = "",
    ):
        self.term = term.copy()
        self.no_color = no_color.copy()
        self.clicolor = clicolor.copy()
        self.clicolor_force = clicolor_force.copy()
        self.colorterm = colorterm.copy()
        self.tty_force = tty_force.copy()
        self.wt_session = wt_session.copy()
        self.google_cloud_shell = google_cloud_shell.copy()


def _parse_bool(s: String) -> Bool:
    """strconv.ParseBool: only the true spellings matter (every other
    value, including the error Go ignores, is false)."""
    if s == "1" or s == "t" or s == "T":
        return True
    if s == "true" or s == "TRUE" or s == "True":
        return True
    return False


def _color_term(env: Environ) -> Bool:
    var ct = env.colorterm.lower()
    return ct == "truecolor" or ct == "24bit" or ct == "yes" or ct == "true"


def _env_color_profile(env: Environ) -> Int:
    """envColorProfile: the profile implied by TERM and friends."""
    var term = env.term
    var p = PROFILE_NO_TTY
    if term.byte_length() > 0 and term != "dumb":
        p = PROFILE_ANSI
    # Terminals known to be true-color (switch order preserved).
    var families = List[String](
        ["alacritty", "contour", "foot", "ghostty", "kitty", "rio", "st", "wezterm"]
    )
    for name in families:
        if term.find(name).or_else(-1) >= 0:
            return PROFILE_TRUE_COLOR
    # (upstream's xterm-prefix branch is dead code there: p is already ANSI)
    if term.startswith("tmux") or term.startswith("screen"):
        if p < PROFILE_ANSI256:
            p = PROFILE_ANSI256
    if env.wt_session.byte_length() > 0:
        return PROFILE_TRUE_COLOR
    if _parse_bool(env.google_cloud_shell):
        return PROFILE_TRUE_COLOR
    # GNU Screen has no true color; tmux does not pass $COLORTERM through.
    if _color_term(env):
        if not term.startswith("screen") and not term.startswith("tmux"):
            return PROFILE_TRUE_COLOR
    if term.endswith("256color") and p < PROFILE_ANSI256:
        p = PROFILE_ANSI256
    if term.endswith("direct"):
        return PROFILE_TRUE_COLOR
    return p


def _color_profile(env: Environ, isatty: Bool) -> Int:
    """colorProfile: the env profile gated on tty-ness, honouring
    NO_COLOR > CLICOLOR_FORCE > CLICOLOR exactly like upstream."""
    var term = env.term
    var is_dumb = term.byte_length() == 0 or term == "dumb"
    var envp = _env_color_profile(env)
    var p = PROFILE_NO_TTY
    if isatty and not is_dumb:
        p = envp
    if _parse_bool(env.no_color) and isatty:
        if p > PROFILE_ASCII:
            p = PROFILE_ASCII
        return p
    if _parse_bool(env.clicolor_force):
        if p < PROFILE_ANSI:
            p = PROFILE_ANSI
        if envp > p:
            p = envp
        return p
    if _parse_bool(env.clicolor):
        if isatty and not is_dumb and p < PROFILE_ANSI:
            p = PROFILE_ANSI
    return p


def detect_color_profile(env: Environ, is_tty: Bool = False) -> Int:
    """TERM-189: colorprofile.Detect for a writer whose tty-ness is
    `is_tty` (TTY_FORCE overrides). TrueColor and NO_COLOR short-circuit
    inside `_color_profile`; the terminfo/tmux maximum is deferred until a
    terminfo reader lands (upstream takes max(env, terminfo, tmux) only for
    a non-dumb tty, and every input the spec enumerates is decided here)."""
    var isatty = _parse_bool(env.tty_force) or is_tty
    return _color_profile(env, isatty)


# --- kitty keyboard flags (uv.go; TERM-066/TERM-067) -------------------------


comptime KITTY_DISAMBIGUATE_ESCAPE_CODES = 1
comptime KITTY_REPORT_EVENT_TYPES = 2
comptime KITTY_REPORT_ALTERNATE_KEYS = 4
comptime KITTY_REPORT_ALL_KEYS_AS_ESCAPE_CODES = 8
comptime KITTY_REPORT_ASSOCIATED_TEXT = 16


struct KeyboardEnhancements(Copyable, Movable):
    """The keyboard enhancements to request (uv.go KeyboardEnhancements,
    TERM-066): five switches, bits 1/2/4/8/16 on the wire.

    `KeyboardEnhancements(flags)` is `NewKeyboardEnhancements`: a zero or
    negative flags value is no enhancements, and only bits 1 (disambiguate)
    and 2 (report event types) are read. The fieldwise constructor sets
    the other three switches, which `Flags()` maps back to all five bits
    (alternate keys 4, all-keys-as-escapes 8, associated text 16).
    """

    var disambiguate_escape_codes: Bool
    var report_event_types: Bool
    var report_alternate_keys: Bool
    var report_all_keys_as_escape_codes: Bool
    var report_associated_text: Bool

    def __init__(
        out self,
        disambiguate_escape_codes: Bool = False,
        report_event_types: Bool = False,
        report_alternate_keys: Bool = False,
        report_all_keys_as_escape_codes: Bool = False,
        report_associated_text: Bool = False,
    ):
        self.disambiguate_escape_codes = disambiguate_escape_codes
        self.report_event_types = report_event_types
        self.report_alternate_keys = report_alternate_keys
        self.report_all_keys_as_escape_codes = report_all_keys_as_escape_codes
        self.report_associated_text = report_associated_text

    def __init__(out self, flags: Int):
        # NewKeyboardEnhancements(flags): <= 0 is empty, only bits 1 and 2.
        if flags <= 0:
            self.disambiguate_escape_codes = False
            self.report_event_types = False
        else:
            self.disambiguate_escape_codes = flags & 1 != 0
            self.report_event_types = flags & 2 != 0
        self.report_alternate_keys = False
        self.report_all_keys_as_escape_codes = False
        self.report_associated_text = False

    def flags(self) -> Int:
        """Flags: the five switches back as wire bits (TERM-066)."""
        var bits = 0
        if self.disambiguate_escape_codes:
            bits |= KITTY_DISAMBIGUATE_ESCAPE_CODES
        if self.report_event_types:
            bits |= KITTY_REPORT_EVENT_TYPES
        if self.report_alternate_keys:
            bits |= KITTY_REPORT_ALTERNATE_KEYS
        if self.report_all_keys_as_escape_codes:
            bits |= KITTY_REPORT_ALL_KEYS_AS_ESCAPE_CODES
        if self.report_associated_text:
            bits |= KITTY_REPORT_ASSOCIATED_TEXT
        return bits


def new_keyboard_enhancements(flags: Int) -> KeyboardEnhancements:
    """uv.go NewKeyboardEnhancements (TERM-066): see KeyboardEnhancements."""
    return KeyboardEnhancements(flags)


def _kitty_keyboard(flags: Int, mode: Int) -> String:
    """x/ansi kitty.go KittyKeyboard: `CSI = flags ; mode u`."""
    return "\x1b[=" + String(flags) + ";" + String(mode) + "u"


def _encode_keyboard_enhancements(flags: Int) -> String:
    """uv.go EncodeKeyboardEnhancements: push flags with mode 1."""
    return _kitty_keyboard(flags, 1)


def encode_keyboard_enhancements(ke: Optional[KeyboardEnhancements]) -> String:
    """uv.go EncodeKeyboardEnhancements (TERM-067): enabling the
    enhancements writes `CSI = <flags> ; 1 u`; no enhancements (upstream
    nil) writes the reset `CSI = 0 ; 1 u`. The screen re-asserts the same
    bytes on alt-screen enter/exit and reset (TERM-179/TERM-180, W1.11)."""
    if ke != None:
        return _encode_keyboard_enhancements(ke.value().flags())
    return _encode_keyboard_enhancements(0)


# --- the cursor (uv.go) --------------------------------------------------------


@fieldwise_init
struct Cursor(Copyable, Movable):
    """The terminal cursor state (uv.go Cursor). `color` None means the
    terminal default; the initial screen cursor is None (hidden)."""

    var x: Int
    var y: Int
    var color: Color
    var shape: CursorShape
    var blink: Bool
    var hidden: Bool
    var has_color: Bool


def new_cursor(x: Int, y: Int) -> Cursor:
    """NewCursor: block, blinking, visible, default colour."""
    return Cursor(
        x,
        y,
        Color(NoColor(0)),
        CursorShape(CURSOR_BLOCK),
        True,
        False,
        False,
    )


# --- the screen ----------------------------------------------------------------


struct TerminalScreen(Movable, Screen):
    """A terminal screen: window + renderer + render buffer plus the
    terminal state alt screen/cursor/modes manage (uv.go TerminalScreen,
    00 §4.18). Output is queued in `buf` and committed to the writer side
    (`w_out`) by `flush`; tests read it with `take_output`."""

    var win: Window
    var rend: TerminalRenderer
    var rbuf: RenderBuffer
    var buf: String
    var w_out: String

    var env: Environ
    var profile: Int

    var alt_screen_: Bool
    var keyboard_enhancements_: Optional[KeyboardEnhancements]
    var bracketed_paste_: Bool
    var mouse_mode_: Int
    var mouse_encoding_: Int
    var cursor: Optional[Cursor]
    var background_color_: Optional[Color]
    var foreground_color_: Optional[Color]
    var progress_bar_: Optional[ProgressBar]
    var program_status_: Optional[ProgramStatus]
    var window_title_: String
    var sync_updates: Bool
    var reset_tabs: Bool
    var width_method_override: Bool

    def __init__(
        out self,
        env: Environ = Environ(),
        is_tty: Bool = False,
        hard_tabs: Bool = False,
    ) raises:
        """NewTerminalScreen: inline mode by default (TERM-178), profile
        detected from the writer/env (TERM-189). `hard_tabs` is the
        console's termios tab state (upstream optimizeMovements): it
        decides `reset_tabs`, the DECST8C on Restore (TERM-009/TERM-011;
        the W1.1 Terminal passes its console's state). Backspace-based
        cursor optimization stays with the renderer's termios wiring
        (W1.9), which this writer model does not carry."""
        self.win = Window(0, 0)
        self.profile = detect_color_profile(env, is_tty)
        self.rend = TerminalRenderer(env.term, self.profile)
        self.rend.set_fullscreen(False)
        self.rend.set_relative_cursor(True)
        self.rend.set_color_profile(self.profile)
        self.rbuf = new_render_buffer(0, 0)
        self.buf = String()
        self.w_out = String()
        self.env = env.copy()
        self.alt_screen_ = False
        self.keyboard_enhancements_ = Optional[KeyboardEnhancements](None)
        self.bracketed_paste_ = False
        self.mouse_mode_ = MOUSE_MODE_NONE
        self.mouse_encoding_ = MOUSE_ENCODING_LEGACY
        self.cursor = Optional[Cursor](None)
        self.background_color_ = Optional[Color](None)
        self.foreground_color_ = Optional[Color](None)
        self.progress_bar_ = Optional[ProgressBar](None)
        self.program_status_ = Optional[ProgramStatus](None)
        self.window_title_ = String()
        self.sync_updates = False
        self.reset_tabs = hard_tabs
        self.width_method_override = False
        self.rend.set_map_newline(False)

    # --- Screen surface (delegated to the window) --------------------------

    def bounds(self) raises -> Rectangle:
        return self.win.bounds()

    def cell_at(self, x: Int, y: Int) raises -> Optional[Cell]:
        return self.win.cell_at(x, y)

    def set_cell(mut self, x: Int, y: Int, c: Optional[Cell]) raises:
        self.win.set_cell(x, y, c)

    def width(self) raises -> Int:
        return self.win.width()

    def height(self) raises -> Int:
        return self.win.height()

    def width_method(self) raises -> WidthMethod:
        return self.win.width_method()

    def string_width(self, str: String) raises -> Int:
        return self.win.width_method().string_width(str)

    def set_width_method(mut self, method: WidthMethod):
        """SetWidthMethod: an explicit override that propagates to the
        window and renderer (and suppresses mode-2027 negotiation)."""
        self.width_method_override = True
        self.win.set_width_method(method)
        self.rend.set_width_method(method)

    def set_color_profile(mut self, profile: Int):
        """TERM-189: override the detected profile."""
        self.profile = profile
        self.rend.set_color_profile(profile)

    # --- mode 2027 negotiation (W1.1 lifecycle port, TERM-017..TERM-019) ------

    def request_grapheme_width(mut self):
        """TERM-017: queue `CSI ? 2027 $p` (DECRQM for Unicode core). The
        Terminal's Start calls this unless the width method was
        overridden; the reply gates `enable_grapheme_width`."""
        self.buf += REQUEST_MODE_2027

    def enable_grapheme_width(mut self):
        """TERM-018: queue `CSI ? 2027 h` when the mode is settable/active.
        A no-op when the application overrode the width method (upstream
        enableGraphemeWidth). The caller commits it with the next flush."""
        if self.width_method_override:
            return
        self.buf += SET_MODE_2027

    def set_width_method_override(mut self):
        """TERM-019: an explicit width-method choice on the screen
        suppresses the automatic mode-2027 negotiation (the no-arg seam
        the W1.1 Terminal exposes; `set_width_method` below also
        propagates a concrete method)."""
        self.width_method_override = True

    # --- lifecycle ------------------------------------------------------------

    def resize(mut self, width: Int, height: Int) raises:
        """TERM-188: resize window, render buffer and renderer; the next
        render erases (the renderer latches the real size change)."""
        self.win.resize(width, height)
        self.rbuf.resize(width, height)
        self.rend.resize(width, height)
        self.rend.erase()

    def display(mut self, d: Optional[StyledString]) raises:
        """TERM-184: clear the window, draw `d` over the full bounds,
        render and flush. A None drawable re-renders only."""
        if d != None:
            self.win.clear()
            d.value().draw(self.win, self.win.bounds())
        self.render()
        self.flush()

    def render(mut self) raises:
        """TERM-183: copy non-zero window cells into the render buffer
        stepping by cell width (min 1), then render and pull the renderer's
        flushed output into `buf`."""
        var h = self.win.height()
        var w = self.win.width()
        var y = 0
        while y < h:
            var x = 0
            while x < w:
                var cell = self.win.cell_at(x, y)
                if cell == None or cell.value().is_zero():
                    x += 1
                    continue
                self.rbuf.set_cell(x, y, cell)
                var cw = cell.value().width
                if cw <= 0:
                    cw = 1
                x += cw
            y += 1
        self.rbuf = self.rend.render(self.rbuf.copy())
        self.rend.flush()
        self.buf += self.rend.take_output()

    def flush(mut self) raises:
        """TERM-181/TERM-182: move the cursor (queued in the renderer;
        upstream writes it with the next render), then commit `buf` to the
        writer — wrapped in mode 2026 when synchronized updates are on,
        else in hide/show cursor when the cursor is visible. Empty output
        writes nothing."""
        if (
            self.cursor != None
            and not self.cursor.value().hidden
            and self.cursor.value().x >= 0
            and self.cursor.value().y >= 0
        ):
            self.rend.move_to(self.cursor.value().x, self.cursor.value().y)
        elif not self.alt_screen_:
            # Inline mode: a hidden cursor dangling at the last column can
            # wrap lines, so park it at column 0 of the same row.
            var pos = self.rend.position()
            if pos[0] >= self.win.width() - 1:
                self.rend.move_to(0, pos[1])

        var visible = self.cursor != None and not self.cursor.value().hidden
        var out = String()
        if len(self.buf.bytes()) > 0:
            if self.sync_updates:
                out += SET_MODE_SYNCHRONIZED_OUTPUT
            elif visible:
                out += HIDE_CURSOR
            out += self.buf
            if self.sync_updates:
                out += RESET_MODE_SYNCHRONIZED_OUTPUT
            elif visible:
                out += SHOW_CURSOR
        self.w_out += out
        self.buf = String()

    # --- alt screen (TERM-179/TERM-180) --------------------------------------

    def enter_alt_screen(mut self):
        """TERM-179: `CSI ? 1049 h`, re-assert cursor visibility and kitty
        flags; once: save the cursor model, erase, fullscreen + absolute
        cursor."""
        var sb = String()
        sb += SET_MODE_ALT_SCREEN
        if self.cursor == None or self.cursor.value().hidden:
            sb += HIDE_CURSOR
        else:
            sb += SHOW_CURSOR
        if self.keyboard_enhancements_ != None:
            sb += _encode_keyboard_enhancements(
                self.keyboard_enhancements_.value().flags()
            )
        self.buf += sb
        if not self.alt_screen_:
            self.rend.save_cursor()
            self.rend.erase()
            self.rend.set_fullscreen(True)
            self.rend.set_relative_cursor(False)
            self.alt_screen_ = True

    def exit_alt_screen(mut self):
        """TERM-180: `CSI ? 1049 l`, re-assert cursor visibility and kitty
        flags; once: restore the saved cursor model, erase, inline +
        relative cursor."""
        var sb = String()
        sb += RESET_MODE_ALT_SCREEN
        if self.cursor == None or self.cursor.value().hidden:
            sb += HIDE_CURSOR
        else:
            sb += SHOW_CURSOR
        if self.keyboard_enhancements_ != None:
            sb += _encode_keyboard_enhancements(
                self.keyboard_enhancements_.value().flags()
            )
        self.buf += sb
        if self.alt_screen_:
            self.rend.restore_cursor()
            self.rend.erase()
            self.rend.set_fullscreen(False)
            self.rend.set_relative_cursor(True)
            self.alt_screen_ = False

    def alt_screen(self) -> Bool:
        return self.alt_screen_

    # --- cursor (TERM-181) ----------------------------------------------------

    def hide_cursor(mut self):
        self.buf += HIDE_CURSOR
        if self.cursor != None:
            var c = self.cursor.take()
            c.hidden = True
            self.cursor = Optional[Cursor](c^)

    def show_cursor(mut self):
        self.buf += SHOW_CURSOR
        if self.cursor != None:
            var c = self.cursor.take()
            c.hidden = False
            self.cursor = Optional[Cursor](c^)
        else:
            self.cursor = Optional[Cursor](new_cursor(-1, -1))

    def cursor_visible(self) -> Bool:
        return self.cursor != None and not self.cursor.value().hidden

    def set_cursor_position(mut self, x: Int, y: Int):
        if self.cursor == None:
            var c = new_cursor(x, y)
            c.hidden = True
            self.cursor = Optional[Cursor](c^)
        else:
            var c = self.cursor.take()
            c.x = x
            c.y = y
            self.cursor = Optional[Cursor](c^)

    def cursor_position(self) -> Tuple[Int, Int]:
        if self.cursor != None:
            return (self.cursor.value().x, self.cursor.value().y)
        return (-1, -1)

    def set_cursor_style(mut self, shape: CursorShape, blink: Bool):
        self.buf += encode_cursor_style(shape, blink)
        if self.cursor == None:
            self.cursor = Optional[Cursor](new_cursor(-1, -1))
        var c = self.cursor.take()
        c.shape = shape.copy()
        c.blink = blink
        self.cursor = Optional[Cursor](c^)

    def cursor_style(self) -> Tuple[CursorShape, Bool]:
        if self.cursor != None:
            return (self.cursor.value().shape.copy(), self.cursor.value().blink)
        return (CursorShape(CURSOR_BLOCK), True)

    def set_cursor_color(mut self, c: Color):
        self.buf += encode_cursor_color(c)
        if self.cursor == None:
            self.cursor = Optional[Cursor](new_cursor(-1, -1))
        var cur = self.cursor.take()
        cur.color = c.copy()
        cur.has_color = not c.isa[NoColor]()
        self.cursor = Optional[Cursor](cur^)

    def cursor_color(self) -> Optional[Color]:
        if self.cursor != None and self.cursor.value().has_color:
            return Optional[Color](self.cursor.value().color.copy())
        return Optional[Color](None)

    # --- colours --------------------------------------------------------------

    def set_background_color(mut self, c: Color):
        self.buf += encode_background_color(c)
        self.background_color_ = Optional[Color](c.copy())

    def background_color(self) -> Optional[Color]:
        return self.background_color_.copy()

    def set_foreground_color(mut self, c: Color):
        self.buf += encode_foreground_color(c)
        self.foreground_color_ = Optional[Color](c.copy())

    def foreground_color(self) -> Optional[Color]:
        return self.foreground_color_.copy()

    # --- modes (TERM-187: setters always queue, no change detection) ---------

    def enable_bracketed_paste(mut self):
        self.buf += encode_bracketed_paste(True)
        self.bracketed_paste_ = True

    def disable_bracketed_paste(mut self):
        self.buf += encode_bracketed_paste(False)
        self.bracketed_paste_ = False

    def bracketed_paste(self) -> Bool:
        return self.bracketed_paste_

    def set_synchronized_updates(mut self, enabled: Bool):
        """TERM-182: mode 2026 gating is applied by `flush`."""
        self.sync_updates = enabled

    def synchronized_updates(self) -> Bool:
        return self.sync_updates

    def set_mouse_mode(mut self, mode: Int):
        self.buf += encode_mouse_mode(mode)
        self.mouse_mode_ = mode

    def mouse_mode(self) -> Int:
        return self.mouse_mode_

    def set_mouse_encoding(mut self, enc: Int):
        self.buf += encode_mouse_encoding(enc)
        self.mouse_encoding_ = enc

    def mouse_encoding(self) -> Int:
        return self.mouse_encoding_

    def set_window_title(mut self, title: String):
        self.buf += encode_window_title(title)
        self.window_title_ = title

    def window_title(self) -> String:
        return self.window_title_

    def set_keyboard_enhancements(mut self, ke: Optional[KeyboardEnhancements]):
        if ke != None:
            self.buf += _encode_keyboard_enhancements(ke.value().flags())
        else:
            self.buf += _encode_keyboard_enhancements(0)
        self.keyboard_enhancements_ = ke.copy()

    def keyboard_enhancements(self) -> Optional[KeyboardEnhancements]:
        return self.keyboard_enhancements_.copy()

    def set_progress_bar(mut self, pb: Optional[ProgressBar]) raises:
        if pb != None:
            self.buf += encode_progress_bar(pb.value())
        else:
            self.buf += encode_progress_bar()
        self.progress_bar_ = pb.copy()

    def progress_bar(self) -> Optional[ProgressBar]:
        return self.progress_bar_.copy()

    def set_program_status(mut self, ps: Optional[ProgramStatus]) raises:
        if ps != None:
            self.buf += encode_program_status(ps.value())
        else:
            self.buf += encode_program_status()
        self.program_status_ = ps.copy()

    def program_status(self) -> Optional[ProgramStatus]:
        return self.program_status_.copy()

    # --- stop/suspend and resume (TERM-185/TERM-186) --------------------------

    def reset(mut self) raises:
        """TERM-185: reset the terminal to defaults for stop/suspend —
        kitty pop (twice when in alt screen, like upstream), leave alt
        screen, mouse off + legacy encoding, show the cursor (unless it was
        explicitly hidden), DECSCUSR 0 for a non-default shape, colour
        resets, paste off, empty title, progress reset; then queue the move
        to the last row (written by the next render, upstream). Program
        status is deliberately kept: done/error records outlive programs."""
        var sb = String()
        var has_ke = self.keyboard_enhancements_ != None
        if self.alt_screen_:
            if has_ke:
                sb += _kitty_keyboard(0, 1)
            sb += RESET_MODE_ALT_SCREEN
        if has_ke:
            sb += _kitty_keyboard(0, 1)
        if self.mouse_mode_ != MOUSE_MODE_NONE:
            sb += encode_mouse_mode(MOUSE_MODE_NONE)
        if self.mouse_encoding_ != MOUSE_ENCODING_LEGACY:
            sb += encode_mouse_encoding(MOUSE_ENCODING_LEGACY)
        if self.cursor == None or not self.cursor.value().hidden:
            sb += SHOW_CURSOR
        if self.cursor != None:
            var c = self.cursor.value().copy()
            if Int(c.shape.value) != CURSOR_BLOCK or not c.blink:
                sb += SET_CURSOR_STYLE_DEFAULT
            if c.has_color:
                sb += encode_cursor_color(Color(NoColor(0)))
        if self.background_color_ != None:
            sb += encode_background_color(Color(NoColor(0)))
        if self.foreground_color_ != None:
            sb += encode_foreground_color(Color(NoColor(0)))
        if self.bracketed_paste_:
            sb += encode_bracketed_paste(False)
        if self.window_title_.byte_length() > 0:
            sb += encode_window_title("")
        if self.progress_bar_ != None:
            if Int(self.progress_bar_.value().state.value) != PROGRESS_NONE:
                sb += encode_progress_bar()
        self.buf += sb
        # Go to the bottom of the screen, after all the resets.
        self.rend.move_to(0, self.win.height() - 1)

    def restore(mut self) raises:
        """TERM-186: re-apply everything Reset turned off from stored
        state, then render (which also writes Reset's deferred cursor
        move)."""
        var sb = String()
        if self.reset_tabs:
            sb += SET_TAB_EVERY_8_COLUMNS
        if self.alt_screen_:
            sb += SET_MODE_ALT_SCREEN
        if self.cursor != None and not self.cursor.value().hidden:
            sb += SHOW_CURSOR
        else:
            sb += HIDE_CURSOR
        if self.keyboard_enhancements_ != None:
            sb += _encode_keyboard_enhancements(
                self.keyboard_enhancements_.value().flags()
            )
        if self.mouse_mode_ != MOUSE_MODE_NONE:
            sb += encode_mouse_mode(self.mouse_mode_)
        if self.mouse_encoding_ != MOUSE_ENCODING_LEGACY:
            sb += encode_mouse_encoding(self.mouse_encoding_)
        if self.cursor != None:
            var c = self.cursor.value().copy()
            if Int(c.shape.value) != CURSOR_BLOCK or not c.blink:
                sb += encode_cursor_style(c.shape, c.blink)
            if c.has_color:
                sb += encode_cursor_color(c.color)
        if self.background_color_ != None:
            sb += encode_background_color(self.background_color_.value())
        if self.foreground_color_ != None:
            sb += encode_foreground_color(self.foreground_color_.value())
        if self.bracketed_paste_:
            sb += encode_bracketed_paste(True)
        if self.window_title_.byte_length() > 0:
            sb += encode_window_title(self.window_title_)
        if self.progress_bar_ != None:
            if Int(self.progress_bar_.value().state.value) != PROGRESS_NONE:
                sb += encode_progress_bar(self.progress_bar_.value())
        if self.program_status_ != None:
            sb += encode_program_status(self.program_status_.value())
        self.buf += sb
        # After the restore commands, so they are ordered before the
        # render's output in the buffer.
        self.render()

    # --- raw writes and test access -------------------------------------------

    def write_string(mut self, str: String):
        """WriteString: queue raw bytes for the next flush."""
        self.buf += str

    # --- unmanaged insertion (TERM-177, task W1.10) ---------------------------

    def insert_above(mut self, content: String) raises:
        """InsertAbove: insert `content` above the frame, pushing the
        current content down (TERM-177). Writes directly to the writer (no
        Flush needed): CR, CUD to the screen's last row, `offset` newlines
        to scroll (offset = line count plus the extra rows a line wider
        than the terminal wraps onto), CUU back to the top, IL(offset),
        then each line + EL0 + CR LF. Sets the model cursor to (0, 0).
        Empty content is a no-op. The prepended lines are unmanaged: the
        renderer neither clears nor updates them."""
        if len(content.bytes()) == 0:
            return

        var sb = String()
        var w = self.win.width()
        var h = self.win.height()
        var y = self.rend.position()[1]

        sb += "\r"
        var down = h - y - 1
        if down > 0:
            sb += cursor_down(down)

        var lines = content.split("\n")
        var offset = len(lines)
        for line in lines:
            var line_width = self.win.width_method().string_width(String(line))
            if w > 0 and line_width > w:
                offset += line_width // w

        sb += _repeat("\n", offset)

        var up = offset + h - 1
        sb += cursor_up(up)
        sb += insert_line(offset)
        for line in lines:
            sb += String(line)
            sb += ERASE_LINE_RIGHT
            sb += "\r\n"

        self.rend.set_position(0, 0)
        # Direct write: bypasses the renderer's buffer and `buf` entirely.
        self.w_out += sb

    def take_output(mut self) -> String:
        """Test helper: everything committed to the writer so far."""
        var o = self.w_out
        self.w_out = String()
        return o


def new_terminal_screen(
    env: Environ = Environ(), is_tty: Bool = False
) raises -> TerminalScreen:
    """NewTerminalScreen."""
    return TerminalScreen(env, is_tty)
