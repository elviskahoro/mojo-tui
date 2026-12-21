"""tui.term.emulate — a small terminal emulator over the SeqParser.

For vhs (and tests): a fixed-size cell grid with per-cell SGR
foreground/background/attributes, cursor movement, scrolling regions,
insert/delete/erase operations, alternate screen, and saved cursor.
Colour encoding: -1 default, 0-15 palette index, 1000+n ANSI-256,
2000+0xRRGGBB truecolour. Wide (CJK) codepoints occupy one cell in
this port (width via tui.style.text is consulted only for tabs).
"""

from tui.term.seq import MISSING_PARAM, SeqParser, STATE_NORMAL, decode_sequence
from tui.style.text import width as cell_width

# Attribute bits.
comptime A_BOLD = 1
comptime A_FAINT = 2
comptime A_ITALIC = 4
comptime A_UNDERLINE = 8
comptime A_BLINK = 16
comptime A_REVERSE = 32
comptime A_DIM = 64  # conceal
comptime A_STRIKE = 128


struct Cell(Copyable, Movable):
    var ch: String  # one codepoint ("" = continuation/blank)
    var fg: Int
    var bg: Int
    var attrs: Int

    def __init__(out self):
        self.ch = " "
        self.fg = -1
        self.bg = -1
        self.attrs = 0

    def __init__(out self, ch: String, fg: Int, bg: Int, attrs: Int):
        self.ch = ch.copy()
        self.fg = fg
        self.bg = bg
        self.attrs = attrs

    def blank(self) -> Bool:
        return self.ch == " " or self.ch == ""


struct SavedCursor(Copyable, Movable):
    var x: Int
    var y: Int
    var fg: Int
    var bg: Int
    var attrs: Int
    var wrap_pending: Bool
    var origin: Bool

    def __init__(out self):
        self.x = 0
        self.y = 0
        self.fg = -1
        self.bg = -1
        self.attrs = 0
        self.wrap_pending = False
        self.origin = False


struct Screen(Copyable, Movable):
    var cols: Int
    var rows: Int
    var grid: List[Cell]  # row-major, cols*rows
    var alt_grid: List[Cell]
    var on_alt: Bool
    var cx: Int
    var cy: Int
    var cur_fg: Int
    var cur_bg: Int
    var cur_attrs: Int
    var wrap_pending: Bool
    var autowrap: Bool
    var insert_mode: Bool
    var cursor_visible: Bool
    var top: Int  # scroll region (inclusive rows)
    var bottom: Int
    var origin_mode: Bool
    var saved: SavedCursor
    var saved_alt: SavedCursor

    def __init__(out self, cols: Int, rows: Int):
        self.cols = max(cols, 1)
        self.rows = max(rows, 1)
        self.grid = List[Cell]()
        for _ in range(self.cols * self.rows):
            self.grid.append(Cell())
        self.alt_grid = List[Cell]()
        self.on_alt = False
        self.cx = 0
        self.cy = 0
        self.cur_fg = -1
        self.cur_bg = -1
        self.cur_attrs = 0
        self.wrap_pending = False
        self.autowrap = True
        self.insert_mode = False
        self.cursor_visible = True
        self.top = 0
        self.bottom = self.rows - 1
        self.origin_mode = False
        self.saved = SavedCursor()
        self.saved_alt = SavedCursor()

    def at(self, x: Int, y: Int) -> Cell:
        return self.grid[y * self.cols + x].copy()

    def line_text(self, y: Int) -> String:
        var out = String()
        for x in range(self.cols):
            out += self.grid[y * self.cols + x].ch
        return out^

    def _idx(self, x: Int, y: Int) -> Int:
        return y * self.cols + x

    def _clamp_cursor(mut self):
        self.cx = min(max(self.cx, 0), self.cols - 1)
        self.cy = min(max(self.cy, 0), self.rows - 1)

    def _scroll_up_region(mut self, n: Int):
        for _ in range(n):
            for y in range(self.top, self.bottom):
                for x in range(self.cols):
                    self.grid[self._idx(x, y)] = self.grid[self._idx(x, y + 1)].copy()
            for x in range(self.cols):
                self.grid[self._idx(x, self.bottom)] = Cell(" ", -1, self.cur_bg, 0)

    def _scroll_down_region(mut self, n: Int):
        for _ in range(n):
            for y in range(self.bottom, self.top, -1):
                for x in range(self.cols):
                    self.grid[self._idx(x, y)] = self.grid[self._idx(x, y - 1)].copy()
            for x in range(self.cols):
                self.grid[self._idx(x, self.top)] = Cell(" ", -1, self.cur_bg, 0)

    def _line_feed(mut self):
        if self.cy == self.bottom:
            self._scroll_up_region(1)
        elif self.cy < self.rows - 1:
            self.cy += 1

    def _put_char(mut self, ch: String):
        if self.wrap_pending:
            if self.autowrap:
                self.cx = 0
                self._line_feed()
            self.wrap_pending = False
        if self.insert_mode:
            for x in range(self.cols - 1, self.cx, -1):
                self.grid[self._idx(x, self.cy)] = self.grid[
                    self._idx(x - 1, self.cy)
                ].copy()
        self.grid[self._idx(self.cx, self.cy)] = Cell(
            ch, self.cur_fg, self.cur_bg, self.cur_attrs
        )
        if self.cx == self.cols - 1:
            self.wrap_pending = True
        else:
            self.cx += 1

    def _erase_cells(mut self, y: Int, x0: Int, x1: Int):
        for x in range(x0, x1 + 1):
            if x >= 0 and x < self.cols:
                self.grid[self._idx(x, y)] = Cell(" ", -1, self.cur_bg, 0)

    def _param(self, p: SeqParser, i: Int, default: Int) -> Int:
        if i >= p.params_len:
            return default
        var v = p.param_vals[i]
        return default if v == MISSING_PARAM else v

    def _sgr(mut self, mut p: SeqParser):
        self.cur_fg = -1
        self.cur_bg = -1
        self.cur_attrs = 0
        var i = 0
        while i < p.params_len:
            var v = p.param_vals[i]
            if v == MISSING_PARAM:
                v = 0
            if v == 0:
                self.cur_fg = -1
                self.cur_bg = -1
                self.cur_attrs = 0
            elif v == 1:
                self.cur_attrs |= A_BOLD
            elif v == 2:
                self.cur_attrs |= A_FAINT
            elif v == 3:
                self.cur_attrs |= A_ITALIC
            elif v == 4:
                self.cur_attrs |= A_UNDERLINE
            elif v == 5 or v == 6:
                self.cur_attrs |= A_BLINK
            elif v == 7:
                self.cur_attrs |= A_REVERSE
            elif v == 8:
                self.cur_attrs |= A_DIM
            elif v == 9:
                self.cur_attrs |= A_STRIKE
            elif v >= 30 and v <= 37:
                self.cur_fg = v - 30
            elif v == 39:
                self.cur_fg = -1
            elif v >= 40 and v <= 47:
                self.cur_bg = v - 40
            elif v == 49:
                self.cur_bg = -1
            elif v >= 90 and v <= 97:
                self.cur_fg = v - 90 + 8
            elif v >= 100 and v <= 107:
                self.cur_bg = v - 100 + 8
            elif v == 38 or v == 48 or v == 58:
                var mode = self._param(p, i + 1, 0)
                var consumed = 0
                var color = -1
                var j = i + 2
                if mode == 5:
                    color = 1000 + self._param(p, j, 0)
                    consumed = 2
                elif mode == 2:
                    var vals = List[Int]()
                    var k = j
                    while k < p.params_len and len(vals) < 3:
                        if p.param_vals[k] != MISSING_PARAM:
                            vals.append(p.param_vals[k])
                        k += 1
                    while len(vals) < 3:
                        vals.append(0)
                    color = 2000 + (vals[0] << 16) + (vals[1] << 8) + vals[2]
                    consumed = k - i - 1
                if v == 38:
                    self.cur_fg = color
                elif v == 48:
                    self.cur_bg = color
                i += consumed
            elif v == 22:
                self.cur_attrs &= ~(A_BOLD | A_FAINT)
            elif v == 23:
                self.cur_attrs &= ~A_ITALIC
            elif v == 24:
                self.cur_attrs &= ~A_UNDERLINE
            elif v == 25:
                self.cur_attrs &= ~A_BLINK
            elif v == 27:
                self.cur_attrs &= ~A_REVERSE
            elif v == 28:
                self.cur_attrs &= ~A_DIM
            elif v == 29:
                self.cur_attrs &= ~A_STRIKE
            i += 1

    def _csi(mut self, mut p: SeqParser):
        var f = p.final_b
        var n1 = self._param(p, 0, 1)
        if n1 <= 0:
            n1 = 1
        self.wrap_pending = False if f != 65 else self.wrap_pending
        if f == 65:  # up
            if p.prefix_b == 63:
                return
            self.cy = max(self.top, self.cy - n1)
        elif f == 66:
            self.cy = min(self.bottom, self.cy + n1)
        elif f == 67:
            self.cx = min(self.cols - 1, self.cx + n1)
        elif f == 68:
            self.cx = max(0, self.cx - n1)
        elif f == 69:
            self.cy = min(self.bottom, self.cy + n1)
            self.cx = 0
        elif f == 70:
            self.cy = max(self.top, self.cy - n1)
            self.cx = 0
        elif f == 71:  # CHA
            self.cx = min(self.cols - 1, n1 - 1)
        elif f == 72 or f == 102:  # HPA / HVP
            var row = self._param(p, 0, 1)
            var col = self._param(p, 1, 1)
            if self.origin_mode:
                self.cy = self.top + min(max(row - 1, 0), self.bottom - self.top)
            else:
                self.cy = max(row - 1, 0)
            self.cx = max(col - 1, 0)
            self._clamp_cursor()
        elif f == 100:  # VPA
            self.cy = max(n1 - 1, 0)
            self._clamp_cursor()
        elif f == 101:  # HPR = CHA
            self.cx = min(self.cols - 1, n1 - 1)
        elif f == 97:  # HPR (repeat prev char is 98; 97 = HPR in some)
            self.cx = min(self.cols - 1, self.cx + n1)
        elif f == 106:  # HVP
            pass
        elif f == 115:  # save cursor (SGR)
            self._save(0)
        elif f == 117:  # restore
            self._restore(0)
        elif f == 103:  # tab clear (ignore)
            pass
        elif f == 104 or f == 108:  # mode set/reset
            self._mode(p, f == 104)
        elif f == 109:  # SGR
            self._sgr(p)
        elif f == 74:  # ED
            var mode = self._param(p, 0, 0)
            if mode == 0:
                self._erase_cells(self.cy, self.cx, self.cols - 1)
                for y in range(self.cy + 1, self.rows):
                    self._erase_cells(y, 0, self.cols - 1)
            elif mode == 1:
                self._erase_cells(self.cy, 0, self.cx)
                for y in range(0, self.cy):
                    self._erase_cells(y, 0, self.cols - 1)
            else:
                for y in range(self.rows):
                    self._erase_cells(y, 0, self.cols - 1)
        elif f == 75:  # EL
            var mode2 = self._param(p, 0, 0)
            if mode2 == 0:
                self._erase_cells(self.cy, self.cx, self.cols - 1)
            elif mode2 == 1:
                self._erase_cells(self.cy, 0, self.cx)
            else:
                self._erase_cells(self.cy, 0, self.cols - 1)
        elif f == 88:  # ECH
            self._erase_cells(self.cy, self.cx, min(self.cols - 1, self.cx + n1 - 1))
        elif f == 64:  # ICH
            for _ in range(n1):
                for x in range(self.cx, self.cols - 1):
                    self.grid[self._idx(x, self.cy)] = self.grid[
                        self._idx(x + 1, self.cy)
                    ].copy()
                self.grid[self._idx(self.cols - 1, self.cy)] = Cell(
                    " ", -1, self.cur_bg, 0
                )
        elif f == 80:  # DCH
            for _ in range(n1):
                for x in range(self.cx, self.cols - 1):
                    self.grid[self._idx(x, self.cy)] = self.grid[
                        self._idx(x + 1, self.cy)
                    ].copy()
                self.grid[self._idx(self.cols - 1, self.cy)] = Cell(
                    " ", -1, self.cur_bg, 0
                )
        elif f == 76:  # IL
            if self.cy >= self.top and self.cy <= self.bottom:
                for _ in range(n1):
                    for y in range(self.bottom, self.cy, -1):
                        for x in range(self.cols):
                            self.grid[self._idx(x, y)] = self.grid[
                                self._idx(x, y - 1)
                            ].copy()
                    self._erase_cells(self.cy, 0, self.cols - 1)
        elif f == 77:  # DL
            if self.cy >= self.top and self.cy <= self.bottom:
                for _ in range(n1):
                    for y in range(self.cy, self.bottom):
                        for x in range(self.cols):
                            self.grid[self._idx(x, y)] = self.grid[
                                self._idx(x, y + 1)
                            ].copy()
                    self._erase_cells(self.bottom, 0, self.cols - 1)
        elif f == 83:  # SU
            self._scroll_up_region(n1)
        elif f == 84:  # SD
            self._scroll_down_region(n1)
        elif f == 114:  # DECSTBM
            var top = self._param(p, 0, 1)
            var bot = self._param(p, 1, self.rows)
            if top >= 1 and bot <= self.rows and top < bot:
                self.top = top - 1
                self.bottom = bot - 1
            self.cx = 0
            self.cy = self.top if self.origin_mode else 0
        self._clamp_cursor()

    def _save(mut self, which: Int):
        # which: 0 = saved, 1 = saved_alt (avoids self-aliasing).
        if which == 0:
            self.saved.x = self.cx
            self.saved.y = self.cy
            self.saved.fg = self.cur_fg
            self.saved.bg = self.cur_bg
            self.saved.attrs = self.cur_attrs
            self.saved.wrap_pending = self.wrap_pending
            self.saved.origin = self.origin_mode
        else:
            self.saved_alt.x = self.cx
            self.saved_alt.y = self.cy
            self.saved_alt.fg = self.cur_fg
            self.saved_alt.bg = self.cur_bg
            self.saved_alt.attrs = self.cur_attrs
            self.saved_alt.wrap_pending = self.wrap_pending
            self.saved_alt.origin = self.origin_mode

    def _restore(mut self, which: Int):
        var src = self.saved.copy() if which == 0 else self.saved_alt.copy()
        self.cx = src.x
        self.cy = src.y
        self.cur_fg = src.fg
        self.cur_bg = src.bg
        self.cur_attrs = src.attrs
        self.wrap_pending = src.wrap_pending
        self.origin_mode = src.origin
        self._clamp_cursor()

    def _mode(mut self, p: SeqParser, on: Bool):
        var i = 0
        while i < p.params_len:
            var m = p.param_vals[i]
            if p.prefix_b == 63:
                if m == 25:
                    self.cursor_visible = on
                elif m == 1049:
                    if on:
                        self._switch_alt(True)
                    else:
                        self._switch_alt(False)
                elif m == 47 or m == 1047:
                    self._switch_alt(on)
                elif m == 1048:
                    if on:
                        self._save(0)
                    else:
                        self._restore(0)
                elif m == 6:
                    self.origin_mode = on
                    self.cx = 0
                    self.cy = self.top if on else 0
                elif m == 7:
                    self.autowrap = on
            else:
                if m == 4:
                    self.insert_mode = on
                elif m == 20:
                    pass  # newline mode: LF implies CR (handled by shells)
            i += 1

    def _switch_alt(mut self, on: Bool):
        if on == self.on_alt:
            return
        var keep = self.grid.copy()
        if on:
            self.alt_grid = keep^
            self.grid = List[Cell]()
            for _ in range(self.cols * self.rows):
                self.grid.append(Cell(" ", -1, self.cur_bg, 0))
            self._save(1)
        else:
            var saved_grid = self.alt_grid.copy()
            self.alt_grid = keep^
            self.grid = saved_grid^
            self._restore(1)
        self.on_alt = on

    def _esc(mut self, final_b: Int):
        if final_b == 55:  # DECSC
            self._save(0)
        elif final_b == 56:  # DECRC
            self._restore(0)
        elif final_b == 68:  # IND
            self._line_feed()
        elif final_b == 69:  # NEL
            self.cx = 0
            self._line_feed()
        elif final_b == 77:  # RI
            if self.cy == self.top:
                self._scroll_down_region(1)
            elif self.cy > 0:
                self.cy -= 1
        elif final_b == 99:  # RIS full reset
            var cols = self.cols
            var rows = self.rows
            _ = self.__init__(cols, rows)
        self.wrap_pending = False

    def feed(mut self, data: List[UInt8]):
        """Feed raw terminal output into the grid."""
        var p = SeqParser()
        var state = STATE_NORMAL
        var pos = 0
        while pos < len(data):
            var res = decode_sequence(data, pos, state, p)
            var read = res[0]
            state = res[1]
            if read <= 0:
                break
            var seq = List[UInt8]()
            for i in range(pos, min(pos + read, len(data))):
                seq.append(data[i])
            pos += read
            if not res[2]:
                continue
            var b0 = Int(seq[0])
            if b0 == 0x1B and len(seq) >= 2:
                var b1 = Int(seq[1])
                if b1 == 91:
                    self._csi(p)
                elif b1 == 93 or b1 == 80 or b1 == 95 or b1 == 94 or b1 == 88:
                    pass  # OSC/DCS/APC/PM/SOS: no grid effect in this port
                else:
                    self._esc(p.final_b if p.final_b != 0 else b1)
                continue
            if b0 == 0x9B:
                self._csi(p)
                continue
            if b0 == 0x1B:
                continue
            if len(seq) == 1:
                if b0 == 10:
                    self._line_feed()
                    self.wrap_pending = False
                elif b0 == 13:
                    self.cx = 0
                    self.wrap_pending = False
                elif b0 == 8:
                    if self.cx > 0:
                        self.cx -= 1
                    self.wrap_pending = False
                elif b0 == 9:
                    self.wrap_pending = False
                    var nxt = ((self.cx // 8) + 1) * 8
                    self.cx = min(nxt, self.cols - 1)
                elif b0 < 0x20 or b0 == 0x7F or b0 == 0x9C:
                    pass
                else:
                    self._put_char(String(unsafe_from_utf8=Span[UInt8](seq)))
                continue
            # Multi-byte text: one codepoint per read from SeqParser.
            self._put_char(String(unsafe_from_utf8=Span[UInt8](seq)))

    def feed_text(mut self, s: String):
        var bs = List[UInt8]()
        for b in s.as_bytes():
            bs.append(b)
        self.feed(bs)
