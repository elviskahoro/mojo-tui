"""tui.term.screen: the inline slice of TerminalScreen that W1.10 owns
(00 §4.17, TERM-177: InsertAbove).

Port of the minimal surface of charmbracelet/ultraviolet `terminal_screen.go`
at the pinned commit a45b7c86333f9dfedb95f81064e80259b02937f0 that
InsertAbove lives in: construction (inline by default; a non-tty writer gets
no hard tabs or backspace), Resize, Display, Render (window cells copied
into the render buffer stepping by cell width, min 1), the hidden-cursor
inline Flush, and InsertAbove itself, which writes directly to the writer.

The rest of the screen surface — alt screen, visible-cursor moves and
wrapping, synchronized updates (mode 2026), Reset/Restore, full tab stops —
is §4.18 (TERM-178..TERM-190, task W1.11) and lands there, extending this
struct.

Mojo notes: Go's io.Writer is the `out` accumulator that `take_output`
drains (the renderer's writer side is its own `out`, moved into this one by
`flush`, exactly like upstream's separate screen buffer and writer).
"""

from tui.term.buffer import RenderBuffer
from tui.term.cell import Cell
from tui.term.color import PROFILE_TRUE_COLOR
from tui.term.renderer import (
    ERASE_LINE_RIGHT,
    TerminalRenderer,
    cursor_down,
    cursor_up,
    insert_line,
)
from tui.term.styled import StyledString
from tui.term.window import Window


def _repeat(s: String, n: Int) -> String:
    var out = String()
    var i = 0
    while i < n:
        out += s
        i += 1
    return out


struct TerminalScreen(Movable):
    """A terminal screen: a window, its render buffer and a renderer
    (upstream TerminalScreen), inline slice only (see module docstring)."""

    var win: Window
    var rbuf: RenderBuffer
    var rend: TerminalRenderer
    var out: String
    var alt_screen: Bool

    def __init__(
        out self, term: String = "xterm-256color", profile: Int = PROFILE_TRUE_COLOR
    ) raises:
        self.win = Window(0, 0)
        self.rbuf = RenderBuffer()
        self.rend = TerminalRenderer(term, profile)
        # Inline by default: not fullscreen, relative cursor (TERM-178's
        # default; the full mode surface is W1.11's).
        self.rend.set_fullscreen(False)
        self.rend.set_relative_cursor(True)
        # A non-tty writer: termios never offered hard tabs or backspace.
        self.rend.set_tab_stops(-1)
        self.rend.set_backspace(False)
        self.rend.set_map_newline(False)
        self.out = String()
        self.alt_screen = False

    # --- lifecycle -----------------------------------------------------------

    def resize(mut self, width: Int, height: Int) raises:
        """Resize: the window, the render buffer and the renderer (tab
        stops) all follow, and the next render fully erases (upstream
        TerminalScreen.Resize calls Erase)."""
        self.win.resize(width, height)
        self.rbuf.resize(width, height)
        self.rend.resize(width, height)
        self.rend.erase()

    # --- drawing and rendering -------------------------------------------------

    def display(mut self, d: Optional[StyledString]) raises:
        """Display: clear the window, draw `d` over its full bounds, render
        and flush. `None` re-renders only (TERM-184's shape; the full
        screen API is W1.11's)."""
        if d != None:
            self.win.clear()
            d.value().draw(self.win, self.win.bounds())
        self.render()
        self.flush()

    def render(mut self) raises:
        """Render: copy the window's non-zero cells into the render buffer
        stepping by cell width (min 1), then render and flush the renderer
        into the screen's writer side (TERM-183's shape)."""
        var y = 0
        while y < self.win.height():
            var x = 0
            while x < self.win.width():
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

    def flush(mut self) raises:
        """Flush: commit pending output to the writer. The cursor is hidden
        in this slice; in inline mode a cursor parked on the last column is
        moved to column 0 of the same row, queued in the renderer so it
        reaches the writer with the next render (upstream behavior)."""
        if not self.alt_screen:
            var p = self.rend.position()
            if p[0] >= self.win.width() - 1:
                self.rend.move_to(0, p[1])
        var o = self.rend.take_output()
        self.out += o

    def take_output(mut self) -> String:
        """Test/inspection helper: everything that reached the writer so
        far, then cleared."""
        var o = self.out
        self.out = String()
        return o

    # --- unmanaged insertion (TERM-177) ---------------------------------------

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

        # We need to scroll the screen up by the number of lines in the
        # queue, so first move to the last row of the screen.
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

        # Scroll the screen up by the offset to make room for the new lines.
        sb += _repeat("\n", offset)

        # Go to the top of the screen, insert new lines, and write the
        # queued strings. moveCursor (no position checks), not move.
        var up = offset + h - 1
        sb += cursor_up(up)
        sb += insert_line(offset)
        for line in lines:
            sb += String(line)
            sb += ERASE_LINE_RIGHT
            sb += "\r\n"

        self.rend.set_position(0, 0)
        # Direct write: bypasses the renderer's buffer entirely.
        self.out += sb
