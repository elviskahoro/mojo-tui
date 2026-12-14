"""tui.tea.renderer: the cursed renderer — View to terminal, insert-above,
frame ticker surface (task W3.7).

Port of charmbracelet/bubbletea `cursed_renderer.go` (plus the renderer
slices of `renderer.go` and `tea.go`) at the pinned commit
6b30ecf3280d88d949dcc916bb91fc5e9d56f667, covering spec 02 §4.11
(view -> terminal, RT-118..RT-144) and §4.12 (insert above / `Println`,
RT-145..RT-149). §4.13 (frame rate and idle parking, RT-150..RT-155) lives
in `tui.tea.ticker`. Upstream is read for behaviour only; byte formats come
from the pinned x/ansi v0.11.9 and the committed goldens
(tests/goldens/bubbletea/program and .../print).

The cursed renderer owns the *View*-level terminal state: which screen
(inline/alt), modes (paste, focus, mouse), window title, kitty keyboard /
modifyOtherKeys, cursor colour/style/visibility, terminal colours,
progress bar (OSC 9;4) and program status (OSC 7501). It diffs frames with
the W1.9/W1.10 `tui.term.TerminalRenderer` over a `tui.term.ScreenBuffer`
cell buffer — exactly like upstream composes uv.TerminalRenderer +
uv.ScreenBuffer — and is deliberately *not* built on the W1.11
`tui.term.TerminalScreen` (that is uv's own screen API; bubbletea does not
use it).

Structural notes (Go -> Mojo):
- Go's `*View` last-view is `Optional[View]`; `viewEquals` is a free
  function (`view_equals`).
- Go's io.Writer is the `w_out` accumulator; `flush`/`close` move wrapped
  bytes into it. Tests read and clear it with `take_output`.
- The uv renderer's writer side is drained into `buf` after every
  `scr.flush()` (upstream passes `&s.buf` as the writer directly).
- `Println` while the alt screen is active is a D6 deviation (RT-049):
  upstream still emits the insert-above sequence; this port writes
  nothing. See docs/spec-corrections.md.
- Mode-2027 (Unicode core) negotiation replies are the input loop's job
  (W3.6); `set_width_method` is the explicit override this side owns.
- `View.OnMouse` needs the program loop's message dispatch (W3.6,
  RT-101) and is deferred with it.
"""

from std.collections import List

from tui.term.buffer import Rectangle, ScreenBuffer, new_screen_buffer, rect
from tui.term.cell import Cell
from tui.term.cellcolor import PROFILE_TRUE_COLOR
from tui.term.color import Color, NoColor, RGB, color_hex
from tui.term.mode_encoders import (
    CURSOR_BAR,
    CURSOR_BLOCK,
    CURSOR_UNDERLINE,
    PROGRESS_DEFAULT,
    PROGRESS_ERROR,
    PROGRESS_INDETERMINATE,
    PROGRESS_NONE,
    PROGRESS_WARNING,
    STATE_CLEAR,
    CursorShape,
    ProgressBar,
    ProgressBarState,
    ProgramStatus,
    encode_background_color,
    encode_cursor_color,
    encode_foreground_color,
    encode_progress_bar,
    encode_program_status,
    encode_window_title,
)
from tui.term.renderer import (
    ERASE_LINE_RIGHT,
    ERASE_SCREEN_BELOW,
    TerminalRenderer,
    cursor_down,
    cursor_up,
    insert_line,
)
from tui.term.screen import (
    HIDE_CURSOR,
    RESET_MODE_ALT_SCREEN,
    RESET_MODE_SYNCHRONIZED_OUTPUT,
    SET_MODE_ALT_SCREEN,
    SET_MODE_SYNCHRONIZED_OUTPUT,
    SET_TAB_EVERY_8_COLUMNS,
    SHOW_CURSOR,
    Environ,
    _kitty_keyboard,
)
from tui.term.styled import StyledString
from tui.term.width import GRAPHEME_WIDTH, WidthMethod


# --- sequences not owned by tui.term (x/ansi v0.11.9 mode.go / kitty.go) ------

comptime SET_MODE_BRACKETED_PASTE = "\x1b[?2004h"  # SetModeBracketedPaste
comptime RESET_MODE_BRACKETED_PASTE = "\x1b[?2004l"  # ResetModeBracketedPaste
comptime SET_MODE_FOCUS_EVENT = "\x1b[?1004h"  # SetModeFocusEvent
comptime RESET_MODE_FOCUS_EVENT = "\x1b[?1004l"  # ResetModeFocusEvent

comptime SET_MODE_MOUSE_BUTTON_EVENT = "\x1b[?1002h"  # SetModeMouseButtonEvent
comptime SET_MODE_MOUSE_ANY_EVENT = "\x1b[?1003h"  # SetModeMouseAnyEvent
comptime SET_MODE_MOUSE_EXT_SGR = "\x1b[?1006h"  # SetModeMouseExtSgr
comptime RESET_MODE_MOUSE_BUTTON_EVENT = "\x1b[?1002l"
comptime RESET_MODE_MOUSE_ANY_EVENT = "\x1b[?1003l"
comptime RESET_MODE_MOUSE_EXT_SGR = "\x1b[?1006l"

comptime SET_MODIFY_OTHER_KEYS_2 = "\x1b[>4;2m"  # SetModifyOtherKeys2
comptime RESET_MODIFY_OTHER_KEYS = "\x1b[>4m"  # ResetModifyOtherKeys

comptime POP_KITTY_KEYBOARD = "\x1b[<1u"  # PopKittyKeyboard(1)
comptime REQUEST_KITTY_KEYBOARD = "\x1b[?u"  # RequestKittyKeyboard

comptime SET_MODE_UNICODE_CORE = "\x1b[?2027h"  # SetModeUnicodeCore
comptime RESET_MODE_UNICODE_CORE = "\x1b[?2027l"  # ResetModeUnicodeCore

comptime SET_CURSOR_STYLE_DEFAULT = "\x1b[0 q"  # ansi.SetCursorStyle(0)
comptime RESET_CURSOR_COLOR = "\x1b]112\x07"  # ansi.ResetCursorColor
comptime RESET_FOREGROUND_COLOR = "\x1b]110\x07"  # ansi.ResetForegroundColor
comptime RESET_BACKGROUND_COLOR = "\x1b]111\x07"  # ansi.ResetBackgroundColor

# bubbletea MouseMode (tea.go): none / cell motion / all motion. Distinct
# from uv's five-mode MOUSE_MODE_* surface in tui.term.screen.
comptime TEA_MOUSE_MODE_NONE = 0
comptime TEA_MOUSE_MODE_CELL_MOTION = 1
comptime TEA_MOUSE_MODE_ALL_MOTION = 2


def push_kitty_keyboard(flags: Int) -> String:
    """ansi.PushKittyKeyboard: `CSI > flags u`."""
    return "\x1b[>" + String(flags) + "u"


def set_cursor_style_num(style: Int) -> String:
    """ansi.SetCursorStyle(n): `CSI Ps SP q` straight from the encoded
    integer (0 is the close-time reset; the tea CursorShape pair encodes
    through `CursorShape.encode`)."""
    return "\x1b[" + String(style) + " q"


def _repeat(s: String, n: Int) -> String:
    var out = String()
    var i = 0
    while i < n:
        out += s
        i += 1
    return out


def rect_equals(a: Rectangle, b: Rectangle) -> Bool:
    return (
        a.min.x == b.min.x
        and a.min.y == b.min.y
        and a.max.x == b.max.x
        and a.max.y == b.max.y
    )


# --- the View (tea.go View / Cursor / KeyboardEnhancements / ProgressBar) ----


@fieldwise_init
struct Cursor(Copyable, Movable):
    """A cursor on the terminal screen (tea.go Cursor): position relative
    to the frame origin, optional colour, shape and blink. Presence in a
    View means the cursor is shown (upstream's non-nil *Cursor)."""

    var x: Int
    var y: Int
    var color: Optional[Color]
    var shape: CursorShape
    var blink: Bool


def new_cursor(x: Int, y: Int) -> Cursor:
    """NewCursor (RT-134): block, blinking, no colour, at (x, y)."""
    return Cursor(
        x,
        y,
        Optional[Color](None),
        CursorShape(CURSOR_BLOCK),
        True,
    )


struct KeyboardEnhancements(Copyable, Movable):
    """The keyboard enhancements a View requests (tea.go). Unlike uv's
    KeyboardEnhancements (tui.term.screen), the flags always include bit 1:
    bubbletea permanently requests basic key disambiguation
    (keyboardEnhancementsFlags, RT-129)."""

    var report_event_types: Bool
    var report_alternate_keys: Bool
    var report_all_keys_as_escape_codes: Bool
    var report_associated_text: Bool

    def __init__(
        out self,
        report_event_types: Bool = False,
        report_alternate_keys: Bool = False,
        report_all_keys_as_escape_codes: Bool = False,
        report_associated_text: Bool = False,
    ):
        self.report_event_types = report_event_types
        self.report_alternate_keys = report_alternate_keys
        self.report_all_keys_as_escape_codes = report_all_keys_as_escape_codes
        self.report_associated_text = report_associated_text

    def flags(self) -> Int:
        """keyboardEnhancementsFlags: 1 (disambiguate) always, plus
        2/4/8/16 for the four switches (RT-129)."""
        var flags = 1
        if self.report_event_types:
            flags |= 2
        if self.report_alternate_keys:
            flags |= 4
        if self.report_all_keys_as_escape_codes:
            flags |= 8
        if self.report_associated_text:
            flags |= 16
        return flags


def progress_bar_state_string(state: ProgressBarState) -> String:
    """ProgressBarState.String (RT-138): "None".."Warning"; values outside
    the known range return "Unknown" (tui.term's TERM-104 string stops at
    the known states, matching uv)."""
    var v = Int(state.value)
    if v == PROGRESS_NONE:
        return "None"
    if v == PROGRESS_DEFAULT:
        return "Default"
    if v == PROGRESS_ERROR:
        return "Error"
    if v == PROGRESS_INDETERMINATE:
        return "Indeterminate"
    if v == PROGRESS_WARNING:
        return "Warning"
    return "Unknown"


struct View(Copyable, Movable):
    """A View (tea.go): the declarative terminal state the model returns
    from `view()`. `content` is styled text (SGR + OSC 8); the rest are
    terminal modes the renderer reconciles frame by frame."""

    var content: String
    var alt_screen: Bool
    var cursor: Optional[Cursor]
    var foreground_color: Optional[Color]
    var background_color: Optional[Color]
    var window_title: String
    var progress_bar: Optional[ProgressBar]
    var program_status: Optional[ProgramStatus]
    var report_focus: Bool
    var disable_bracketed_paste: Bool
    var mouse_mode: Int
    var keyboard_enhancements: KeyboardEnhancements
    # Stands in for upstream's OnMouse callback (function values cannot be
    # stored in structs here): an app-chosen tag naming the handler.
    var on_mouse: String

    def __init__(out self, content: String = ""):
        self.content = content.copy()
        self.alt_screen = False
        self.cursor = Optional[Cursor](None)
        self.foreground_color = Optional[Color](None)
        self.background_color = Optional[Color](None)
        self.window_title = String()
        self.progress_bar = Optional[ProgressBar](None)
        self.program_status = Optional[ProgramStatus](None)
        self.report_focus = False
        self.disable_bracketed_paste = False
        self.mouse_mode = TEA_MOUSE_MODE_NONE
        self.keyboard_enhancements = KeyboardEnhancements()
        self.on_mouse = String()


def new_view(content: String) -> View:
    """NewView (tea.go)."""
    return View(content)


def _color_opt_equal(a: Optional[Color], b: Optional[Color]) -> Bool:
    """colour equality for viewEquals: None means the terminal default on
    both sides; otherwise compare by kind and hex."""
    if a == None and b == None:
        return True
    if a == None or b == None:
        return False
    var ca = a.value().copy()
    var cb = b.value().copy()
    if ca.isa[NoColor]() != cb.isa[NoColor]():
        return False
    if ca.isa[NoColor]():
        return True
    return color_hex(ca) == color_hex(cb)


def _cursor_opt_equal(a: Optional[Cursor], b: Optional[Cursor]) -> Bool:
    if (a == None) != (b == None):
        return False
    if a == None:
        return True
    var ca = a.value().copy()
    var cb = b.value().copy()
    if ca.x != cb.x or ca.y != cb.y:
        return False
    if ca.blink != cb.blink:
        return False
    if Int(ca.shape.value) != Int(cb.shape.value):
        return False
    return _color_opt_equal(ca.color, cb.color)


def _progress_opt_equal(a: Optional[ProgressBar], b: Optional[ProgressBar]) -> Bool:
    if (a == None) != (b == None):
        return False
    if a == None:
        return True
    var pa = a.value().copy()
    var pb = b.value().copy()
    if Int(pa.state.value) != Int(pb.state.value):
        return False
    return pa.value == pb.value


def _program_status_opt_equal(
    a: Optional[ProgramStatus], b: Optional[ProgramStatus]
) -> Bool:
    if (a == None) != (b == None):
        return False
    if a == None:
        return True
    var pa = a.value().copy()
    var pb = b.value().copy()
    return (
        pa.state == pb.state
        and pa.id == pb.id
        and pa.app == pb.app
        and pa.kind == pb.kind
        and pa.title == pb.title
        and pa.message == pb.message
        and pa.progress == pb.progress
        and pa.has_progress == pb.has_progress
    )


def view_equals(a: View, b: View) -> Bool:
    """viewEquals (cursed_renderer.go, RT-119): every field a frame depends
    on — content, modes, cursor, colours, title, progress, status (and
    therefore the kitty flags). OnMouse is not compared (upstream leaves
    it out too)."""
    if not _program_status_opt_equal(a.program_status, b.program_status):
        return False
    if a.content != b.content:
        return False
    if a.alt_screen != b.alt_screen:
        return False
    if a.disable_bracketed_paste != b.disable_bracketed_paste:
        return False
    if a.report_focus != b.report_focus:
        return False
    if a.mouse_mode != b.mouse_mode:
        return False
    if a.window_title != b.window_title:
        return False
    if not _color_opt_equal(a.foreground_color, b.foreground_color):
        return False
    if not _color_opt_equal(a.background_color, b.background_color):
        return False
    if a.keyboard_enhancements.flags() != b.keyboard_enhancements.flags():
        return False
    if not _cursor_opt_equal(a.cursor, b.cursor):
        return False
    if not _progress_opt_equal(a.progress_bar, b.progress_bar):
        return False
    return True


# --- the cursed renderer ------------------------------------------------------


struct CursedRenderer(Movable):
    """The bubbletea renderer (cursed_renderer.go): pending view in,
    minimal terminal updates out, per frame tick."""

    var buf: String
    var scr: TerminalRenderer
    var cellbuf: ScreenBuffer
    var last_view: Optional[View]
    var env: Environ
    var width: Int
    var height: Int
    var profile: Int
    var view: View
    var hard_tabs: Bool
    var backspace: Bool
    var mapnl: Bool
    var syncd_updates: Bool
    var starting: Bool
    var pending_erase: Bool
    var view_stale: Bool
    var no_input: Bool
    var w_out: String

    def __init__(
        out self,
        env: Environ = Environ(),
        width: Int = 0,
        height: Int = 0,
    ):
        """newCursedRenderer: the cell buffer starts at the terminal size
        and the uv renderer starts inline with a relative cursor
        (RT-144)."""
        self.w_out = String()
        self.buf = String()
        self.env = env.copy()
        self.width = width
        self.height = height
        self.cellbuf = new_screen_buffer(width, height)
        self.profile = PROFILE_TRUE_COLOR
        self.view = View()
        self.last_view = Optional[View](None)
        self.hard_tabs = False
        self.backspace = False
        self.mapnl = False
        self.syncd_updates = False
        self.starting = False
        self.pending_erase = False
        self.view_stale = False
        self.no_input = False
        self.scr = TerminalRenderer(self.env.term, self.profile)
        self._reset()

    def _reset(mut self):
        """reset (cursed_renderer.go): a fresh uv renderer, always inline
        with a relative cursor (RT-144); scroll optimization on
        everywhere (RT-143: disabled only on Windows, which this port
        does not target)."""
        self.buf = String()
        self.scr = TerminalRenderer(self.env.term, self.profile)
        self.scr.set_relative_cursor(True)
        self.scr.set_fullscreen(False)
        if self.hard_tabs:
            self.scr.set_tab_stops(self.width)
        else:
            self.scr.set_tab_stops(-1)
        self.scr.set_backspace(self.backspace)
        self.scr.set_map_newline(self.mapnl)
        self.scr.set_scroll_optim(True)

    # --- configuration ------------------------------------------------------

    def set_no_input(mut self, no_input: Bool):
        """setNoInput: with input disabled the keyboard enhancement
        queries are never written (a reply would leak into the shell,
        RT-129's no-input gate)."""
        self.no_input = no_input

    def set_color_profile(mut self, profile: Int):
        self.profile = profile
        self.scr.set_color_profile(profile)

    def set_optimizations(mut self, hard_tabs: Bool, backspace: Bool, mapnl: Bool):
        """setOptimizations (RT-141/RT-142): the termios-derived movement
        optimizations. `hard_tabs` is only ever true when termios TABDLY
        is TAB0 and `backspace` when BSDLY is BS0 (the tty layer computes
        both, tea.go optimizeMovements); `mapnl` is the non-tty-input
        ONLCR workaround — LF implies column 0 in the uv renderer's
        model so its output keeps bare "\\n" (RT-142; the goldens pin
        the bytes)."""
        self.hard_tabs = hard_tabs
        self.backspace = backspace
        self.mapnl = mapnl
        if hard_tabs:
            self.scr.set_tab_stops(self.width)
        else:
            self.scr.set_tab_stops(-1)
        self.scr.set_backspace(backspace)
        self.scr.set_map_newline(mapnl)

    def set_syncd_updates(mut self, enabled: Bool):
        """setSyncdUpdates (RT-136): wrap non-empty updates in ?2026h/l."""
        self.syncd_updates = enabled

    def handle_mode_report(mut self, mode: Int, value: Int):
        """The renderer's side of tea.go's ModeReportMsg handling.

        RT-104: mode 2026 reported Reset (supported, currently off)
        enables synchronized updates. RT-105: mode 2027 reported Reset,
        Set or PermanentlySet switches to grapheme width (which emits
        enable-2027). Other modes and values change nothing."""
        if mode == 2026 and value == 2:
            self.set_syncd_updates(True)
        elif mode == 2027 and (value == 2 or value == 1 or value == 3):
            self.set_width_method(WidthMethod(GRAPHEME_WIDTH))

    def set_width_method(mut self, method: WidthMethod):
        """setWidthMethod: switch the cell buffer's width method and
        negotiate mode 2027 (Unicode core) around it."""
        if method.kind == GRAPHEME_WIDTH:
            self.scr.write_string(SET_MODE_UNICODE_CORE)
        elif self.cellbuf.method.kind == GRAPHEME_WIDTH:
            self.scr.write_string(RESET_MODE_UNICODE_CORE)
        self.cellbuf.method = method

    # --- lifecycle ------------------------------------------------------------

    def start(mut self) raises:
        """start: mark starting (restores state after a stop when the
        first flush comes); with no last view yet there is nothing to
        re-emit (the resume re-emits happen through flush)."""
        self.starting = True
        if self.last_view == None:
            return
        var lv = self.last_view.value().copy()
        if lv.alt_screen:
            self._enter_alt_screen(True)
        self._enable_text_cursor(lv.cursor != None)
        if lv.cursor != None:
            var cur = lv.cursor.value().copy()
            if cur.color != None:
                self.scr.write_string(encode_cursor_color(cur.color.value()))
            var cur_style = cur.shape.encode(cur.blink)
            if cur_style != 0 and cur_style != 1:
                self.scr.write_string(set_cursor_style_num(cur_style))
        if lv.foreground_color != None:
            self.scr.write_string(encode_foreground_color(lv.foreground_color.value()))
        if lv.background_color != None:
            self.scr.write_string(encode_background_color(lv.background_color.value()))
        if not lv.disable_bracketed_paste:
            self.scr.write_string(SET_MODE_BRACKETED_PASTE)
        if lv.report_focus:
            self.scr.write_string(SET_MODE_FOCUS_EVENT)
        if lv.mouse_mode == TEA_MOUSE_MODE_CELL_MOTION:
            self.scr.write_string(SET_MODE_MOUSE_BUTTON_EVENT)
            self.scr.write_string(SET_MODE_MOUSE_EXT_SGR)
        elif lv.mouse_mode == TEA_MOUSE_MODE_ALL_MOTION:
            self.scr.write_string(SET_MODE_MOUSE_ANY_EVENT)
            self.scr.write_string(SET_MODE_MOUSE_EXT_SGR)
        if len(lv.window_title.bytes()) > 0:
            self.scr.write_string(encode_window_title(lv.window_title))
        if lv.progress_bar != None:
            self._write_progress_bar(
                Optional[ProgressBar](lv.progress_bar.value().copy())
            )
        if lv.program_status != None:
            self._set_program_status(
                Optional[ProgramStatus](None),
                Optional[ProgramStatus](lv.program_status.value().copy()),
            )
        if not self.no_input:
            # The entry was popped on close; push a fresh one for the
            # screen being restored.
            self.scr.write_string(SET_MODIFY_OTHER_KEYS_2)
            self.scr.write_string(push_kitty_keyboard(lv.keyboard_enhancements.flags()))

    def close(mut self) raises:
        """close (RT-140, RT-124): restore the terminal — pop the kitty
        stack and reset modifyOtherKeys, move to the last frame row, exit
        alt screen (RT-124) or erase below, show a hidden cursor, disable
        paste/focus/mouse, clear a set title, reset non-default cursor
        style/colours and an active progress bar. The program status is
        deliberately left in place (RT-139: done/error reports outlive the
        program). Renderer state resets to inline/relative (RT-144) but
        the cursor position model is kept for a later resume."""
        if self.last_view != None:
            var lv = self.last_view.value().copy()
            if not self.no_input:
                self.buf += RESET_MODIFY_OTHER_KEYS
                self.buf += POP_KITTY_KEYBOARD
            # Go to the bottom of the screen (works without alt screen
            # support too); flushed before the rest of the sequence.
            self.scr.move_to(0, self.cellbuf.height() - 1)
            self.scr.flush()
            self.buf += self.scr.take_output()
            if lv.alt_screen:
                self._exit_alt_screen(True)
            else:
                self.scr.write_string(ERASE_SCREEN_BELOW)
            if lv.cursor == None:
                self._enable_text_cursor(True)
            if not lv.disable_bracketed_paste:
                self.scr.write_string(RESET_MODE_BRACKETED_PASTE)
            if lv.report_focus:
                self.scr.write_string(RESET_MODE_FOCUS_EVENT)
            if lv.mouse_mode != TEA_MOUSE_MODE_NONE:
                self.scr.write_string(RESET_MODE_MOUSE_BUTTON_EVENT)
                self.scr.write_string(RESET_MODE_MOUSE_ANY_EVENT)
                self.scr.write_string(RESET_MODE_MOUSE_EXT_SGR)
            if len(lv.window_title.bytes()) > 0:
                self.scr.write_string(encode_window_title(""))
            if lv.cursor != None:
                var cur = lv.cursor.value().copy()
                var cur_style = cur.shape.encode(cur.blink)
                if cur_style != 0 and cur_style != 1:
                    self.scr.write_string(SET_CURSOR_STYLE_DEFAULT)
                if cur.color != None:
                    self.scr.write_string(RESET_CURSOR_COLOR)
            if lv.background_color != None:
                self.scr.write_string(RESET_BACKGROUND_COLOR)
            if lv.foreground_color != None:
                self.scr.write_string(RESET_FOREGROUND_COLOR)
            if lv.progress_bar != None:
                if Int(lv.progress_bar.value().state.value) != PROGRESS_NONE:
                    self.scr.write_string(encode_progress_bar())
        if self.cellbuf.method.kind == GRAPHEME_WIDTH:
            # Make sure to turn off Unicode mode (2027).
            self.scr.write_string(RESET_MODE_UNICODE_CORE)
        self.scr.flush()
        self.buf += self.scr.take_output()
        if len(self.buf.bytes()) > 0:
            self.w_out += self.buf
            self.buf = String()
        var pos = self.scr.position()
        self._reset()
        self.scr.set_position(pos[0], pos[1])

    def reset(mut self):
        """reset (renderer interface): back to inline/relative defaults."""
        self._reset()

    # --- frame input -----------------------------------------------------------

    def render(mut self, var v: View):
        """render (RT-118): only store the view; output happens at the
        next flush. Clears the resize staleness flag."""
        self.view = v^
        self.view_stale = False

    def repaint(mut self):
        """Force a full redraw on the next flush (upstream's pendingErase
        through Erase)."""
        self.scr.erase()
        self.pending_erase = True

    def resize(mut self, width: Int, height: Int):
        """resize (RT-122): latch a full redraw; the stale flag blocks
        flushes of the old view at the new size until render() supplies
        the new one (the resize race window, RT-118)."""
        self.scr.erase()
        self.width = width
        self.height = height
        self.scr.resize(width, height)
        self.pending_erase = True
        self.view_stale = True

    def clear_screen(mut self) raises:
        """clearScreen: move to the frame origin and force a full redraw."""
        self.scr.move_to(0, 0)
        self.scr.erase()
        self.pending_erase = True

    def clear_view(mut self):
        """clearView: blank the pending view's content and cursor while
        keeping the terminal mode flags, so the next flush writes no view
        output (used before handing the terminal to a subprocess)."""
        self.view.content = ""
        self.view.cursor = Optional[Cursor](None)

    def write_string(mut self, str: String):
        """writeString: queue raw bytes for the next flush (Raw())."""
        self.scr.write_string(str)

    # --- flush -------------------------------------------------------------------

    def mouse_handler(self) -> String:
        """onMouse (RT-102): the handler tag of the last *flushed* view,
        never the pending one that render() stored but flush() has not
        drawn yet. Empty when nothing was flushed or no handler is set."""
        if self.last_view == None:
            return String()
        return self.last_view.value().on_mouse.copy()

    def flush(mut self, closing: Bool) raises -> Bool:
        """flush (RT-118..RT-140): compute the frame area, skip unchanged
        frames (RT-119), reconcile every View-driven terminal mode, diff
        the cell buffer through the uv renderer, and wrap the output in
        synchronized updates or hide/show cursor as configured (RT-136).
        Returns whether anything was drawn (the ticker's idle signal)."""
        if not closing and self.view_stale:
            return False

        var view = self.view.copy()
        var frame_area = rect(0, 0, self.width, self.height)
        if len(view.content.bytes()) == 0:
            # No content: the frame is zero rows tall (RT-120).
            frame_area = rect(0, 0, self.width, 0)

        var content = StyledString(view.content)
        if not view.alt_screen:
            # Inline frames are as tall as their content (RT-120); the
            # alt screen always uses the full terminal height.
            var frame_height = content.height()
            if frame_height != frame_area.dy():
                frame_area = rect(0, 0, self.width, frame_height)

        # Restore tab stops when starting after a stop with hard tabs.
        if self.starting and self.hard_tabs:
            self.scr.write_string(SET_TAB_EVERY_8_COLUMNS)

        if (
            not self.starting
            and not closing
            and not self.pending_erase
            and self.last_view != None
            and view_equals(self.last_view.value(), view)
            and rect_equals(frame_area, self.cellbuf.bounds())
        ):
            # Nothing changed (RT-119).
            return False

        self.starting = False
        self.pending_erase = False

        if not rect_equals(frame_area, self.cellbuf.bounds()):
            # Frame size change: force a full erase/redraw (RT-122).
            self.scr.erase()
            self.cellbuf.render.clear_touched()
            self.cellbuf.resize(frame_area.dx(), frame_area.dy())

        # Clear the cell buffer and draw the new frame over it.
        self.cellbuf.render.buffer.clear()
        content.draw(self.cellbuf, self.cellbuf.bounds())

        # Inline content taller than the terminal: keep only the bottom
        # `height` lines (RT-121).
        var frame_h = frame_area.dy()
        if frame_h > self.height:
            var drop = frame_h - self.height
            var lines = self.cellbuf.render.buffer.lines.copy()
            var kept = List[List[Cell]](capacity=self.height)
            var i = drop
            while i < len(lines):
                kept.append(lines[i].copy())
                i += 1
            self.cellbuf.render.buffer.lines = kept^

        # Alt screen transitions (RT-123): flip the uv renderer model;
        # the ?1049 bytes are written with the final output below.
        var should_update_alt = False
        if self.last_view == None and view.alt_screen:
            should_update_alt = True
        elif (
            self.last_view != None
            and self.last_view.value().alt_screen != view.alt_screen
        ):
            should_update_alt = True
        if should_update_alt:
            if view.alt_screen:
                self._enter_alt_screen(False)
            else:
                self._exit_alt_screen(False)

        # Bracketed paste (RT-125).
        if (
            self.last_view == None
            or view.disable_bracketed_paste
            != self.last_view.value().disable_bracketed_paste
        ):
            if not view.disable_bracketed_paste:
                self.scr.write_string(SET_MODE_BRACKETED_PASTE)
            elif self.last_view != None:
                self.scr.write_string(RESET_MODE_BRACKETED_PASTE)

        # Focus reporting (RT-126).
        if (
            self.last_view == None
            or self.last_view.value().report_focus != view.report_focus
        ):
            if view.report_focus:
                self.scr.write_string(SET_MODE_FOCUS_EVENT)
            elif self.last_view != None:
                self.scr.write_string(RESET_MODE_FOCUS_EVENT)

        # Mouse modes (RT-127).
        if (
            self.last_view == None
            or self.last_view.value().mouse_mode != view.mouse_mode
        ):
            var last_mode = TEA_MOUSE_MODE_NONE
            if self.last_view != None:
                last_mode = self.last_view.value().mouse_mode
            if view.mouse_mode == TEA_MOUSE_MODE_NONE:
                if last_mode != TEA_MOUSE_MODE_NONE:
                    self.scr.write_string(RESET_MODE_MOUSE_BUTTON_EVENT)
                    self.scr.write_string(RESET_MODE_MOUSE_ANY_EVENT)
                    self.scr.write_string(RESET_MODE_MOUSE_EXT_SGR)
            elif view.mouse_mode == TEA_MOUSE_MODE_CELL_MOTION:
                if last_mode == TEA_MOUSE_MODE_ALL_MOTION:
                    self.scr.write_string(RESET_MODE_MOUSE_ANY_EVENT)
                self.scr.write_string(SET_MODE_MOUSE_BUTTON_EVENT)
                self.scr.write_string(SET_MODE_MOUSE_EXT_SGR)
            else:
                if last_mode == TEA_MOUSE_MODE_CELL_MOTION:
                    self.scr.write_string(RESET_MODE_MOUSE_BUTTON_EVENT)
                self.scr.write_string(SET_MODE_MOUSE_ANY_EVENT)
                self.scr.write_string(SET_MODE_MOUSE_EXT_SGR)

        # Window title (RT-128): an empty title only clears a previously
        # set one.
        if (
            self.last_view == None
            or view.window_title != self.last_view.value().window_title
        ):
            if self.last_view != None or len(view.window_title.bytes()) > 0:
                self.scr.write_string(encode_window_title(view.window_title))

        # Kitty keyboard protocol (RT-129/RT-130): skipped entirely
        # without input. First render or a screen switch pushes a fresh
        # stack entry (the old screen's entry is popped in the final
        # output below); a flags-only change updates in place.
        if not self.no_input and (
            self.last_view == None
            or view.keyboard_enhancements.flags()
            != self.last_view.value().keyboard_enhancements.flags()
            or view.alt_screen != self.last_view.value().alt_screen
        ):
            self.scr.write_string(SET_MODIFY_OTHER_KEYS_2)
            var kitty_flags = view.keyboard_enhancements.flags()
            var alt_changed = False
            if (
                self.last_view == None
                or view.alt_screen != self.last_view.value().alt_screen
            ):
                alt_changed = True
            if alt_changed:
                self.scr.write_string(push_kitty_keyboard(kitty_flags))
            else:
                self.scr.write_string(_kitty_keyboard(kitty_flags, 1))
            if not closing:
                self.scr.write_string(REQUEST_KITTY_KEYBOARD)

        # Terminal colours (RT-131): set on change, reset on none.
        var cc = Optional[Color](None)
        var lcc = Optional[Color](None)
        var lfg = Optional[Color](None)
        var lbg = Optional[Color](None)
        if view.cursor != None:
            cc = view.cursor.value().color.copy()
        if self.last_view != None:
            if self.last_view.value().cursor != None:
                lcc = self.last_view.value().cursor.value().color.copy()
            lfg = self.last_view.value().foreground_color.copy()
            lbg = self.last_view.value().background_color.copy()
        if not _color_opt_equal(cc, lcc):
            if cc == None:
                self.scr.write_string(RESET_CURSOR_COLOR)
            else:
                self.scr.write_string(encode_cursor_color(cc.value()))
        if not _color_opt_equal(view.foreground_color, lfg):
            if view.foreground_color == None:
                self.scr.write_string(RESET_FOREGROUND_COLOR)
            else:
                self.scr.write_string(
                    encode_foreground_color(view.foreground_color.value())
                )
        if not _color_opt_equal(view.background_color, lbg):
            if view.background_color == None:
                self.scr.write_string(RESET_BACKGROUND_COLOR)
            else:
                self.scr.write_string(
                    encode_background_color(view.background_color.value())
                )

        # Cursor shape/blink (RT-132): emit only on change.
        var cc_style = 0
        var lc_style = 0
        if view.cursor != None:
            cc_style = view.cursor.value().shape.encode(view.cursor.value().blink)
        if self.last_view != None and self.last_view.value().cursor != None:
            var lc = self.last_view.value().cursor.value().copy()
            lc_style = lc.shape.encode(lc.blink)
        if cc_style != lc_style:
            self.scr.write_string(set_cursor_style_num(cc_style))

        # Progress bar (RT-137): only on add/remove/change.
        var last_pb = Optional[ProgressBar](None)
        if self.last_view != None:
            last_pb = self.last_view.value().progress_bar.copy()
        var pb_changed = False
        if self.last_view == None and view.progress_bar != None:
            if Int(view.progress_bar.value().state.value) != PROGRESS_NONE:
                pb_changed = True
        elif self.last_view != None:
            if (last_pb == None) != (view.progress_bar == None):
                pb_changed = True
            elif last_pb != None and view.progress_bar != None:
                if not _progress_opt_equal(last_pb, view.progress_bar):
                    pb_changed = True
        if pb_changed:
            self._write_progress_bar(view.progress_bar)

        # Program status (RT-139).
        var last_ps = Optional[ProgramStatus](None)
        if self.last_view != None:
            last_ps = self.last_view.value().program_status.copy()
        if not _program_status_opt_equal(last_ps, view.program_status):
            self._set_program_status(last_ps, view.program_status)

        # Diff the frame through the uv renderer.
        self.cellbuf.render = self.scr.render(self.cellbuf.render.copy())

        if view.cursor != None:
            # After Render: the cursor position may have moved.
            self.scr.move_to(view.cursor.value().x, view.cursor.value().y)
        elif not view.alt_screen:
            # Inline, no cursor: park a cursor dangling at the last
            # column on column 0 of the same row (RT-135).
            var pos = self.scr.position()
            if pos[0] >= self.width - 1:
                self.scr.move_to(0, pos[1])

        self.scr.flush()
        self.buf += self.scr.take_output()

        var has_updates = len(self.buf.bytes()) > 0

        # Cursor visibility.
        var did_show_cursor = False
        if self.last_view != None and self.last_view.value().cursor != None:
            did_show_cursor = True
        var show_cursor = view.cursor != None
        var hide_cursor = not show_cursor
        var should_update_cursor_vis = should_update_alt
        if self.last_view == None or did_show_cursor != show_cursor:
            should_update_cursor_vis = True

        # Final output: alt screen bytes first (with the kitty stack
        # reset for the screen being left, RT-130), then the synchronized
        # output wrap or the hide/show cursor wrap (RT-136).
        var out = String()
        if should_update_alt:
            out += self._reset_keyboard_enhancements()
            if view.alt_screen:
                out += SET_MODE_ALT_SCREEN
            else:
                out += RESET_MODE_ALT_SCREEN
        if self.syncd_updates:
            if has_updates:
                out += SET_MODE_SYNCHRONIZED_OUTPUT
            if should_update_cursor_vis and hide_cursor:
                out += HIDE_CURSOR
        elif (should_update_cursor_vis and hide_cursor) or (
            has_updates and show_cursor and did_show_cursor
        ):
            out += HIDE_CURSOR
        if has_updates:
            out += self.buf
        if self.syncd_updates:
            if should_update_cursor_vis and show_cursor:
                out += SHOW_CURSOR
            if has_updates:
                out += RESET_MODE_SYNCHRONIZED_OUTPUT
        elif (should_update_cursor_vis and show_cursor) or (
            has_updates and show_cursor and did_show_cursor
        ):
            out += SHOW_CURSOR

        self.buf = String()
        if len(out.bytes()) > 0:
            self.w_out += out

        self.last_view = Optional[View](view^)
        return True

    # --- insert above (Println, RT-145..RT-149) ---------------------------------

    def insert_above(mut self, content: String) raises:
        """insertAbove (cursed_renderer.go): insert unmanaged lines above
        the frame, pushing the content down. CR, CUD to the frame's last
        row, `offset` newlines to scroll (offset = line count plus the
        extra rows a line wider than the terminal wraps onto, measured
        with the active width method), CUU back to the top, IL(offset),
        then each line as EL0 + line + CR LF. Writes directly to the
        writer; the model cursor moves to (0, 0).

        D6 deviation (RT-049): while the alt screen is active this is a
        no-op — upstream still emits the sequence, spec says no-op; the
        port follows the spec (docs/spec-corrections.md)."""
        if len(content.bytes()) == 0:
            # RT-145: an empty insert is a no-op.
            return
        if self.view.alt_screen:
            return
        if self.last_view != None and self.last_view.value().alt_screen:
            return

        var sb = String()
        var w = self.cellbuf.width()
        var h = self.cellbuf.height()
        var y = self.scr.position()[1]
        if self.last_view == None and not self.view.alt_screen:
            # RT-147: before the first flush the cell buffer still has
            # the terminal height; use the pending view's height.
            h = StyledString(self.view.content).height()
            if y < 0:
                y = 0

        # Scroll the screen up by the number of lines to insert.
        sb += "\r"
        var down = h - y - 1
        if down > 0:
            sb += cursor_down(down)

        var lines = content.split("\n")
        var offset = len(lines)
        for line in lines:
            # RT-148: measure with the active width method.
            var line_width = self.cellbuf.width_method().string_width(String(line))
            if w > 0 and line_width > w:
                # RT-149: a line exactly at the width does not wrap.
                offset += (line_width - 1) // w

        sb += _repeat("\n", offset)

        # Go to the top, insert blank lines, write the queued strings.
        var up = offset + h - 1
        sb += cursor_up(up)
        sb += insert_line(offset)
        for line in lines:
            sb += ERASE_LINE_RIGHT
            sb += String(line)
            sb += "\r\n"

        self.scr.set_position(0, 0)
        # Direct write: bypasses the renderer's buffer and `buf`.
        self.w_out += sb

    # --- helpers -----------------------------------------------------------------

    def _enter_alt_screen(mut self, write: Bool):
        """enterAltScreen (RT-123): save the cursor, fullscreen + absolute
        cursor, erase; the ?1049h bytes go to `buf` when write."""
        self.scr.save_cursor()
        if write:
            self.buf += SET_MODE_ALT_SCREEN
        self.scr.set_fullscreen(True)
        self.scr.set_relative_cursor(False)
        self.scr.erase()

    def _exit_alt_screen(mut self, write: Bool):
        """exitAltScreen (RT-123): erase, inline + relative cursor,
        restore the saved cursor; ?1049l to `buf` when write."""
        self.scr.erase()
        self.scr.set_relative_cursor(True)
        self.scr.set_fullscreen(False)
        if write:
            self.buf += RESET_MODE_ALT_SCREEN
        self.scr.restore_cursor()

    def _enable_text_cursor(mut self, enable: Bool):
        if enable:
            self.scr.write_string(SHOW_CURSOR)
        else:
            self.scr.write_string(HIDE_CURSOR)

    def _reset_keyboard_enhancements(mut self) -> String:
        """resetKeyboardEnhancements (RT-130): modifyOtherKeys has no
        stack (reset in place); pop one kitty level only if an entry was
        pushed (not the first render). Nothing without input."""
        if self.no_input:
            return ""
        var out = RESET_MODIFY_OTHER_KEYS
        if self.last_view != None:
            out += POP_KITTY_KEYBOARD
        return out

    def _write_progress_bar(mut self, pb: Optional[ProgressBar]) raises:
        """setProgressBar (RT-137): the OSC 9;4 sequence per state (the
        encoder omits the value for none/indeterminate); a nil bar
        resets."""
        if pb == None:
            self.scr.write_string(encode_progress_bar())
            return
        self.scr.write_string(encode_progress_bar(pb.value()))

    def _set_program_status(
        mut self, prev: Optional[ProgramStatus], cur: Optional[ProgramStatus]
    ) raises:
        """setProgramStatus (RT-139): changing record (or clearing) first
        clears the previous record; the status is never cleared on
        exit."""
        if prev != None and (cur == None or cur.value().id != prev.value().id):
            self.scr.write_string(
                encode_program_status(
                    ProgramStatus(state=STATE_CLEAR, id=prev.value().id)
                )
            )
        if cur != None:
            self.scr.write_string(encode_program_status(cur.value()))

    # --- test access ----------------------------------------------------------

    def take_output(mut self) -> String:
        """Test helper: everything committed to the writer so far."""
        var o = self.w_out
        self.w_out = String()
        return o


def new_cursed_renderer(
    env: Environ = Environ(), width: Int = 0, height: Int = 0
) -> CursedRenderer:
    """newCursedRenderer."""
    return CursedRenderer(env, width, height)
