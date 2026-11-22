"""tui.term.renderer: core diff renderer and cursor movement (task W1.9).

Port of charmbracelet/ultraviolet `terminal_renderer.go` (and the renderer's
slice of `tabstop.go`) at the pinned commit
a45b7c86333f9dfedb95f81064e80259b02937f0, covering spec 00 §4.14 (core diff,
TERM-132..TERM-148) and §4.15 (cursor movement, TERM-149..TERM-156).
Upstream is read for behaviour only.

The renderer keeps a model of what is on screen (`curbuf`) and, given a new
frame (`RenderBuffer` with per-line touch records), writes the minimal escape
sequences that move the terminal to the new state: EL/ED/ECH/DCH/ICH/REP
optimizations, pen (SGR/OSC 8) management, phantom-cell (pending wrap)
tracking, and shortest-sequence cursor movement (CUP vs relative, tabs,
backspace, overwrite).

Task W1.10 (00 §4.16-§4.17) adds, on top of the W1.9 core: scroll
optimization (line hashing, Heckel-style matching, hunk growing, hard
scrolling via DECSTBM + SU/SD/DL/IL, TERM-157..TERM-162), resize latching
and frame-shape reconciliation (TERM-163..TERM-166), the inline partial
clear and last-row move (TERM-167..TERM-169), drift-row painting with the
autowrap-off negotiation and re-anchor (TERM-170..TERM-173), the
allocation-reuse guard (TERM-174), Erase/Redraw (TERM-175) and
PrependString (TERM-176). TERM-177 (TerminalScreen.InsertAbove) lives in
tui.term.screen.

Mojo notes: Go's `nil` *RenderBuffer is a `has_newbuf` flag (the frame is
copied in for the duration of one render and copied back out); Go's io.Writer
is the `out` accumulator that `flush` moves `buf` into.
"""

from std.collections import List

from tui.term.buffer import (
    LineData,
    RenderBuffer,
    cell_equal,
    line_at,
    new_render_buffer,
    rect,
    set_hyperlink,
)
from tui.term.cell import (
    ATTR_BLINK,
    ATTR_BOLD,
    ATTR_FAINT,
    ATTR_ITALIC,
    ATTR_RAPID_BLINK,
    Cell,
    RESET_STYLE,
    Style,
    UNDERLINE_NONE,
    convert_link,
    convert_style,
    empty_cell,
    style_diff,
)
from tui.term.cellcolor import PROFILE_TRUE_COLOR
from tui.term.width import (
    GRAPHEME_WIDTH,
    WC_WIDTH,
    WidthMethod,
    string_width,
)


# --- capabilities (terminal_renderer.go) -------------------------------------


comptime CAP_VPA = 1 << 0
comptime CAP_HPA = 1 << 1
comptime CAP_CHA = 1 << 2
comptime CAP_CHT = 1 << 3
comptime CAP_CBT = 1 << 4
comptime CAP_REP = 1 << 5
comptime CAP_ECH = 1 << 6
comptime CAP_ICH = 1 << 7
comptime CAP_SD = 1 << 8
comptime CAP_SU = 1 << 9
comptime CAP_HT = 1 << 10
comptime CAP_BS = 1 << 11

comptime NO_CAPS = 0
comptime ALL_CAPS = (
    CAP_VPA
    | CAP_HPA
    | CAP_CHA
    | CAP_CHT
    | CAP_CBT
    | CAP_REP
    | CAP_ECH
    | CAP_ICH
    | CAP_SD
    | CAP_SU
)

# notLocal's CUP-length threshold.
comptime LONG_DIST = 8 - 1

# Fixed sequence byte lengths (StringLiteral has no .bytes()).
comptime EL0_LEN = 3  # CSI K
comptime EL1_LEN = 4  # CSI 1 K


def xterm_caps(term: String) -> Int:
    """xtermCaps: the capability mask chosen from the TERM value
    (TERM-154). HT and BS are never set here; they come from termios
    (SetTabStops/SetBackspace)."""
    var parts = term.split("-")
    if len(parts) == 0:
        return 0
    var head = String(parts[0])
    if (
        head == "contour"
        or head == "foot"
        or head == "ghostty"
        or head == "kitty"
        or head == "rio"
        or head == "st"
        or head == "tmux"
        or head == "wezterm"
    ):
        return ALL_CAPS
    if head == "xterm":
        # xterm-ghostty / xterm-kitty / xterm-rio claim full caps.
        if len(parts) > 1:
            var second = String(parts[1])
            if second == "ghostty" or second == "kitty" or second == "rio":
                return ALL_CAPS
        # Konsole and friends don't support HPA; xterm terminfo maps HPA to
        # CHA, so CHA is used instead. CHT and REP are excluded too.
        return ALL_CAPS & ~CAP_HPA & ~CAP_CHT & ~CAP_REP
    if head == "alacritty":
        # CHT arrived only at the end of 2024.
        return ALL_CAPS & ~CAP_CHT
    if head == "screen":
        return ALL_CAPS & ~CAP_REP
    if head == "linux":
        return CAP_VPA | CAP_CHA | CAP_HPA | CAP_ECH | CAP_ICH
    return NO_CAPS


# --- terminal writer flags ----------------------------------------------------


comptime T_RELATIVE_CURSOR = 1 << 0
comptime T_FULLSCREEN = 1 << 1
comptime T_MAP_NEWLINE = 1 << 2
comptime T_SCROLL_OPTIM = 1 << 3
comptime T_GRAPHEME_WIDTH = 1 << 4


# --- ANSI sequence builders (x/ansi v0.11.9 byte formats) ---------------------


def _num(n: Int) -> String:
    """The parameter text for a CSI sequence: omitted when n <= 1."""
    if n > 1:
        return String(n)
    return ""


def cursor_position(col: Int, row: Int) -> String:
    """CUP: home when both are <= 1, else `CSI row ; col H` with empty
    components for non-positive values (x/ansi CursorPosition)."""
    if row <= 1 and col <= 1:
        return "\x1b[H"
    var r = ""
    var c = ""
    if row > 0:
        r = String(row)
    if col > 0:
        c = String(col)
    return "\x1b[" + r + ";" + c + "H"


def cursor_down(n: Int) -> String:
    return "\x1b[" + _num(n) + "B"


def cursor_up(n: Int) -> String:
    return "\x1b[" + _num(n) + "A"


def cursor_forward(n: Int) -> String:
    return "\x1b[" + _num(n) + "C"


def cursor_backward(n: Int) -> String:
    return "\x1b[" + _num(n) + "D"


def vertical_position_absolute(row: Int) -> String:
    var s = ""
    if row > 0:
        s = String(row)
    return "\x1b[" + s + "d"


def horizontal_position_absolute(col: Int) -> String:
    var s = ""
    if col > 0:
        s = String(col)
    return "\x1b[" + s + "`"


def cursor_horizontal_absolute(col: Int) -> String:
    var s = ""
    if col > 0:
        s = String(col)
    return "\x1b[" + s + "G"


def cursor_backward_tab(n: Int) -> String:
    return "\x1b[" + _num(n) + "Z"


def repeat_previous_character(n: Int) -> String:
    return "\x1b[" + _num(n) + "b"


def erase_character(n: Int) -> String:
    return "\x1b[" + _num(n) + "X"


def insert_character(n: Int) -> String:
    return "\x1b[" + _num(n) + "@"


def delete_character(n: Int) -> String:
    return "\x1b[" + _num(n) + "P"


comptime CURSOR_HOME_POSITION = "\x1b[H"
comptime REVERSE_INDEX = "\x1bM"
comptime ERASE_LINE_RIGHT = "\x1b[K"
comptime ERASE_LINE_LEFT = "\x1b[1K"
comptime ERASE_SCREEN_BELOW = "\x1b[J"
comptime ERASE_ENTIRE_SCREEN = "\x1b[2J"
comptime SET_MODE_INSERT_REPLACE = "\x1b[4h"
comptime RESET_MODE_INSERT_REPLACE = "\x1b[4l"
comptime SET_MODE_AUTO_WRAP = "\x1b[?7h"
comptime RESET_MODE_AUTO_WRAP = "\x1b[?7l"


def scroll_up(n: Int) -> String:
    """SU: `CSI Pn S`, the parameter omitted when n <= 1 (x/ansi
    ScrollUp)."""
    return "\x1b[" + _num(n) + "S"


def scroll_down(n: Int) -> String:
    """SD: `CSI Pn T`, the parameter omitted when n <= 1 (x/ansi
    ScrollDown)."""
    return "\x1b[" + _num(n) + "T"


def insert_line(n: Int) -> String:
    """IL: `CSI Pn L`, the parameter omitted when n <= 1 (x/ansi
    InsertLine)."""
    return "\x1b[" + _num(n) + "L"


def delete_line(n: Int) -> String:
    """DL: `CSI Pn M`, the parameter omitted when n <= 1 (x/ansi
    DeleteLine). Note `\x1b[M` (DL 1) is three bytes where RI is
    `\x1bM`."""
    return "\x1b[" + _num(n) + "M"


def set_top_bottom_margins(top: Int, bot: Int) -> String:
    """DECSTBM: `CSI Pt ; Pb r`, each parameter omitted when <= 0
    (x/ansi SetTopBottomMargins)."""
    var t = ""
    var b = ""
    if top > 0:
        t = String(top)
    if bot > 0:
        b = String(bot)
    return "\x1b[" + t + ";" + b + "r"


def _repeat(s: String, n: Int) -> String:
    var out = String()
    var i = 0
    while i < n:
        out += s
        i += 1
    return out


def _first_byte(s: String) -> Int:
    """The first byte of `s`, or -1 when empty."""
    for b in s.bytes():
        return Int(b)
    return -1


def _rune_count(s: String) -> Int:
    """utf8.RuneCountInString: count non-continuation bytes."""
    var n = 0
    for b in s.bytes():
        if (Int(b) & 0xC0) != 0x80:
            n += 1
    return n


def _is_wide_ph(c: Optional[Cell]) -> Bool:
    """Cell.isWidePlaceholder: nil is never a placeholder."""
    return c != None and c.value().width == 0


def _is_single_printable_ascii(content: String) -> Bool:
    """One printable ASCII byte (0x1F < b < 0x7F): REP-safe and
    drift-impossible."""
    var b = content.bytes()
    if len(b) != 1:
        return False
    var b0 = _first_byte(content)
    return b0 >= 0x1F and b0 < 0x7F


def can_clear_with(c: Optional[Cell]) -> Bool:
    """canClearWith: cells EL/ED/ECH may erase (blank, BCE assumed).

    A single space of width 1 with no underline, no reverse/conceal/strike
    (bold/faint/italic/blink survive a clear), and no link (TERM-136)."""
    if c == None:
        return True
    var cell = c.value()
    if cell.width != 1:
        return False
    var b = cell.content.bytes()
    if len(b) != 1 or _first_byte(cell.content) != 0x20:
        return False
    return (
        cell.style.underline == UNDERLINE_NONE
        and (
            cell.style.attrs
            & ~(ATTR_BOLD | ATTR_FAINT | ATTR_ITALIC | ATTR_BLINK | ATTR_RAPID_BLINK)
        )
        == 0
        and cell.link.is_zero()
    )


# --- tab stops (the renderer's slice of tabstop.go; TERM-190 is W1.11) --------


comptime DEFAULT_TAB_INTERVAL = 8


struct TabStops(Copyable, Movable):
    """Horizontal tab stops (TERM-190): default stops every `interval`
    columns, IsStop/Next/Prev/Find over [0, width-1], Set/Reset/Clear,
    and Resize extending with default stops."""

    var stops: List[Int]
    var interval: Int
    var width_: Int

    def __init__(out self, width: Int, interval: Int = DEFAULT_TAB_INTERVAL):
        self.interval = interval
        self.width_ = width
        self.stops = List[Int]()
        var count = (width + (interval - 1)) // interval
        var i = 0
        while i < count:
            self.stops.append(0)
            i += 1
        self._init_stops(0, width)

    def width(self) -> Int:
        return self.width_

    def resize(mut self, width: Int):
        if width == self.width_:
            return
        if width < self.width_:
            var size = (width + (self.interval - 1)) // self.interval
            while len(self.stops) > size:
                _ = self.stops.pop()
        else:
            var size = (width - self.width_ + (self.interval - 1)) // self.interval
            var i = 0
            while i < size:
                self.stops.append(0)
                i += 1
        self._init_stops(self.width_, width)
        self.width_ = width

    def is_stop(self, col: Int) -> Bool:
        var i = col >> 3
        if i < 0 or i >= len(self.stops):
            return False
        return (self.stops[i] & self._mask(col)) != 0

    def next(self, col: Int) -> Int:
        return self.find(col, 1)

    def prev(self, col: Int) -> Int:
        return self.find(col, -1)

    def find(self, var col: Int, var delta: Int) -> Int:
        """Find: step `|delta|` stops forward (or backward); clamps to
        [0, width-1]."""
        if delta == 0:
            return col
        var backwards = False
        var count = delta
        if count < 0:
            count = -count
            backwards = True
        while count > 0:
            if not backwards:
                if col >= self.width_ - 1:
                    return col
                col += 1
            else:
                if col < 1:
                    return col
                col -= 1
            if self.is_stop(col):
                count -= 1
        return col

    def set(mut self, col: Int):
        """Set: add a tab stop at the given column (TERM-190). Like
        upstream, an out-of-range column is the caller's error."""
        self.stops[col >> 3] |= self._mask(col)

    def reset(mut self, col: Int):
        """Reset: remove the tab stop at the given column (TERM-190)."""
        self.stops[col >> 3] &= ~self._mask(col)

    def clear(mut self):
        """Clear: remove every tab stop (TERM-190); Resize afterwards
        re-adds only default stops beyond the old width."""
        var n = len(self.stops)
        self.stops = List[Int]()
        var i = 0
        while i < n:
            self.stops.append(0)
            i += 1

    def _mask(self, col: Int) -> Int:
        return 1 << (col & (self.interval - 1))

    def _init_stops(mut self, col: Int, width: Int):
        var x = col
        while x < width:
            var i = x >> 3
            if i >= 0 and i < len(self.stops):
                if x % self.interval == 0:
                    self.stops[i] |= self._mask(x)
                else:
                    self.stops[i] &= ~self._mask(x)
            x += 1


def default_tab_stops(cols: Int) -> TabStops:
    return TabStops(cols)


# --- line hashing (terminal_renderer_hashmap.go) ------------------------------


comptime NEW_INDEX = -1
"""oldnum sentinel: rows created by insertions and scrolls (upstream
`newIndex`)."""


@fieldwise_init
struct HashEntry(Copyable, ImplicitlyCopyable, Movable):
    """One hashmap slot: a line hash with its old/new counts and latest
    indices (upstream `hashmap`)."""

    var value: UInt64
    var oldcount: Int
    var newcount: Int
    var oldindex: Int
    var newindex: Int


def line_hash(line: List[Cell]) -> UInt64:
    """hash: the hash of a line, over the concatenated cell contents only
    (no widths, no styles), exactly like upstream. Upstream seeds maphash
    randomly, but only hash equality ever matters; FNV-1a 64 is
    deterministic and stands in. 0 is the hashtab empty-slot sentinel, so a
    0 digest maps to 1."""
    var h = (UInt64(0xCBF29CE4) << 32) | UInt64(0x84222325)
    for c in line:
        for b in c.content.bytes():
            h = (h ^ UInt64(b)) * UInt64(0x100000001B3)
    if h == 0:
        return 1
    return h


# --- size change accounting (Render's reconcileSize) ---------------------------


@fieldwise_init
struct SizeChange(Copyable, ImplicitlyCopyable, Movable):
    """What a render owes to the screen or frame having changed shape."""

    var frame_resized: Bool
    var repaint_all: Bool


# --- the renderer ---------------------------------------------------------------


struct TerminalRenderer(Movable):
    """A terminal screen render and lazy writer (ultraviolet
    TerminalRenderer), 00 §4.14-§4.15.

    Output is queued in `buf` and moved to `out` by `flush` (upstream: an
    io.Writer). Tests read and clear `out` with `take_output`.
    """

    var buf: String
    var out: String

    var curbuf: RenderBuffer
    var has_curbuf: Bool

    # The frame being rendered; Go passes a *RenderBuffer (or nil) through
    # every helper. Copied in for one render, copied back out at the end.
    var newbuf: RenderBuffer
    var has_newbuf: Bool

    var tabs: TabStops
    var has_tabs: Bool

    var cur_x: Int
    var cur_y: Int
    var cur_cell: Cell  # the pen: style/link of the last written cell
    var saved_x: Int
    var saved_y: Int
    var saved_cell: Cell

    var flags: Int
    var method: WidthMethod
    var term: String
    var clear_: Bool
    var caps: Int
    var at_phantom: Bool
    var no_wrap_line: Bool
    var drift_rows: List[Bool]
    var term_w: Int
    var term_h: Int
    var term_resized: Bool
    var damaged: List[Bool]
    var profile: Int

    # Scroll optimization state (terminal_renderer_hashmap.go).
    var oldhash: List[UInt64]
    var newhash: List[UInt64]
    var hashtab: List[HashEntry]
    var oldnum: List[Int]

    # Test-only guard for TERM-174: how many times the per-render containers
    # (damage slice, hash slices, hashtab, oldnum) were reallocated. Steady
    # frames must keep this flat as the screen grows tall.
    var container_allocs: Int

    def __init__(out self, term: String = "", profile: Int = PROFILE_TRUE_COLOR):
        """NewTerminalRenderer: caps from TERM, cursor at (-1, -1) to force
        an absolute first move (TERM-133)."""
        self.buf = String()
        self.out = String()
        self.curbuf = RenderBuffer()
        self.has_curbuf = False
        self.newbuf = RenderBuffer()
        self.has_newbuf = False
        self.tabs = TabStops(0)
        self.has_tabs = False
        self.cur_x = -1
        self.cur_y = -1
        self.cur_cell = empty_cell()
        self.saved_x = -1
        self.saved_y = -1
        self.saved_cell = empty_cell()
        self.flags = 0
        self.method = WidthMethod(WC_WIDTH)
        self.term = term
        self.clear_ = False
        self.caps = xterm_caps(term)
        self.at_phantom = False
        self.no_wrap_line = False
        self.drift_rows = List[Bool]()
        self.term_w = 0
        self.term_h = 0
        self.term_resized = False
        self.damaged = List[Bool]()
        self.profile = profile
        self.oldhash = List[UInt64]()
        self.newhash = List[UInt64]()
        self.hashtab = List[HashEntry]()
        self.oldnum = List[Int]()
        self.container_allocs = 0

    # --- setters ------------------------------------------------------------

    def set_color_profile(mut self, profile: Int):
        self.profile = profile

    def set_scroll_optim(mut self, v: Bool):
        if v:
            self.flags |= T_SCROLL_OPTIM
        else:
            self.flags &= ~T_SCROLL_OPTIM

    def set_map_newline(mut self, v: Bool):
        """SetMapNewline: LF implies column 0 in the model (ONLCR,
        TERM-156)."""
        if v:
            self.flags |= T_MAP_NEWLINE
        else:
            self.flags &= ~T_MAP_NEWLINE

    def set_width_method(mut self, method: WidthMethod):
        self.method = method

    def set_grapheme_width(mut self, v: Bool):
        if v:
            self.flags |= T_GRAPHEME_WIDTH
            self.method = WidthMethod(GRAPHEME_WIDTH)
        else:
            self.flags &= ~T_GRAPHEME_WIDTH
            self.method = WidthMethod(WC_WIDTH)

    def set_backspace(mut self, v: Bool):
        if v:
            self.caps |= CAP_BS
        else:
            self.caps &= ~CAP_BS

    def set_tab_stops(mut self, width: Int):
        """SetTabStops: default stops and the HT movement cap; -1 disables.
        "linux" never gets hard tabs."""
        if width < 0 or self.term.startswith("linux"):
            self.caps &= ~CAP_HT
        else:
            self.caps |= CAP_HT
            self.tabs = default_tab_stops(width)
            self.has_tabs = True

    def set_fullscreen(mut self, v: Bool):
        if v:
            self.flags |= T_FULLSCREEN
        else:
            self.flags &= ~T_FULLSCREEN

    def fullscreen(self) -> Bool:
        return (self.flags & T_FULLSCREEN) != 0

    def set_relative_cursor(mut self, v: Bool):
        if v:
            self.flags |= T_RELATIVE_CURSOR
        else:
            self.flags &= ~T_RELATIVE_CURSOR

    def save_cursor(mut self):
        self.saved_x = self.cur_x
        self.saved_y = self.cur_y
        self.saved_cell = self.cur_cell.copy()

    def restore_cursor(mut self):
        self.cur_x = self.saved_x
        self.cur_y = self.saved_y
        self.cur_cell = self.saved_cell.copy()

    # --- output -----------------------------------------------------------

    def buffered(self) -> Int:
        return len(self.buf.bytes())

    def write_string(mut self, str: String):
        """WriteString (uv terminal_renderer.go): queue raw bytes for the
        next flush. A passthrough for escape sequences the caller manages
        itself (mode sets, OSC reports); the renderer neither interprets
        nor reorders them relative to its own output."""
        self.buf += str

    def scroll_optim(self) -> Bool:
        """Whether scroll optimization is enabled (RT-143: on except
        Windows; this port only targets non-Windows termios)."""
        return (self.flags & T_SCROLL_OPTIM) != 0

    def flush(mut self):
        """Flush: move the queued output to the writer side."""
        if len(self.buf.bytes()) > 0:
            self.out += self.buf
            self.buf = String()

    def take_output(mut self) -> String:
        """Test/inspection helper: everything flushed so far, then cleared."""
        var o = self.out
        self.out = String()
        return o

    # --- cursor model -------------------------------------------------------

    def position(self) -> Tuple[Int, Int]:
        return (self.cur_x, self.cur_y)

    def set_position(mut self, x: Int, y: Int):
        self.cur_x = x
        self.cur_y = y

    def move_to(mut self, x: Int, y: Int) raises:
        """MoveTo: the shortest sequence to (x, y) with no frame buffer
        (no overwrite optimization) (TERM-155)."""
        self._move(x, y)

    # --- lifecycle -----------------------------------------------------------

    def erase(mut self):
        """Erase: mark the screen for a full erase on the next render —
        fullscreen: CSI H CSI 2J; inline: ED0 from row 0, both via
        clearUpdate (TERM-175)."""
        self.clear_ = True

    def redraw(mut self, var newbuf: RenderBuffer) raises -> RenderBuffer:
        """Redraw: a full erase plus a render (upstream Redraw =
        Erase + Render, TERM-175)."""
        self.clear_ = True
        return self.render(newbuf^)

    def resize(mut self, width: Int, height: Int):
        """Resize: tab stops follow; a real size change latches a repaint
        and (non-relative mode) invalidates the cursor model. What the
        latched resize costs is decided in Render (TERM-163/164, W1.10); the
        latch itself is recorded here because Render reads it."""
        if self.has_tabs:
            self.tabs.resize(width)
        if width > 0 and height > 0:
            if self.term_w > 0 and (width != self.term_w or height != self.term_h):
                self.term_resized = True
            self.term_w = width
            self.term_h = height
        if (self.flags & T_RELATIVE_CURSOR) == 0:
            self.cur_x = -1
            self.cur_y = -1

    # --- render entry ---------------------------------------------------------

    def render(mut self, var newbuf: RenderBuffer) raises -> RenderBuffer:
        """Render one frame and return it (the touch records are grown and
        reset, as upstream does in place). The frame is handed back by
        move, not copy: Mojo has no shared pointers, so the caller that
        wants to keep drawing passes its buffer in with `^` and takes the
        result back (this keeps steady-frame allocation flat, TERM-174)."""
        self.newbuf = newbuf^
        self.has_newbuf = True
        self._render()
        self.has_newbuf = False
        var out = self.newbuf^
        self.newbuf = RenderBuffer()
        return out^

    def prepend_string(mut self, var newbuf: RenderBuffer, text: String) raises:
        """PrependString: add the lines of `text` above the frame (TERM-176,
        inline). The prepended lines are unmanaged: the renderer neither
        clears nor updates them. Scrolls with newlines (the cursor rides to
        the bottom), moves to the top without the move checks, IL(offset),
        then each line + CR LF. `offset` counts one line each plus the extra
        rows a line wider than the terminal wraps onto."""
        if len(text.bytes()) == 0:
            return
        self.newbuf = newbuf^
        self.has_newbuf = True
        var w = self.newbuf.width()
        var h = self.newbuf.height()
        self._move(0, h - 1)
        var lines = text.split("\n")
        var offset = 0
        for line in lines:
            var line_width = self.method.string_width(String(line))
            if w > 0 and line_width > w:
                offset += line_width // w
            if line_width == 0 or w == 0 or line_width % w != 0:
                offset += 1
        self.buf += _repeat("\n", offset)
        self.cur_y += offset
        # moveCursor (not move): no cursor checks, inline first-move CR.
        self._move_cursor_write(0, 0, False)
        self.buf += insert_line(offset)
        for line in lines:
            self.buf += String(line)
            self.buf += "\r\n"
        self.has_newbuf = False
        var _ = self.newbuf^
        self.newbuf = RenderBuffer()

    def _render(mut self) raises:
        # Nothing touched, no pending clear, no latched resize: no-op
        # (TERM-132).
        var touched_lines = self.newbuf.touched_lines()
        if not self.clear_ and not self.term_resized and touched_lines == 0:
            return

        # Every reader below indexes the touch list by screen row.
        self.newbuf.grow_touched()

        if not self.has_curbuf or self.curbuf.bounds().empty():
            self.curbuf = new_render_buffer(self.newbuf.width(), self.newbuf.height())
            self.has_curbuf = True

        var new_width = self.newbuf.width()
        var new_height = self.newbuf.height()
        var cur_height = self.curbuf.height()

        self._begin_damage(new_height)

        var size = self._reconcile_size()

        # An inline frame that gives up rows has to erase what it no longer
        # covers (TERM-167's erase; the condition is plumbing here).
        var partial_clear = (
            not self.fullscreen()
            and self.cur_x != -1
            and self.cur_y != -1
            and cur_height > 0
            and cur_height > new_height
        )
        if not self.clear_ and partial_clear:
            self._clear_below(Optional[Cell](None), new_height)

        # Resize the model before diffing so the loop walks every new row.
        if size.frame_resized:
            self.curbuf.resize(new_width, new_height)

        if self.clear_:
            self._clear_update()
            self.clear_ = False
        elif touched_lines > 0 or size.repaint_all:
            if (self.flags & T_SCROLL_OPTIM) != 0 and self.fullscreen():
                # TERM-157..TERM-162 (scroll optimization) land with task
                # W1.10: upstream's pass moves nothing on frames without
                # shifted lines, so this no-op is byte-identical for every
                # W1.9 golden.
                self._scroll_optimize()
            var non_empty = new_height
            non_empty = self._clear_bottom(non_empty)
            var i = 0
            while i < non_empty:
                var t = self.newbuf.touched[i]
                if (
                    size.repaint_all
                    or self.damaged[i]
                    or (
                        t != None
                        and (t.value().first_cell != -1 or t.value().last_cell != -1)
                    )
                ):
                    self._paint_line(i, size.repaint_all)
                i += 1

        if not self.fullscreen() and size.frame_resized:
            # Inline resize leaves the cursor at the frame's last row
            # (TERM-169's move; harmless plumbing for unchanged frames).
            self._move(0, max(new_height - 1, 0))

        # Sync the touch list and reset it: every row keeps a record holding
        # (-1, -1), which the next render's paint loop treats as untouched.
        self.newbuf.grow_touched()
        self._reset_touched()

        # The pen is reset after the frame (TERM-144).
        self._update_pen(Optional[Cell](None))

    def _reset_touched(mut self):
        var i = 0
        while i < len(self.newbuf.touched):
            self.newbuf.touched[i] = Optional[LineData](LineData(-1, -1))
            i += 1

    def _scroll_optimize(mut self) raises:
        """scrollOptimize (TERM-157..TERM-162; the fullscreen+enabled gate
        is TERM-157's and lives in _render): hash-match lines, grow hunks,
        then hard-scroll up-shifts top-down and down-shifts bottom-up,
        grouping contiguous lines with equal shift (TERM-160)."""
        var height = self.newbuf.height()
        if len(self.oldnum) < height:
            var grow = len(self.oldnum)
            while grow < height:
                self.oldnum.append(0)
                grow += 1
            self.container_allocs += 1

        self._update_hashmap()
        if len(self.hashtab) < height:
            return

        # Pass 1 - top to bottom, scrolling up (source below destination).
        var i = 0
        while i < height:
            while i < height and (self.oldnum[i] == NEW_INDEX or self.oldnum[i] <= i):
                i += 1
            if i >= height:
                break
            var shift = self.oldnum[i] - i  # shift > 0
            var start = i
            i += 1
            while (
                i < height
                and self.oldnum[i] != NEW_INDEX
                and self.oldnum[i] - i == shift
            ):
                i += 1
            var end = i - 1 + shift
            if not self._scrolln(shift, start, end, height - 1):
                continue

        # Pass 2 - bottom to top, scrolling down (source above destination).
        i = height - 1
        while i >= 0:
            while i >= 0 and (self.oldnum[i] == NEW_INDEX or self.oldnum[i] >= i):
                i -= 1
            if i < 0:
                break
            var shift = self.oldnum[i] - i  # shift < 0
            var end = i
            i -= 1
            while (
                i >= 0 and self.oldnum[i] != NEW_INDEX and self.oldnum[i] - i == shift
            ):
                i -= 1
            var start = i + 1 - (-shift)
            if not self._scrolln(shift, start, end, height - 1):
                continue

    # --- scroll optimization internals (hashmap + hardscroll) -----------------

    def _update_hashmap(mut self) raises:
        """updateHashmap (TERM-158): rehash changed lines (all of them on a
        shape change), match unique old/new hashes into `oldnum`, then grow
        hunks and discard moves that are not cost-effective."""
        var height = self.newbuf.height()

        if len(self.oldhash) >= height and len(self.newhash) >= height:
            # rehash changed lines
            var i = 0
            while i < height:
                if self.newbuf.touched[i] != None:
                    self.oldhash[i] = line_hash(self.curbuf.buffer.lines[i])
                    self.newhash[i] = line_hash(self.newbuf.buffer.lines[i])
                i += 1
        else:
            # rehash all
            if len(self.oldhash) != height:
                self.oldhash = List[UInt64](capacity=height)
                var j = 0
                while j < height:
                    self.oldhash.append(0)
                    j += 1
                self.container_allocs += 1
            if len(self.newhash) != height:
                self.newhash = List[UInt64](capacity=height)
                var j = 0
                while j < height:
                    self.newhash.append(0)
                    j += 1
                self.container_allocs += 1
            var i = 0
            while i < height:
                self.oldhash[i] = line_hash(self.curbuf.buffer.lines[i])
                self.newhash[i] = line_hash(self.newbuf.buffer.lines[i])
                i += 1

        self.hashtab = List[HashEntry](capacity=(height + 1) * 2)
        var z = 0
        while z < (height + 1) * 2:
            self.hashtab.append(HashEntry(0, 0, 0, 0, 0))
            z += 1
        self.container_allocs += 1

        var i = 0
        while i < height:
            var hashval = self.oldhash[i]
            # Find matching hash or empty slot
            var idx = 0
            while idx < len(self.hashtab) and self.hashtab[idx].value != 0:
                if self.hashtab[idx].value == hashval:
                    break
                idx += 1
            var e = self.hashtab[idx]
            e.value = hashval  # in case this is a new hash
            e.oldcount += 1
            e.oldindex = i
            self.hashtab[idx] = e
            i += 1
        i = 0
        while i < height:
            var hashval = self.newhash[i]
            var idx = 0
            while idx < len(self.hashtab) and self.hashtab[idx].value != 0:
                if self.hashtab[idx].value == hashval:
                    break
                idx += 1
            var e = self.hashtab[idx]
            e.value = hashval
            e.newcount += 1
            e.newindex = i
            self.hashtab[idx] = e
            self.oldnum[i] = NEW_INDEX  # init old indices slice
            i += 1

        # Mark line pairs corresponding to unique hash pairs.
        i = 0
        while i < len(self.hashtab) and self.hashtab[i].value != 0:
            var hsp = self.hashtab[i]
            if hsp.oldcount == 1 and hsp.newcount == 1 and hsp.oldindex != hsp.newindex:
                self.oldnum[hsp.newindex] = hsp.oldindex
            i += 1

        self._grow_hunks()

        # Eliminate bad or impossible shifts: hunks too small for their
        # shift distance can only destroy more than they carry.
        i = 0
        while i < height:
            while i < height and self.oldnum[i] == NEW_INDEX:
                i += 1
            if i >= height:
                break
            var start = i
            var shift = self.oldnum[i] - i
            i += 1
            while (
                i < height
                and self.oldnum[i] != NEW_INDEX
                and self.oldnum[i] - i == shift
            ):
                i += 1
            var size = i - start
            if size < 3 or size + min(size // 8, 2) < abs(shift):
                while start < i:
                    self.oldnum[start] = NEW_INDEX
                    start += 1

        # After clearing invalid hunks, try grow the rest.
        self._grow_hunks()

    def _grow_hunks(mut self) raises:
        """growHunks: extend each hunk forward and back while the next row
        already matches across the shift or moving it is cost-effective.
        backLimit/backRefLimit carry over between hunks, exactly like
        upstream."""
        var back_limit = 0  # limits for cells to fill
        var back_ref_limit = 0  # limit for references
        var height = self.newbuf.height()

        var i = 0
        while i < height and self.oldnum[i] == NEW_INDEX:
            i += 1
        while i < height:
            var start = i
            var shift = self.oldnum[i] - i
            var forward_limit: Int
            var forward_ref_limit: Int
            var end: Int

            # get forward limit
            i = start + 1
            while (
                i < height
                and self.oldnum[i] != NEW_INDEX
                and self.oldnum[i] - i == shift
            ):
                i += 1
            end = i
            while i < height and self.oldnum[i] == NEW_INDEX:
                i += 1

            var next_hunk = i
            forward_limit = i
            if i >= height or self.oldnum[i] >= i:
                forward_ref_limit = i
            else:
                forward_ref_limit = self.oldnum[i]

            i = start - 1

            # grow back
            if shift < 0:
                back_limit = back_ref_limit + (-shift)
            while i >= back_limit:
                if self.newhash[i] == self.oldhash[i + shift] or self._cost_effective(
                    i + shift, i, shift < 0
                ):
                    self.oldnum[i] = i + shift
                else:
                    break
                i -= 1

            i = end
            # grow forward
            if shift > 0:
                forward_limit = forward_ref_limit - shift
            while i < forward_limit:
                if self.newhash[i] == self.oldhash[i + shift] or self._cost_effective(
                    i + shift, i, shift > 0
                ):
                    self.oldnum[i] = i + shift
                else:
                    break
                i += 1

            back_limit = i
            back_ref_limit = back_limit
            if shift > 0:
                back_ref_limit += shift
            i = next_hunk

    def _cost_effective(self, from_: Int, to: Int, blank: Bool) raises -> Bool:
        """costEffective (TERM-159): the count of differing cells before
        the move must be at least the count after it."""
        if from_ == to:
            return False

        var new_from = self.oldnum[from_]
        if new_from == NEW_INDEX:
            new_from = from_

        # Costs before moving.
        var cost_before: Int
        if blank:
            # Cost of updating a blank line at the destination.
            cost_before = self._update_cost_blank(self.newbuf.buffer.lines[to])
        else:
            # Cost of updating the existing line at the destination.
            cost_before = self._update_cost(
                self.curbuf.buffer.lines[to], self.newbuf.buffer.lines[to]
            )
        # Cost of updating the source line.
        cost_before += self._update_cost(
            self.curbuf.buffer.lines[new_from], self.newbuf.buffer.lines[from_]
        )

        # Costs after moving.
        var cost_after: Int
        if new_from == from_:
            # The source becomes blank after the move.
            cost_after = self._update_cost_blank(self.newbuf.buffer.lines[from_])
        else:
            # The source gets updated from another line.
            cost_after = self._update_cost(
                self.curbuf.buffer.lines[new_from],
                self.newbuf.buffer.lines[from_],
            )
        # Cost of moving the source line to the destination.
        cost_after += self._update_cost(
            self.curbuf.buffer.lines[from_], self.newbuf.buffer.lines[to]
        )

        return cost_before >= cost_after

    def _update_cost(self, from_line: List[Cell], to_line: List[Cell]) raises -> Int:
        """updateCost: the number of differing cells between two lines."""
        var cost = 0
        var width = self.curbuf.width()
        var i = 0
        while i < width:
            if not cell_equal(line_at(from_line, i), line_at(to_line, i)):
                cost += 1
            i += 1
        return cost

    def _update_cost_blank(self, to_line: List[Cell]) raises -> Int:
        """updateCostBlank: the cost of blanking a line (BCE assumed): its
        cells that differ from the pen's blank cell."""
        var blank = Optional[Cell](self.cur_cell.copy())
        var cost = 0
        var width = self.curbuf.width()
        var i = 0
        while i < width:
            if not cell_equal(blank, line_at(to_line, i)):
                cost += 1
            i += 1
        return cost

    def _scrolln(mut self, n: Int, top: Int, bot: Int, max_y: Int) raises -> Bool:
        """scrolln: scroll the screen up by n lines over [top, bot].
        Tries the plain SU/SD (or LF/RI at the margins, or DL/IL at the
        bottom) first; an interior region falls back to DECSTBM + the same
        move inside the margins, then resets the region and invalidates the
        cursor (TERM-161, TERM-162); a terminal with no usable scroll at
        all falls back to the DL/IL pair (scrollIdl). On success the model
        buffer is scrolled identically, the moved rows are damaged, and the
        old hashes shift with them."""
        var blank = Optional[Cell](self.cur_cell.copy())
        var v = False
        if n > 0:
            # Scroll up (forward).
            v = self._scroll_up(n, top, bot, 0, max_y, blank)
            if not v:
                self.buf += set_top_bottom_margins(top + 1, bot + 1)
                self.cur_x = -1
                self.cur_y = -1
                v = self._scroll_up(n, top, bot, top, bot, blank)
                self.buf += set_top_bottom_margins(1, max_y + 1)
                self.cur_x = -1
                self.cur_y = -1
            if not v:
                v = self._scroll_idl(n, top, bot - n + 1, blank)
        elif n < 0:
            # Scroll down (backward).
            v = self._scroll_down(-n, top, bot, 0, max_y, blank)
            if not v:
                self.buf += set_top_bottom_margins(top + 1, bot + 1)
                self.cur_x = -1
                self.cur_y = -1
                v = self._scroll_down(-n, top, bot, top, bot, blank)
                self.buf += set_top_bottom_margins(1, max_y + 1)
                self.cur_x = -1
                self.cur_y = -1
                if not v:
                    v = self._scroll_idl(-n, bot + n + 1, top, blank)

        if not v:
            return False

        self._scroll_buffer(n, top, bot, blank)

        # Every row in the range moved, whether or not the application drew
        # into it: a row the scroll already placed costs a comparison and no
        # output, which is the point of scrolling in hardware.
        self._damage(top, bot - top + 1)

        # Shift hash values too; they can be reused.
        self._scroll_oldhash(n, top, bot)

        return True

    def _scroll_buffer(
        mut self, n: Int, top: Int, bot: Int, blank: Optional[Cell]
    ) raises:
        """scrollBuffer: scroll the model buffer by n lines over [top, bot],
        blanking the rows shifted in."""
        if top < 0 or bot < top or bot >= self.curbuf.height():
            # Nothing to scroll
            return

        if n < 0:
            # shift n lines downwards
            var limit = top - n
            var line = bot
            while line >= limit and line >= 0 and line >= top:
                var src = self.curbuf.buffer.lines[line + n].copy()
                self.curbuf.buffer.lines[line] = src^
                line -= 1
            line = top
            while line < limit and line <= self.curbuf.height() - 1 and line <= bot:
                self.curbuf.fill_area(blank, rect(0, line, self.curbuf.width(), 1))
                line += 1

        if n > 0:
            # shift n lines upwards
            var limit = bot - n
            var line = top
            while line <= limit and line <= self.curbuf.height() - 1 and line <= bot:
                var src = self.curbuf.buffer.lines[line + n].copy()
                self.curbuf.buffer.lines[line] = src^
                line += 1
            line = bot
            while line > limit and line >= 0 and line >= top:
                self.curbuf.fill_area(blank, rect(0, line, self.curbuf.width(), 1))
                line -= 1

    def _scroll_up(
        mut self,
        n: Int,
        top: Int,
        bot: Int,
        min_y: Int,
        max_y: Int,
        blank: Optional[Cell],
    ) raises -> Bool:
        """scrollUp: LF at the bottom margin for a single full-screen row,
        DL at the top when the region reaches the bottom, SU (or LF\n when
        absent) for a full-screen region (TERM-161)."""
        if n == 1 and top == min_y and bot == max_y:
            self._move(0, bot)
            self._update_pen(blank)
            self.buf += "\n"
        elif n == 1 and bot == max_y:
            self._move(0, top)
            self._update_pen(blank)
            self.buf += delete_line(1)
        elif top == min_y and bot == max_y:
            var supports_su = (self.caps & CAP_SU) != 0
            self._move(0, bot)
            self._update_pen(blank)
            if supports_su:
                self.buf += scroll_up(n)
            else:
                self.buf += _repeat("\n", n)
        elif bot == max_y:
            self._move(0, top)
            self._update_pen(blank)
            self.buf += delete_line(n)
        else:
            return False
        return True

    def _scroll_down(
        mut self,
        n: Int,
        top: Int,
        bot: Int,
        min_y: Int,
        max_y: Int,
        blank: Optional[Cell],
    ) raises -> Bool:
        """scrollDown: RI at the top margin for a single full-screen row, IL
        when the region reaches the bottom, SD (or RI\n when absent) for a
        full-screen region (TERM-161)."""
        if n == 1 and top == min_y and bot == max_y:
            self._move(0, top)
            self._update_pen(blank)
            self.buf += REVERSE_INDEX
        elif n == 1 and bot == max_y:
            self._move(0, top)
            self._update_pen(blank)
            self.buf += insert_line(1)
        elif top == min_y and bot == max_y:
            self._move(0, top)
            self._update_pen(blank)
            if (self.caps & CAP_SD) != 0:
                self.buf += scroll_down(n)
            else:
                self.buf += _repeat(REVERSE_INDEX, n)
        elif bot == max_y:
            self._move(0, top)
            self._update_pen(blank)
            self.buf += insert_line(n)
        else:
            return False
        return True

    def _scroll_idl(
        mut self, n: Int, del_: Int, ins_: Int, blank: Optional[Cell]
    ) raises -> Bool:
        """scrollIdl: the DL/IL pair fallback — delete n lines at del_ and
        insert n at ins_. Unreachable in practice (the DECSTBM retry always
        succeeds once the margins match the region), kept because upstream
        keeps it."""
        if n < 0:
            return False

        # Delete lines
        self._move(0, del_)
        self._update_pen(blank)
        self.buf += delete_line(n)

        # Insert lines
        self._move(0, ins_)
        self._update_pen(blank)
        self.buf += insert_line(n)

        return True

    def _scroll_oldhash(mut self, n: Int, top: Int, bot: Int) raises:
        """scrollOldhash: shift the old hashes by n lines over [top, bot]
        (memmove semantics), rehashing the rows shifted in from the
        (already scrolled) model."""
        if len(self.oldhash) == 0:
            return

        var size = bot - top + 1 - abs(n)
        if n > 0:
            # Move existing hashes up.
            var i = top
            while i < top + size:
                if i + n < len(self.oldhash):
                    self.oldhash[i] = self.oldhash[i + n]
                i += 1
            # Recalculate hashes for newly shifted-in lines.
            i = bot
            while i > bot - n:
                if i < len(self.oldhash):
                    self.oldhash[i] = line_hash(self.curbuf.buffer.lines[i])
                i -= 1
        else:
            # Move existing hashes down (high to low: the ranges overlap).
            var i = size - 1
            while i >= 0:
                if top - n + i < len(self.oldhash):
                    self.oldhash[top - n + i] = self.oldhash[top + i]
                i -= 1
            # Recalculate hashes for newly shifted-in lines.
            i = top
            while i < top - n:
                if i < len(self.oldhash):
                    self.oldhash[i] = line_hash(self.curbuf.buffer.lines[i])
                i += 1

    # --- damage and size reconciliation -------------------------------------

    def _begin_damage(mut self, height: Int):
        if len(self.damaged) != height:
            self.damaged = List[Bool]()
            var i = 0
            while i < height:
                self.damaged.append(False)
                i += 1
            self.container_allocs += 1
            return
        var i = 0
        while i < len(self.damaged):
            self.damaged[i] = False
            i += 1

    def _damage(mut self, y: Int, n: Int):
        var i = max(y, 0)
        var end = min(y + n, len(self.damaged))
        while i < end:
            self.damaged[i] = True
            i += 1

    def _reconcile_size(mut self) -> SizeChange:
        var new_width = self.newbuf.width()
        var new_height = self.newbuf.height()
        var cur_width = self.curbuf.width()
        var cur_height = self.curbuf.height()

        var change = SizeChange(
            cur_width != new_width or cur_height != new_height, False
        )

        if self.term_resized:
            if self.fullscreen():
                self.clear_ = True
            else:
                change.repaint_all = True
            self.term_resized = False

        if change.frame_resized:
            # No row keeps its meaning, so the hashes that describe them
            # are worth nothing (TERM-166); inline uses the narrower
            # partial clear in _render instead.
            self.oldhash = List[UInt64]()
            self.newhash = List[UInt64]()
            if self.fullscreen():
                self.clear_ = True
            # Nor does the application's touch list, which never saw rows
            # that vanished and came back between two frames.
            self._damage(0, new_height)

        # A width change re-measures drift-prone rows (TERM-173, W1.10); the
        # record itself is kept by paint runs.
        if not self.fullscreen() and cur_width != new_width:
            var y = 0
            while y < len(self.drift_rows):
                if self.drift_rows[y]:
                    self._damage(y, 1)
                y += 1

        return change

    # --- pen -----------------------------------------------------------------

    def _update_pen(mut self, cell: Optional[Cell]) raises:
        """updatePen: SGR/OSC 8 transitions via profile-converted styles
        (TERM-142); a zero target resets with CSI m when the diff is
        longer; links re-open on change (TERM-143)."""
        var c = empty_cell()
        if cell != None:
            c = cell.value().copy()

        var new_style = convert_style(c.style, self.profile)
        var new_link = convert_link(c.link, self.profile)
        var old_style = convert_style(self.cur_cell.style, self.profile)
        var old_link = convert_link(self.cur_cell.link, self.profile)

        if not new_style.equal(old_style):
            var seq = style_diff(Optional[Style](old_style), Optional[Style](new_style))
            # a CSI m reset is 2 bytes.
            if new_style.is_zero() and len(seq.bytes()) > 2:
                seq = RESET_STYLE
            self.buf += seq
            self.cur_cell.style = c.style.copy()
        if not new_link.equal(old_link):
            self.buf += set_hyperlink(new_link.url, new_link.params)
            self.cur_cell.link = c.link.copy()

    # --- cursor movement (TERM-149..TERM-153, TERM-155) ----------------------

    def _move(mut self, var x: Int, var y: Int) raises:
        """move: autowrap arithmetic, pen reset on row change, phantom
        reset, clamping, then the optimized moveCursor."""
        var width = 0
        var height = 0
        if self.has_curbuf:
            width = self.curbuf.width()
            height = self.curbuf.height()
        if self.has_newbuf:
            width = max(self.newbuf.width(), width)
            height = max(self.newbuf.height(), height)

        if width > 0 and x >= width:
            # Handle autowrap.
            y += x // width
            x = x % width

        # Some moves (LF) can apply styles at the new position: reset the
        # pen first when changing rows with a non-default pen.
        var blank = self.cur_cell.copy()
        var reset_pen = y != self.cur_y and not blank.equal(empty_cell())
        if reset_pen:
            self._update_pen(Optional[Cell](None))

        # Reset the phantom (pending wrap) state.
        if self.at_phantom:
            self.cur_x = 0
            self.buf += "\r"
            self.at_phantom = False

        if height > 0:
            # Clamp the remembered row only when the buffer covers the
            # screen (non-relative mode); an inline cursor may legitimately
            # sit below the frame.
            if (self.flags & T_RELATIVE_CURSOR) == 0 and self.cur_y > height - 1:
                self.cur_y = height - 1
            if y > height - 1:
                y = height - 1

        if x == self.cur_x and y == self.cur_y:
            return

        self._move_cursor_write(x, y, True)

    def _move_cursor_write(mut self, x: Int, y: Int, overwrite: Bool) raises:
        """The member moveCursor: inline first-move CR, then the sequence."""
        if (
            not self.fullscreen()
            and (self.flags & T_RELATIVE_CURSOR) != 0
            and self.cur_x == -1
            and self.cur_y == -1
        ):
            # First cursor movement in inline mode: column 0 first
            # (TERM-133's inline form).
            self.buf += "\r"
            self.cur_x = 0
            self.cur_y = 0
        var seq = self._move_cursor_seq(x, y, overwrite)
        self.buf += seq
        self.cur_x = x
        self.cur_y = y

    def _move_cursor_seq(mut self, x: Int, y: Int, overwrite: Bool) raises -> String:
        """The free moveCursor: CUP for non-local moves (TERM-149), else the
        shortest of relative / CR+relative / home+relative over the enabled
        tab and backspace combinations (TERM-150)."""
        var fx = self.cur_x
        var fy = self.cur_y
        var relative = (self.flags & T_RELATIVE_CURSOR) != 0

        var seq = String()
        if not relative:
            var width = -1
            if self.has_tabs:
                width = self.tabs.width()
            if self.has_newbuf and width == -1:
                width = self.newbuf.width()
            # Method #0: CUP when the distance is long or unknown.
            seq = cursor_position(x + 1, y + 1)
            if fx == -1 or fy == -1 or width == -1 or _not_local(width, fx, fy, x, y):
                return seq

        var trials = 0
        if (self.caps & CAP_HT) != 0:
            trials |= 2
        if (self.caps & CAP_BS) != 0:
            trials |= 1

        var i = 0
        while i <= trials:
            if (i & ~trials) != 0:
                i += 1
                continue
            var use_tabs = (i & 2) != 0
            var use_backspace = (i & 1) != 0

            # Method #1: relative from current.
            var nseq1 = self._relative_cursor_move(
                fx, fy, x, y, overwrite, use_tabs, use_backspace
            )
            if (i == 0 and len(seq.bytes()) == 0) or len(nseq1.bytes()) < len(
                seq.bytes()
            ):
                seq = nseq1

            # Method #2: CR + relative.
            var nseq2 = "\r" + self._relative_cursor_move(
                0, fy, x, y, overwrite, use_tabs, use_backspace
            )
            if len(nseq2.bytes()) < len(seq.bytes()):
                seq = nseq2

            if not relative:
                # Method #3: home + relative (never in relative mode,
                # TERM-153).
                var nseq3 = CURSOR_HOME_POSITION + self._relative_cursor_move(
                    0, 0, x, y, overwrite, use_tabs, use_backspace
                )
                if len(nseq3.bytes()) < len(seq.bytes()):
                    seq = nseq3
            i += 1

        return seq

    def _relative_cursor_move(
        mut self,
        var fx: Int,
        fy: Int,
        tx: Int,
        ty: Int,
        var overwrite: Bool,
        use_tabs: Bool,
        use_backspace: Bool,
    ) raises -> String:
        """relativeCursorMove: the relative sequence for the vertical and
        horizontal deltas, using VPA/CUD/newlines, CUU/RI, HPA/CHA/CUF/CUB,
        hard tabs, backspace, and overwrite by re-emitting identical cells
        (TERM-151, TERM-152)."""
        var seq = String()
        if not self.has_newbuf:
            overwrite = False

        if ty != fy:
            var yseq = ""
            if (self.caps & CAP_VPA) != 0 and (self.flags & T_RELATIVE_CURSOR) == 0:
                yseq = vertical_position_absolute(ty + 1)

            if ty > fy:
                var n = ty - fy
                var cud = cursor_down(n)
                if len(yseq.bytes()) == 0 or len(cud.bytes()) < len(yseq.bytes()):
                    yseq = cud
                # n newlines cost n bytes.
                if not self.fullscreen() or n < len(yseq.bytes()):
                    yseq = _repeat("\n", n)
                    if (self.flags & T_MAP_NEWLINE) != 0:
                        fx = 0
            elif ty < fy:
                var n = fy - ty
                var cuu = cursor_up(n)
                if len(yseq.bytes()) == 0 or len(cuu.bytes()) < len(yseq.bytes()):
                    yseq = cuu
                if n == 1 and fy - 1 > 0:
                    yseq = REVERSE_INDEX

            seq += yseq

        if tx != fx:
            var xseq = ""
            if (self.flags & T_RELATIVE_CURSOR) == 0:
                if (self.caps & CAP_HPA) != 0:
                    xseq = horizontal_position_absolute(tx + 1)
                elif (self.caps & CAP_CHA) != 0:
                    xseq = cursor_horizontal_absolute(tx + 1)

            if tx > fx:
                var n = tx - fx
                if use_tabs and self.has_tabs:
                    var tabs_count = 0
                    var col = fx
                    while self.tabs.next(col) <= tx:
                        tabs_count += 1
                        if col == self.tabs.next(col) or col >= self.tabs.width() - 1:
                            break
                        col = self.tabs.next(col)
                    if tabs_count > 0:
                        # CHT is deliberately unused upstream (terminal
                        # support is spotty); plain HT bytes are emitted.
                        seq += _repeat("\t", tabs_count)
                        n = tx - col
                        fx = col

                var cuf = cursor_forward(n)
                if len(xseq.bytes()) == 0 or len(cuf.bytes()) < len(xseq.bytes()):
                    xseq = cuf

                # Overwrite: re-emit identical, same-pen cells instead of
                # moving (TERM-152).
                var ovw = String()
                if overwrite and ty >= 0:
                    var i = 0
                    while i < n:
                        var cell = self.newbuf.cell_at(fx + i, ty)
                        if cell != None and cell.value().width > 0:
                            i += cell.value().width - 1
                            if not cell.value().style.equal(
                                self.cur_cell.style
                            ) or not cell.value().link.equal(self.cur_cell.link):
                                overwrite = False
                                break
                        i += 1
                if overwrite and ty >= 0:
                    var i = 0
                    while i < n:
                        var cell = self.newbuf.cell_at(fx + i, ty)
                        if cell != None and cell.value().width > 0:
                            ovw += cell.value().content
                            i += cell.value().width - 1
                        i += 1
                if overwrite and len(ovw.bytes()) < len(xseq.bytes()):
                    xseq = ovw
            elif tx < fx:
                var n = fx - tx
                if use_tabs and self.has_tabs and (self.caps & CAP_CBT) != 0:
                    # VT100 does not support backward tabs.
                    var col = fx
                    var cbt = 0
                    while self.tabs.prev(col) >= tx:
                        col = self.tabs.prev(col)
                        cbt += 1
                        if col == self.tabs.prev(col) or col <= 0:
                            break
                    if cbt > 0:
                        seq += cursor_backward_tab(cbt)
                        n = col - tx

                var cub = cursor_backward(n)
                if len(xseq.bytes()) == 0 or len(cub.bytes()) < len(xseq.bytes()):
                    xseq = cub

                if use_backspace and n < len(xseq.bytes()):
                    xseq = _repeat("\b", n)

            seq += xseq

        return seq

    # --- cell output (TERM-142, TERM-145..TERM-148) --------------------------

    def _put_cell(mut self, cell: Optional[Cell]) raises:
        """putCell: the lower-right corner is written with autowrap off
        (TERM-147); a multi-codepoint cluster there keeps autowrap on and
        cancels the pending wrap with CR."""
        var width = self.newbuf.width()
        var height = self.newbuf.height()
        var at_margin = self.cur_x == width - 1 and not self.no_wrap_line
        var lower_right = at_margin and self.fullscreen() and self.cur_y == height - 1

        if lower_right and cell != None and _rune_count(cell.value().content) > 1:
            self._put_attr_cell(cell)
            if self.at_phantom:
                self.buf += "\r"
                self.cur_x = 0
                self.at_phantom = False
            return

        if lower_right:
            self._put_cell_lr(cell)
        else:
            self._put_attr_cell(cell)

    def _put_attr_cell(mut self, cell: Optional[Cell]) raises:
        """putAttrCell: zero-width placeholders are never written
        (TERM-145); a pending wrap wraps first (TERM-146)."""
        if cell != None and cell.value().width == 0:
            return

        if self.at_phantom:
            # Assume autowrap is on: wrap to the next row.
            self.cur_x = 0
            self.cur_y += 1
            self.at_phantom = False

        self._update_pen(cell)
        var cell_width = 1
        if cell == None:
            self.buf += " "
        else:
            self.buf += cell.value().content
            cell_width = cell.value().width

        self.cur_x += cell_width
        if self.cur_x >= self.newbuf.width():
            self.at_phantom = True

    def _put_cell_lr(mut self, cell: Optional[Cell]) raises:
        """putCellLR: the lower-right cell with autowrap off; a wide
        placeholder there is not written at all."""
        var cur_x = self.cur_x
        if not _is_wide_ph(cell):
            self.buf += RESET_MODE_AUTO_WRAP
            self._put_attr_cell(cell)
            self.at_phantom = False
            self.cur_x = cur_x
            self.buf += SET_MODE_AUTO_WRAP

    # --- ranges: emitRange / putRange (TERM-137, TERM-138, TERM-152) --------

    def _emit_range(mut self, y: Int, var off: Int, var n: Int) raises -> Bool:
        """emitRange: write n cells of row y from offset `off`, optimizing
        runs with ECH (clearable blanks, TERM-137) and REP (equal ASCII,
        TERM-138). Returns whether the cursor is mid-range (eoi)."""
        var has_ech = (self.caps & CAP_ECH) != 0
        var has_rep = (self.caps & CAP_REP) != 0
        var line = self.newbuf.buffer.lines[y].copy()

        if has_ech or has_rep:
            while n > 0:
                # Lead with the cells that break the run.
                while n > 1 and not cell_equal(
                    line_at(line, off), line_at(line, off + 1)
                ):
                    self._put_cell(line_at(line, off))
                    off += 1
                    n -= 1

                var cell0 = empty_cell()
                var c0 = line_at(line, off)
                if c0 != None:
                    cell0 = c0.value().copy()
                if n == 1:
                    self._put_cell(Optional[Cell](cell0))
                    return False

                var count = 2
                while count < n and cell_equal(
                    line_at(line, off + count), Optional[Cell](cell0)
                ):
                    count += 1

                var ech = erase_character(count)
                var cup = cursor_position(self.cur_x + count, self.cur_y)
                var rep = repeat_previous_character(count)
                if (
                    has_ech
                    and count > len(ech.bytes()) + len(cup.bytes())
                    and can_clear_with(Optional[Cell](cell0))
                ):
                    self._update_pen(Optional[Cell](cell0))
                    self.buf += ech
                    if count < n:
                        self._move(self.cur_x + count, self.cur_y)
                    else:
                        return True  # cursor in the middle
                elif (
                    has_rep
                    and count > len(rep.bytes())
                    and _is_single_printable_ascii(cell0.content)
                ):
                    # REP repeats only the last rune and only ASCII is safe.
                    var wrap_possible = self.cur_x + count >= self.newbuf.width()
                    var rep_count = count
                    if wrap_possible:
                        rep_count -= 1

                    self._update_pen(Optional[Cell](cell0))
                    self._put_cell(Optional[Cell](cell0))
                    rep_count -= 1  # cell0 is a single-width ASCII cell

                    self.buf += repeat_previous_character(rep_count)
                    self.cur_x += rep_count
                    if wrap_possible:
                        # Write the final cell explicitly so the run never
                        # relies on the wrap (TERM-138).
                        self._put_cell(Optional[Cell](cell0))
                else:
                    var i = 0
                    while i < count:
                        self._put_cell(line_at(line, off + i))
                        i += 1

                off += min(max(count, 0), len(line) - off)
                n -= count

            return False

        var i = 0
        while i < n:
            self._put_cell(line_at(line, off + i))
            i += 1
        return False

    def _put_range(mut self, y: Int, var start: Int, end: Int) raises -> Bool:
        """putRange: write [start, end] of row y, skipping runs that already
        match the model (TERM-134's minimal writes)."""
        var old_line = self.curbuf.buffer.lines[y].copy()
        var new_line = self.newbuf.buffer.lines[y].copy()

        var inline_len = len(cursor_position(start + 1, y + 1).bytes())
        var hpa_len = len(horizontal_position_absolute(start + 1).bytes())
        var cuf_len = len(cursor_forward(start + 1).bytes())
        var inline_cost = min(inline_len, min(hpa_len, cuf_len))

        if end - start + 1 > inline_cost:
            var j = start
            var same = 0
            while j <= end:
                var old_cell = line_at(old_line, j)
                var new_cell = line_at(new_line, j)
                if same == 0 and _is_wide_ph(old_cell) and _is_wide_ph(new_cell):
                    j += 1
                    continue
                if cell_equal(old_cell, new_cell):
                    same += 1
                else:
                    if same > end - start:
                        _ = self._emit_range(y, start, j - same - start)
                        self._move(j, y)
                        start = j
                    same = 0
                j += 1

            var eoi = self._emit_range(y, start, j - same - start)
            if same == 0:
                return eoi
            return True

        return self._emit_range(y, start, end - start + 1)

    # --- clearing helpers (TERM-135, TERM-136, TERM-141) ---------------------

    def _clear_to_end(mut self, blank: Optional[Cell], force_in: Bool) raises:
        """clearToEnd: EL0 (or blanks) to the end of line; the model line is
        brought in line with what the erase leaves (TERM-135)."""
        var force = force_in
        if self.cur_y >= 0:
            var curline = self.curbuf.buffer.lines[self.cur_y].copy()
            var j = self.cur_x
            while j < self.newbuf.width():
                if j >= 0:
                    var c = line_at(curline, j)
                    if not cell_equal(c, blank):
                        self.curbuf.buffer.set_cell(j, self.cur_y, blank)
                        force = True
                j += 1

        if force:
            self._update_pen(blank)
            var count = self.newbuf.width() - self.cur_x
            if self._el0_cost() <= count:
                self.buf += ERASE_LINE_RIGHT
            else:
                var i = 0
                while i < count:
                    self._put_cell(blank)
                    i += 1

    def _el0_cost(self) -> Int:
        """el0Cost: EL0 is free on any terminal with caps (BCE); on a dumb
        one it costs its bytes."""
        if self.caps != NO_CAPS:
            return 0
        return EL0_LEN

    def _insert_cells(mut self, y: Int, off: Int, var count: Int) raises:
        """insertCells: ICH when available, else IRM (TERM-139)."""
        var supports_ich = (self.caps & CAP_ICH) != 0
        if supports_ich:
            self.buf += insert_character(count)
        else:
            self.buf += SET_MODE_INSERT_REPLACE

        var line = self.newbuf.buffer.lines[y].copy()
        var i = 0
        while count > 0:
            self._put_attr_cell(line_at(line, off + i))
            count -= 1
            i += 1

        if not supports_ich:
            self.buf += RESET_MODE_INSERT_REPLACE

    def _delete_cells(mut self, count: Int):
        """deleteCells: DCH (TERM-140)."""
        self.buf += delete_character(count)

    def _clear_to_bottom(mut self, blank: Optional[Cell]) raises:
        """clearToBottom: ED0 from the cursor, and the model follows."""
        var row = self.cur_y
        var col = self.cur_x
        if row < 0:
            row = 0
        self._update_pen(blank)
        self.buf += ERASE_SCREEN_BELOW
        self.curbuf.clear_area(rect(col, row, self.curbuf.width() - col, 1))
        self.curbuf.clear_area(
            rect(0, row + 1, self.curbuf.width(), self.curbuf.height() - row - 1)
        )

    def _clear_bottom(mut self, total: Int) raises -> Int:
        """clearBottom: trailing all-blank changed rows are erased with ED0
        from the first such row — never a row earlier (TERM-141). Returns
        the top of the region left to paint."""
        if total <= 0:
            return 0

        var top = total
        var last = min(self.curbuf.width(), self.newbuf.width())
        var blank = self.cur_cell.copy()
        var can_clear_blank = can_clear_with(Optional[Cell](blank))
        var row = total - 1

        if can_clear_blank:
            while row >= 0:
                var old_line = self.curbuf.buffer.lines[row].copy()
                var new_line = self.newbuf.buffer.lines[row].copy()

                var ok = True
                var col = 0
                while ok and col < last:
                    ok = cell_equal(line_at(new_line, col), Optional[Cell](blank))
                    col += 1
                if not ok:
                    break

                col = 0
                while ok and col < last:
                    ok = cell_equal(line_at(old_line, col), Optional[Cell](blank))
                    col += 1
                if not ok:
                    top = row
                row -= 1

            if top < total:
                # Erase from the first row of the trailing blank region;
                # starting earlier would wipe rows this frame never touches.
                self._move(0, top)
                self._clear_to_bottom(Optional[Cell](blank))
                # The model rows the erase blanked now match the new frame,
                # so their old hashes are the new hashes (upstream syncs
                # them here; the scroll pass reuses them).
                if (
                    len(self.oldhash) > 0
                    and len(self.newhash) > 0
                    and row < len(self.oldhash)
                    and row < len(self.newhash)
                ):
                    var r = top
                    while r < self.newbuf.height():
                        if r < len(self.oldhash) and r < len(self.newhash):
                            self.oldhash[r] = self.newhash[r]
                        r += 1

        return top

    def _clear_screen(mut self, blank: Optional[Cell]) raises:
        """clearScreen: cursor home, ED2, and a blank model."""
        self._update_pen(blank)
        self.buf += CURSOR_HOME_POSITION
        self.buf += ERASE_ENTIRE_SCREEN
        self.cur_x = 0
        self.cur_y = 0
        self.curbuf.fill(blank)

    def _clear_below(mut self, blank: Optional[Cell], row: Int) raises:
        """clearBelow: erase everything below and including the row."""
        self._move(0, row)
        self._clear_to_bottom(blank)

    def _clear_update(mut self) raises:
        """clearUpdate: full redraw on the erase/clear path (first frames,
        Erase plumbing; TERM-175's Redraw surface is W1.10)."""
        var blank = self.cur_cell.copy()
        var non_empty: Int
        if self.fullscreen():
            # Use the max height so newly added rows are written too.
            non_empty = max(self.curbuf.height(), self.newbuf.height())
            self._clear_screen(Optional[Cell](blank))
        else:
            non_empty = self.newbuf.height()
            self._clear_below(Optional[Cell](None), 0)
        non_empty = self._clear_bottom(non_empty)
        var i = 0
        while i < non_empty and i < self.newbuf.height():
            self._paint_line(i, False)
            i += 1

    # --- line painting (TERM-134..TERM-140, TERM-145, TERM-148) --------------

    def _line_has_drift(self, line: List[Cell]) raises -> Bool:
        """lineHasDrift (TERM-170): a wide cell, or a cell whose width the
        active method and the terminal's may disagree on. ASCII is always
        safe."""
        var i = 0
        while i < len(line):
            var c = line[i]
            if c.width == 0 or len(c.content.bytes()) == 0:
                i += 1
                continue
            if c.width > 1:
                return True
            if _is_single_printable_ascii(c.content):
                i += 1
                continue
            if self.method.string_width(c.content) != string_width(c.content):
                return True
            i += 1
        return False

    def _mark_drift(mut self, y: Int, height: Int, drift: Bool):
        var n = max(height, y + 1)
        while len(self.drift_rows) < n:
            self.drift_rows.append(False)
        if y >= 0:
            self.drift_rows[y] = drift

    def _paint_line(mut self, y: Int, force: Bool) raises:
        """paintLine: a drift-prone row, or any row when forced, is
        repainted; every other row is diffed (TERM-134). Without the
        grapheme-width negotiation (mode 2027) the two width models may
        disagree on a drift row, so it is painted with autowrap off (a
        clipped half-glyph beats a wrap onto the next row) and the cursor
        re-anchored absolutely afterward (TERM-171)."""
        var drift = self._line_has_drift(
            self.curbuf.buffer.lines[y]
        ) or self._line_has_drift(self.newbuf.buffer.lines[y])
        self._mark_drift(y, self.newbuf.height(), drift)
        if drift and (self.flags & T_GRAPHEME_WIDTH) == 0:
            self.no_wrap_line = True
            self.buf += RESET_MODE_AUTO_WRAP
            self._repaint_line(y)
            self.no_wrap_line = False
            self.buf += SET_MODE_AUTO_WRAP
            self._reanchor_wide_line()
        elif drift or force:
            self._repaint_line(y)
        else:
            self._transform_line(y)

    def _reanchor_wide_line(mut self) raises:
        """reanchorWideLine: put the cursor back on a column (and row) the
        model can name after a drift row that may have wrapped for real
        (TERM-171). With grapheme width negotiated the models agree, so no
        re-anchor is done. In relative mode only the column can be
        recovered (CHA); otherwise an absolute CUP also cancels a pending
        wrap."""
        if (self.flags & T_RELATIVE_CURSOR) != 0:
            if self.at_phantom or self.cur_x < 0 or self.cur_x >= self.newbuf.width():
                return
            self.buf += cursor_horizontal_absolute(self.cur_x + 1)
            return

        if self.cur_x < 0 or self.cur_y < 0:
            return

        var x = min(self.cur_x, self.newbuf.width() - 1)
        self.buf += cursor_position(x + 1, self.cur_y + 1)
        self.cur_x = x
        self.at_phantom = False

    def _repaint_line(mut self, y: Int) raises:
        """repaintLine: EL0 from column 0 then the new cells, so the output
        does not depend on the model; a cell too wide for the margin is
        clipped and the model records the clipped tail as blank."""
        var new_line = self.newbuf.buffer.lines[y].copy()

        self._move(0, y)
        var blank = self.cur_cell.copy()
        self._update_pen(Optional[Cell](blank))
        self.buf += ERASE_LINE_RIGHT
        self.cur_x = 0

        var width = self.newbuf.width()
        var clipped = width
        var x = 0
        while x < width:
            var c = line_at(new_line, x)
            if c != None and not _is_wide_ph(c) and x + c.value().width > width:
                clipped = x
                break
            x += 1

        # Trailing blanks need no write after the erase.
        var last = -1
        x = 0
        while x < clipped:
            var c = line_at(new_line, x)
            if (
                c != None
                and not _is_wide_ph(c)
                and not cell_equal(c, Optional[Cell](blank))
            ):
                last = x
            x += 1
        x = 0
        while x <= last:
            self._put_cell(line_at(new_line, x))
            x += 1

        # Adopt the new line as the model; the clipped tail was never
        # painted, so it is recorded as blank.
        var old_len = len(self.curbuf.buffer.lines[y])
        if old_len == len(new_line):
            x = 0
            while x < old_len:
                self.curbuf.buffer.lines[y][x] = new_line[x].copy()
                x += 1
            x = clipped
            while x < width and x < old_len:
                self.curbuf.buffer.lines[y][x] = Cell()
                x += 1

    def _transform_line(mut self, y: Int) raises:
        """transformLine: the cell-level diff of row y (TERM-135,
        TERM-136, TERM-139, TERM-140), never called on a drift-prone row."""
        var first_cell: Int
        var o_last_cell: Int
        var n_last_cell: Int
        var new_line = self.newbuf.buffer.lines[y].copy()

        # Find the first changed cell; leading blanks may be EL1's to clear.
        var blank = line_at(new_line, 0)

        if can_clear_with(blank):
            var o_first_cell = 0
            while o_first_cell < self.curbuf.width():
                if not cell_equal(
                    line_at(self.curbuf.buffer.lines[y], o_first_cell), blank
                ):
                    break
                o_first_cell += 1
            var n_first_cell = 0
            while n_first_cell < self.newbuf.width():
                if not cell_equal(line_at(new_line, n_first_cell), blank):
                    break
                n_first_cell += 1

            if n_first_cell == o_first_cell:
                first_cell = n_first_cell
                while first_cell < self.newbuf.width() and cell_equal(
                    line_at(self.curbuf.buffer.lines[y], first_cell),
                    line_at(new_line, first_cell),
                ):
                    first_cell += 1
            elif o_first_cell > n_first_cell:
                first_cell = n_first_cell
            else:
                # oFirstCell < nFirstCell: EL1 may be cheaper than writing
                # the leading blanks (TERM-135, TERM-136).
                first_cell = o_first_cell
                var el1_cost = EL1_LEN
                if el1_cost < n_first_cell - o_first_cell:
                    if n_first_cell >= self.newbuf.width():
                        self._move(0, y)
                        self._update_pen(blank)
                        self.buf += ERASE_LINE_RIGHT
                    else:
                        self._move(n_first_cell - 1, y)
                        self._update_pen(blank)
                        self.buf += ERASE_LINE_LEFT
                    while first_cell < n_first_cell:
                        self.curbuf.buffer.set_cell(first_cell, y, blank)
                        first_cell += 1
        else:
            first_cell = 0
            while first_cell < self.newbuf.width() and cell_equal(
                line_at(new_line, first_cell),
                line_at(self.curbuf.buffer.lines[y], first_cell),
            ):
                first_cell += 1

        # No change: done.
        if first_cell >= self.newbuf.width():
            return

        blank = line_at(new_line, self.newbuf.width() - 1)
        if blank != None and not can_clear_with(blank):
            # The last cell is not clearable: paint the differing span
            # exactly, no end-of-line erase.
            n_last_cell = self.newbuf.width() - 1
            while n_last_cell > first_cell and cell_equal(
                line_at(new_line, n_last_cell),
                line_at(self.curbuf.buffer.lines[y], n_last_cell),
            ):
                n_last_cell -= 1
            if n_last_cell >= first_cell:
                self._move(first_cell, y)
                _ = self._put_range(y, first_cell, n_last_cell)
                self._copy_model_line(y, first_cell)
            return

        # Last non-blank cell of the old line.
        o_last_cell = self.newbuf.width() - 1
        while o_last_cell > first_cell and cell_equal(
            line_at(self.curbuf.buffer.lines[y], o_last_cell), blank
        ):
            o_last_cell -= 1

        # Last non-blank cell of the new line.
        n_last_cell = self.newbuf.width() - 1
        while n_last_cell > first_cell and cell_equal(
            line_at(new_line, n_last_cell), blank
        ):
            n_last_cell -= 1

        if n_last_cell == first_cell and self._el0_cost() < o_last_cell - n_last_cell:
            # Only the first cell differs and the rest turned blank.
            self._move(first_cell, y)
            if not cell_equal(line_at(new_line, first_cell), blank):
                self._put_cell(line_at(new_line, first_cell))
            self._clear_to_end(blank, False)
        elif n_last_cell != o_last_cell and not cell_equal(
            line_at(new_line, n_last_cell),
            line_at(self.curbuf.buffer.lines[y], o_last_cell),
        ):
            self._move(first_cell, y)
            if o_last_cell - n_last_cell > self._el0_cost():
                if self._put_range(y, first_cell, n_last_cell):
                    self._move(n_last_cell + 1, y)
                self._clear_to_end(blank, False)
            else:
                var n = max(n_last_cell, o_last_cell)
                _ = self._put_range(y, first_cell, n)
        else:
            var n_last_non_blank = n_last_cell
            var o_last_non_blank = o_last_cell

            # Find the last cells that really differ (can reach -1).
            while cell_equal(
                line_at(new_line, n_last_cell),
                line_at(self.curbuf.buffer.lines[y], o_last_cell),
            ):
                if not cell_equal(
                    line_at(new_line, n_last_cell - 1),
                    line_at(self.curbuf.buffer.lines[y], o_last_cell - 1),
                ):
                    break
                n_last_cell -= 1
                o_last_cell -= 1
                if n_last_cell == -1 or o_last_cell == -1:
                    break

            var n = min(o_last_cell, n_last_cell)
            if n >= first_cell:
                self._move(first_cell, y)
                _ = self._put_range(y, first_cell, n)

            if o_last_cell < n_last_cell:
                # Inserted content: ICH (or IRM) shifts the rest right
                # (TERM-139).
                var m = max(n_last_non_blank, o_last_non_blank)
                if n != 0:
                    while n > 0:
                        var wide = line_at(new_line, n + 1)
                        if not _is_wide_ph(wide):
                            break
                        n -= 1
                        o_last_cell -= 1
                elif (
                    n >= first_cell
                    and line_at(new_line, n) != None
                    and line_at(new_line, n).value().width > 1
                ):
                    var next = line_at(new_line, n + 1)
                    while _is_wide_ph(next):
                        n += 1
                        o_last_cell += 1
                        next = line_at(new_line, n + 1)

                self._move(n + 1, y)
                var ich_cost = 3 + n_last_cell - o_last_cell
                if (self.caps & CAP_ICH) != 0 and (
                    n_last_cell < n_last_non_blank or ich_cost > m - n
                ):
                    _ = self._put_range(y, n + 1, m)
                else:
                    self._insert_cells(y, n + 1, n_last_cell - o_last_cell)
            elif o_last_cell > n_last_cell:
                # Removed content: DCH when cheaper than repaint + EL0
                # (TERM-140).
                self._move(n + 1, y)
                var dch_cost = 3 + o_last_cell - n_last_cell
                if dch_cost > EL0_LEN + n_last_non_blank - (n + 1):
                    if self._put_range(y, n + 1, n_last_non_blank):
                        self._move(n_last_non_blank + 1, y)
                    self._clear_to_end(blank, False)
                else:
                    self._update_pen(blank)
                    self._delete_cells(o_last_cell - n_last_cell)

        # Update the model line with the new line.
        self._copy_model_line(y, first_cell)

    def _copy_model_line(mut self, y: Int, from_x: Int):
        """copy(oldLine[from:], newLine[from:]) as a raw element copy."""
        var old_len = len(self.curbuf.buffer.lines[y])
        var new_len = len(self.newbuf.buffer.lines[y])
        if from_x < old_len and from_x < new_len:
            var x = from_x
            while x < old_len:
                self.curbuf.buffer.lines[y][x] = self.newbuf.buffer.lines[y][x].copy()
                x += 1
        else:
            var x = 0
            while x < old_len and x < new_len:
                self.curbuf.buffer.lines[y][x] = self.newbuf.buffer.lines[y][x].copy()
                x += 1


def _not_local(cols: Int, fx: Int, fy: Int, tx: Int, ty: Int) -> Bool:
    """notLocal: a move worth a CUP (TERM-149)."""
    return (
        tx > LONG_DIST
        and tx < cols - 1 - LONG_DIST
        and abs(ty - fy) + abs(tx - fx) > LONG_DIST
    )
