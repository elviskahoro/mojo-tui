"""tui.bubbles.textarea: multi-line text input (spec 03 CMP-TA).

Upstream: charm.land/bubbles/v2 textarea/textarea.go, read for behaviour only.
This slice covers the buffer, soft-wrap line info, cursor movement, editing
and the normal view. Selection, placeholder view, dynamic height, memoization
(wrapping is recomputed), clipboard and prompt functions are not ported yet
(Mojo 1.2 cannot store callbacks in a struct).
"""

from std.collections import List, Optional

from tui.bubbles.cursor import BLINK, HIDE, Cursor
from tui.bubbles.key import Binding
from tui.bubbles.runeutil import Sanitizer
from tui.bubbles.textinput import runes_of
from tui.bubbles.viewport import Viewport
from tui.style import Style, color, width as cell_width
from tui.term.width import string_width

comptime MAX_LINES = 10000


def _is_space(r: String) -> Bool:
    if r.byte_length() == 1:
        var c = Int(r.unsafe_ptr()[unsafe_offset=0])
        return c == 0x20 or (c >= 0x09 and c <= 0x0D)
    return r == " " or r == "　" or r == " "


def _rw(r: String) -> Int:
    return string_width(r)


def _row_width(rs: List[String]) -> Int:
    var w = 0
    for r in rs:
        w += string_width(r)
    return w


def _spaces(n: Int) -> List[String]:
    var out = List[String]()
    for _ in range(n):
        out.append(" ")
    return out^


def _join(rs: List[String], a: Int, b: Int) -> String:
    var out = String()
    for i in range(a, b):
        out += rs[i]
    return out^


def wrap(runes: List[String], width: Int) -> List[List[String]]:
    """Upstream `wrap` (CMP-TA-018): word wrap with the trailing-space
    convention on every row."""
    var lines = List[List[String]]()
    lines.append(List[String]())
    var word = List[String]()
    var row = 0
    var spaces = 0
    for r in runes:
        if _is_space(r):
            spaces += 1
        else:
            word.append(r)
        if spaces > 0:
            if _row_width(lines[row]) + _row_width(word) + spaces > width:
                row += 1
                lines.append(List[String]())
                for w in word:
                    lines[row].append(w)
                for s in _spaces(spaces):
                    lines[row].append(s)
            else:
                for w in word:
                    lines[row].append(w)
                for s in _spaces(spaces):
                    lines[row].append(s)
            spaces = 0
            word = List[String]()
        else:
            var last_len = _rw(word[len(word) - 1])
            if _row_width(word) + last_len > width:
                if len(lines[row]) > 0:
                    row += 1
                    lines.append(List[String]())
                for w in word:
                    lines[row].append(w)
                word = List[String]()
    if _row_width(lines[row]) + _row_width(word) + spaces >= width:
        lines.append(List[String]())
        for w in word:
            lines[row + 1].append(w)
        spaces += 1
        for s in _spaces(spaces):
            lines[row + 1].append(s)
    else:
        for w in word:
            lines[row].append(w)
        spaces += 1
        for s in _spaces(spaces):
            lines[row].append(s)
    return lines^


@fieldwise_init
struct LineInfo(Copyable, Movable):
    var width: Int
    var char_width: Int
    var height: Int
    var start_column: Int
    var column_offset: Int
    var row_offset: Int
    var char_offset: Int


comptime PF_NONE: UInt8 = 0
comptime PF_FIXED: UInt8 = 1
comptime PF_FIRST_THEN_NUMBERED: UInt8 = 2
comptime PF_NUMBERED: UInt8 = 3
comptime PF_LIST: UInt8 = 4


struct PromptFunc(Copyable, Movable):
    """CMP-TA-009 as data (docs/decisions/w0-3-stored-callbacks.md): a fixed
    prompt, `first` on display line 0 and `<n><suffix>` on later lines,
    `<n><suffix>` on every line, or a per-line `lines` list (the last entry
    repeats past the end)."""

    var kind: UInt8
    var first: String
    var suffix: String
    var lines: List[String]

    def __init__(out self):
        self.kind = PF_NONE
        self.first = String()
        self.suffix = String()
        self.lines = List[String]()

    @staticmethod
    def fixed(prompt: String) -> Self:
        var f = Self()
        f.kind = PF_FIXED
        f.first = prompt
        return f^

    @staticmethod
    def numbered(suffix: String) -> Self:
        var f = Self()
        f.kind = PF_NUMBERED
        f.suffix = suffix
        return f^

    @staticmethod
    def per_line(var lines: List[String]) -> Self:
        var f = Self()
        f.kind = PF_LIST
        f.lines = lines^
        return f^

    def eval(self, display_line: Int) -> String:
        if self.kind == PF_FIXED:
            return self.first
        if self.kind == PF_FIRST_THEN_NUMBERED:
            if display_line == 0:
                return self.first
            return String(display_line) + self.suffix
        if self.kind == PF_NUMBERED:
            return String(display_line + 1) + self.suffix
        if self.kind == PF_LIST and len(self.lines) > 0:
            var i = display_line
            if i >= len(self.lines):
                i = len(self.lines) - 1
            return self.lines[i]
        return String()


struct NamedBinding(Copyable, Movable):
    """One `textarea.KeyMap` field: its Go field name and its binding."""

    var field: String
    var binding: Binding

    def __init__(out self, field: String, var binding: Binding):
        self.field = field
        self.binding = binding^


def _add(
    mut m: List[NamedBinding],
    field: String,
    keys: List[String],
    help_key: String,
    help_desc: String,
):
    m.append(NamedBinding(field, Binding(keys, help_key, help_desc)))


def default_key_map() -> List[NamedBinding]:
    """CMP-TA-002: textarea.DefaultKeyMap(), fields in declaration order."""
    var m = List[NamedBinding]()
    _add(m, "CharacterBackward", ["left", "ctrl+b"], "left", "character backward")
    _add(m, "CharacterForward", ["right", "ctrl+f"], "right", "character forward")
    _add(m, "DeleteAfterCursor", ["ctrl+k"], "ctrl+k", "delete after cursor")
    _add(m, "DeleteBeforeCursor", ["ctrl+u"], "ctrl+u", "delete before cursor")
    _add(
        m,
        "DeleteCharacterBackward",
        ["backspace", "ctrl+h"],
        "backspace",
        "delete character backward",
    )
    _add(
        m,
        "DeleteCharacterForward",
        ["delete", "ctrl+d"],
        "delete",
        "delete character forward",
    )
    _add(
        m,
        "DeleteWordBackward",
        ["alt+backspace", "ctrl+w", "ctrl+backspace"],
        "alt+backspace",
        "delete word backward",
    )
    _add(
        m,
        "DeleteWordForward",
        ["alt+delete", "alt+d", "ctrl+delete"],
        "alt+delete",
        "delete word forward",
    )
    _add(m, "InsertNewline", ["enter", "ctrl+m"], "enter", "insert newline")
    _add(m, "LineEnd", ["end", "ctrl+e"], "end", "line end")
    _add(m, "LineNext", ["down", "ctrl+n"], "down", "next line")
    _add(m, "LinePrevious", ["up", "ctrl+p"], "up", "previous line")
    _add(m, "LineStart", ["home", "ctrl+a"], "home", "line start")
    _add(m, "PageUp", ["pgup"], "pgup", "page up")
    _add(m, "PageDown", ["pgdown"], "pgdown", "page down")
    _add(m, "Paste", ["ctrl+v"], "ctrl+v", "paste")
    _add(
        m,
        "WordBackward",
        ["alt+left", "ctrl+left", "alt+b"],
        "alt+left",
        "word backward",
    )
    _add(
        m,
        "WordForward",
        ["alt+right", "ctrl+right", "alt+f"],
        "alt+right",
        "word forward",
    )
    _add(m, "InputBegin", ["alt+<", "ctrl+home"], "alt+<", "input begin")
    _add(m, "InputEnd", ["alt+>", "ctrl+end"], "alt+>", "input end")
    _add(m, "UppercaseWordForward", ["alt+u"], "alt+u", "uppercase word forward")
    _add(m, "LowercaseWordForward", ["alt+l"], "alt+l", "lowercase word forward")
    _add(m, "CapitalizeWordForward", ["alt+c"], "alt+c", "capitalize word forward")
    _add(
        m,
        "TransposeCharacterBackward",
        ["ctrl+t"],
        "ctrl+t",
        "transpose character backward",
    )
    _add(
        m,
        "SelectCharacterForward",
        ["shift+right"],
        "shift+right",
        "select character forward",
    )
    _add(
        m,
        "SelectCharacterBackward",
        ["shift+left"],
        "shift+left",
        "select character backward",
    )
    _add(
        m,
        "SelectWordForward",
        ["ctrl+shift+right", "alt+shift+right", "alt+shift+f"],
        "alt+shift+right",
        "select word forward",
    )
    _add(
        m,
        "SelectWordBackward",
        ["ctrl+shift+left", "alt+shift+left", "alt+shift+b"],
        "alt+shift+left",
        "select word backward",
    )
    _add(m, "SelectLineUp", ["shift+up"], "shift+up", "select line up")
    _add(m, "SelectLineDown", ["shift+down"], "shift+down", "select line down")
    _add(m, "SelectAll", ["ctrl+g"], "ctrl+g", "select all")
    _add(m, "CopySelection", ["ctrl+shift+c"], "ctrl+shift+c", "copy selection")
    return m^


struct TextAreaStyles(Copyable, Movable):
    """One textarea.StyleState (CMP-TA-003): Base, Text, LineNumber,
    CursorLineNumber, CursorLine, EndOfBuffer, Placeholder, Prompt, Selection.
    `TextArea.styles` is the focused state, `TextArea.blurred_styles` the
    blurred one. Defaults (CMP-TA-004) are the dark theme's; `blurred=True`
    gives the blurred defaults. The computed styles (inherit Base, inline)
    are built in `view_styled`."""

    var base: Style
    var text: Style
    var line_number: Style
    var cursor_line_number: Style
    var cursor_line: Style
    var end_of_buffer: Style
    var placeholder: Style
    var prompt: Style
    var selection: Style

    def __init__(out self, blurred: Bool = False) raises:
        self.base = Style()
        self.selection = Style().background(color("8"))
        self.end_of_buffer = Style().foreground(color("0"))
        self.placeholder = Style().foreground(color("240"))
        self.prompt = Style().foreground(color("7"))
        if blurred:
            self.text = Style().foreground(color("7"))
            self.line_number = Style().foreground(color("7"))
            self.cursor_line_number = Style().foreground(color("7"))
            self.cursor_line = Style().foreground(color("7"))
        else:
            self.text = Style()
            self.line_number = Style().foreground(color("7"))
            self.cursor_line_number = Style().foreground(color("240"))
            self.cursor_line = Style().background(color("0"))

    @no_inline
    def __deinit__(deinit self):
        pass

    @no_inline
    def __moveinit__(out self, deinit take: Self):
        self.base = take.base^
        self.text = take.text^
        self.line_number = take.line_number^
        self.cursor_line_number = take.cursor_line_number^
        self.cursor_line = take.cursor_line^
        self.end_of_buffer = take.end_of_buffer^
        self.placeholder = take.placeholder^
        self.prompt = take.prompt^
        self.selection = take.selection^

    @no_inline
    def __copyinit__(out self, existing: Self):
        self.base = existing.base.copy()
        self.text = existing.text.copy()
        self.line_number = existing.line_number.copy()
        self.cursor_line_number = existing.cursor_line_number.copy()
        self.cursor_line = existing.cursor_line.copy()
        self.end_of_buffer = existing.end_of_buffer.copy()
        self.placeholder = existing.placeholder.copy()
        self.prompt = existing.prompt.copy()
        self.selection = existing.selection.copy()


comptime TA_NONE: UInt8 = 0
comptime TA_READ_CLIPBOARD: UInt8 = 1
comptime TA_WRITE_CLIPBOARD: UInt8 = 2


struct TextAreaCmd(Copyable, Movable):
    """CMP-TA-043: a clipboard command as data. The glue maps it to
    `Cmd.read_clipboard()` or `Cmd.set_clipboard(text)` in `tui.tea`."""

    var kind: UInt8
    var text: String

    def __init__(out self):
        self.kind = TA_NONE
        self.text = String()

    def __init__(out self, kind: UInt8, text: String):
        self.kind = kind
        self.text = text


struct TextArea(Movable):
    var prompt: String
    var prompt_func: PromptFunc
    var show_line_numbers: Bool
    var end_of_buffer: String
    var char_limit: Int
    var max_height: Int
    var max_width: Int
    var err: String
    var _value: List[List[String]]
    var _row: Int
    var _col: Int
    var _last_char_offset: Int
    var _width: Int
    var _height: Int
    var _prompt_width: Int
    var _focus: Bool
    var _cursor: Cursor
    var viewport: Viewport
    var _san: Sanitizer
    var _virtual_cursor: Bool
    var placeholder: String
    var dynamic_height: Bool
    var min_height: Int
    var max_content_height: Int
    var styles: TextAreaStyles
    var blurred_styles: TextAreaStyles
    var _sel_active: Bool
    var _sel_anchor_row: Int
    var _sel_anchor_col: Int
    var _sel_head_row: Int
    var _sel_head_col: Int
    var _selecting: Bool

    def __init__(out self) raises:
        """CMP-TA-001."""
        self.prompt = "┃ "
        self.prompt_func = PromptFunc()
        self.show_line_numbers = True
        self.end_of_buffer = " "
        self.char_limit = 0
        self.max_height = 99
        self.max_width = 500
        self.err = String()
        self._value = List[List[String]]()
        self._value.append(List[String]())
        self._row = 0
        self._col = 0
        self._last_char_offset = 0
        self._width = 0
        self._height = 0
        self._prompt_width = 0
        self._focus = False
        self._cursor = Cursor()
        self.viewport = Viewport(0, 0)
        self._san = Sanitizer("\n", "    ")
        self._virtual_cursor = True
        self.placeholder = String()
        self.dynamic_height = False
        self.min_height = 1
        self.max_content_height = 0
        self.styles = TextAreaStyles()
        self.blurred_styles = TextAreaStyles(True)
        self._sel_active = False
        self._sel_anchor_row = 0
        self._sel_anchor_col = 0
        self._sel_head_row = 0
        self._sel_head_col = 0
        self._selecting = False
        self.set_height(6)
        self.set_width(40)

    @no_inline
    def __deinit__(deinit self):
        pass

    @no_inline
    def __moveinit__(out self, deinit take: Self):
        self.prompt = take.prompt^
        self.prompt_func = take.prompt_func^
        self.show_line_numbers = take.show_line_numbers^
        self.end_of_buffer = take.end_of_buffer^
        self.char_limit = take.char_limit^
        self.max_height = take.max_height^
        self.max_width = take.max_width^
        self.err = take.err^
        self._value = take._value^
        self._row = take._row^
        self._col = take._col^
        self._last_char_offset = take._last_char_offset^
        self._width = take._width^
        self._height = take._height^
        self._prompt_width = take._prompt_width^
        self._focus = take._focus^
        self._cursor = take._cursor^
        self.viewport = take.viewport^
        self._san = take._san^
        self._virtual_cursor = take._virtual_cursor^
        self.placeholder = take.placeholder^
        self.dynamic_height = take.dynamic_height^
        self.min_height = take.min_height^
        self.max_content_height = take.max_content_height^
        self.styles = take.styles^
        self.blurred_styles = take.blurred_styles^
        self._sel_active = take._sel_active^
        self._sel_anchor_row = take._sel_anchor_row^
        self._sel_anchor_col = take._sel_anchor_col^
        self._sel_head_row = take._sel_head_row^
        self._sel_head_col = take._sel_head_col^
        self._selecting = take._selecting^

    # -- sizing (CMP-TA-006, CMP-TA-007) -------------------------------------------

    def _digits(self, n: Int) -> Int:
        return String(n).byte_length()

    def _recalc_height(mut self):
        """CMP-TA-053: grow/shrink to the visual line count within
        [min_height, max_height]; never leave the viewport past the end."""
        if not self.dynamic_height:
            return
        var total = self._total_visual_lines()
        var h = total
        var lo = self.min_height if self.min_height > 1 else 1
        if h < lo:
            h = lo
        if self.max_height > 0 and h > self.max_height:
            h = self.max_height
        if h != self._height:
            self.set_height(h)
        var max_off = total - h
        if max_off < 0:
            max_off = 0
        if self.viewport.y_offset > max_off:
            self.viewport.set_y_offset(max_off)
        self._reposition()

    def _content_limit_reached(self) -> Bool:
        """CMP-TA-037."""
        if self.max_content_height > 0:
            return self._total_visual_lines() >= self.max_content_height
        return self.max_height > 0 and len(self._value) >= self.max_height

    def set_width(mut self, w: Int):
        if self.prompt_func.kind == PF_NONE:
            self._prompt_width = cell_width(self.prompt)
        var reserved_outer = self._active().base.get_horizontal_frame_size()
        var reserved_inner = self._prompt_width
        if self.show_line_numbers:
            reserved_inner += self._digits(self.max_height) + 2
        var min_width = reserved_inner + reserved_outer + 1
        var input_width = w
        if input_width < min_width:
            input_width = min_width
        if self.max_width > 0:
            var cap = self.max_width if self.max_width > min_width else min_width
            if input_width > cap:
                input_width = cap
        self.viewport.set_width(input_width - reserved_outer)
        self._width = input_width - reserved_outer - reserved_inner
        self._recalc_height()

    def set_prompt_func(mut self, prompt_width: Int, var f: PromptFunc):
        """CMP-TA-009: takes effect on the next `set_width`."""
        self.prompt_func = f^
        self._prompt_width = prompt_width

    def _prompt_view(self, display_line: Int) -> String:
        if self.prompt_func.kind == PF_NONE:
            return self.prompt
        var p = self.prompt_func.eval(display_line)
        var w = cell_width(p)
        while w < self._prompt_width:
            p = " " + p.copy()
            w += 1
        return p

    def set_height(mut self, h: Int):
        var x = h if h > 1 else 1
        if self.max_height > 0 and x > self.max_height:
            x = self.max_height
        self._height = x
        self.viewport.set_height(x)

    # -- getters (CMP-TA-016) --------------------------------------------------------

    def value(self) -> String:
        var parts = List[String]()
        for line in self._value:
            parts.append(_join(line, 0, len(line)))
        return "\n".join(parts)

    def line_count(self) -> Int:
        return len(self._value)

    def line(self) -> Int:
        return self._row

    def column(self) -> Int:
        return self._col

    def width(self) -> Int:
        return self._width

    def height(self) -> Int:
        return self._height

    def focused(self) -> Bool:
        return self._focus

    def length(self) -> Int:
        """CMP-TA-012: summed cell widths plus line breaks."""
        var n = 0
        for line in self._value:
            n += _row_width(line)
        return n + len(self._value) - 1

    def set_cursor_mode(mut self, mode: Int):
        """CMP-TA cursor mode (BLINK/STATIC/HIDE from tui.bubbles.cursor):
        delegates to the cursor model; out-of-range modes are ignored."""
        _ = self._cursor.set_mode(mode)

    def focus(mut self):
        self._focus = True
        _ = self._cursor.focus()

    def blur(mut self):
        self._focus = False
        self._cursor.blur()

    def reset(mut self):
        """CMP-TA-017."""
        self._value = List[List[String]]()
        self._value.append(List[String]())
        self._col = 0
        self._row = 0
        self._last_char_offset = 0
        self.viewport.set_y_offset(0)

    # -- insertion (CMP-TA-010 .. CMP-TA-015) -------------------------------------------

    def set_value(mut self, s: String):
        self.reset()
        self.insert_string(s)

    def insert_rune(mut self, r: String):
        self.insert_string(r)

    def _insert_unchecked(mut self, s: String):
        var runes = runes_of(self._san.sanitize(s))
        if self.char_limit > 0:
            var avail = self.char_limit - self.length()
            if avail <= 0:
                return
            if avail < len(runes):
                var cut = List[String]()
                for i in range(avail):
                    cut.append(runes[i])
                runes = cut^
        var lines = List[List[String]]()
        var cur = List[String]()
        for r in runes:
            if r == "\n":
                lines.append(cur^)
                cur = List[String]()
            else:
                cur.append(r)
        lines.append(cur^)
        if MAX_LINES > 0 and len(self._value) + len(lines) - 1 > MAX_LINES:
            var allowed = MAX_LINES - len(self._value) + 1
            if allowed < 0:
                allowed = 0
            var cut = List[List[String]]()
            for i in range(allowed):
                cut.append(lines[i].copy())
            lines = cut^
        if len(lines) == 0:
            return
        var tail = List[String]()
        for i in range(self._col, len(self._value[self._row])):
            tail.append(self._value[self._row][i])
        var head = List[String]()
        for i in range(self._col):
            head.append(self._value[self._row][i])
        for r in lines[0]:
            head.append(r)
        self._col += len(lines[0])
        var extra = len(lines) - 1
        if extra > 0:
            var out = List[List[String]]()
            for i in range(self._row):
                out.append(self._value[i].copy())
            out.append(head^)
            for i in range(1, len(lines)):
                out.append(lines[i].copy())
            var last = len(out) - 1
            for r in tail:
                out[last].append(r)
            for i in range(self._row + 1, len(self._value)):
                out.append(self._value[i].copy())
            self._value = out^
            self._row += extra
            self._col = len(lines[len(lines) - 1])
        else:
            for r in tail:
                head.append(r)
            self._value[self._row] = head^
        self.set_cursor_column(self._col)

    def insert_string(mut self, s: String):
        """CMP-TA-014: with `max_content_height`, drop trailing inserted
        lines while the insertion would exceed the visual-line budget; if even
        the first line does not fit, insert nothing."""
        if self.max_content_height <= 0:
            self._insert_unchecked(s)
            self._recalc_height()
            return
        var runes = runes_of(self._san.sanitize(s))
        var parts = List[String]()
        var cur = String()
        for r in runes:
            if r == "\n":
                parts.append(cur)
                cur = String()
            else:
                cur += r
        parts.append(cur)
        var remaining = self.max_content_height - self._total_visual_lines()
        var keep = len(parts)
        var need = 0
        for p in parts:
            need += len(wrap(runes_of(p), self._width))
        while keep > 0 and need > remaining:
            keep -= 1
            need -= len(wrap(runes_of(parts[keep]), self._width))
        if keep > 0:
            self._insert_unchecked("\n".join(self._take(parts, keep)))
        self._recalc_height()

    def _take(self, parts: List[String], n: Int) -> List[String]:
        var out = List[String]()
        for i in range(n):
            out.append(parts[i])
        return out^

    def paste(mut self, s: String):
        """CMP-TA-043 (text part): replace the selection, then insert."""
        _ = self.delete_selection()
        self.insert_string(s)

    # -- line info (CMP-TA-020, CMP-TA-021) -----------------------------------------------

    def line_info(self) -> LineInfo:
        var grid = wrap(self._value[self._row], self._width)
        var counter = 0
        for i in range(len(grid)):
            var ln = len(grid[i])
            if counter + ln == self._col and i + 1 < len(grid):
                return LineInfo(
                    len(grid[i + 1]),
                    _row_width(grid[i]),
                    len(grid),
                    self._col,
                    0,
                    i + 1,
                    0,
                )
            if counter + ln >= self._col:
                var upto = self._col - counter
                if upto < 0:
                    upto = 0
                var cw = 0
                for k in range(upto):
                    cw += _rw(grid[i][k])
                return LineInfo(
                    ln,
                    _row_width(grid[i]),
                    len(grid),
                    counter,
                    self._col - counter,
                    i,
                    cw,
                )
            counter += ln
        return LineInfo(0, 0, 0, 0, 0, 0, 0)

    def _cursor_line_number(self) -> Int:
        var n = 0
        for i in range(self._row):
            n += len(wrap(self._value[i], self._width))
        return n + self.line_info().row_offset

    def _total_visual_lines(self) -> Int:
        var n = 0
        for i in range(len(self._value)):
            n += len(wrap(self._value[i], self._width))
        return n

    # -- cursor movement (CMP-TA-023 .. CMP-TA-028) -----------------------------------------

    def set_cursor_column(mut self, c: Int):
        var n = len(self._value[self._row])
        self._col = 0 if c < 0 else (n if c > n else c)
        self._last_char_offset = 0

    def cursor_start(mut self):
        self.set_cursor_column(0)

    def cursor_end(mut self):
        self.set_cursor_column(len(self._value[self._row]))

    def move_to_begin(mut self):
        self._row = 0
        self.set_cursor_column(0)
        self._reposition()

    def move_to_end(mut self):
        self._row = len(self._value) - 1
        self.set_cursor_column(len(self._value[self._row]))
        self._reposition()

    def character_right(mut self):
        if self._col < len(self._value[self._row]):
            self.set_cursor_column(self._col + 1)
        elif self._row < len(self._value) - 1:
            self._row += 1
            self.cursor_start()

    def character_left(mut self, inside_line: Bool):
        if self._col == 0 and self._row != 0:
            self._row -= 1
            self.cursor_end()
            if not inside_line:
                return
        if self._col > 0:
            self.set_cursor_column(self._col - 1)

    def word_left(mut self):
        while True:
            self.character_left(True)
            if self._col == 0 and self._row == 0:
                break
            if self._col < len(self._value[self._row]) and not _is_space(
                self._value[self._row][self._col]
            ):
                break
        while self._col > 0:
            if _is_space(self._value[self._row][self._col - 1]):
                break
            self.set_cursor_column(self._col - 1)

    def _do_word_right(mut self, mode: Int):
        """mode 0: move; 1: upper; 2: lower; 3: capitalize."""
        while self._col >= len(self._value[self._row]) or _is_space(
            self._value[self._row][self._col]
        ):
            if self._row == len(self._value) - 1 and self._col == len(
                self._value[self._row]
            ):
                break
            self.character_right()
        var idx = 0
        while self._col < len(self._value[self._row]):
            if _is_space(self._value[self._row][self._col]):
                break
            var r = self._value[self._row][self._col]
            if mode == 1:
                self._value[self._row][self._col] = r.upper()
            elif mode == 2:
                self._value[self._row][self._col] = r.lower()
            elif mode == 3 and idx == 0:
                self._value[self._row][self._col] = r.upper()
            self.set_cursor_column(self._col + 1)
            idx += 1

    def word_right(mut self):
        self._do_word_right(0)

    def cursor_down(mut self):
        var li = self.line_info()
        var char_offset = li.char_offset
        if self._last_char_offset > char_offset:
            char_offset = self._last_char_offset
        self._last_char_offset = char_offset
        if li.row_offset + 1 >= li.height and self._row < len(self._value) - 1:
            self._row += 1
            self._col = 0
        else:
            var c = li.start_column + li.width + 2
            var limit = len(self._value[self._row]) - 1
            self._col = c if c < limit else limit
        var nli = self.line_info()
        self._col = nli.start_column
        if nli.width <= 0:
            return
        var offset = 0
        while offset < char_offset:
            if (
                self._row >= len(self._value)
                or self._col >= len(self._value[self._row])
                or offset >= nli.char_width - 1
            ):
                break
            offset += _rw(self._value[self._row][self._col])
            self._col += 1

    def cursor_up(mut self):
        var li = self.line_info()
        var char_offset = li.char_offset
        if self._last_char_offset > char_offset:
            char_offset = self._last_char_offset
        self._last_char_offset = char_offset
        if li.row_offset <= 0 and self._row > 0:
            self._row -= 1
            self._col = len(self._value[self._row])
        else:
            self._col = li.start_column - 2
        var nli = self.line_info()
        self._col = nli.start_column
        if nli.width <= 0:
            return
        var offset = 0
        while offset < char_offset:
            if self._col >= len(self._value[self._row]) or offset >= nli.char_width - 1:
                break
            offset += _rw(self._value[self._row][self._col])
            self._col += 1

    def _cursor_line_relative(mut self, delta: Int):
        """setCursorLineRelative: move `delta` visual rows (CMP-TA-029)."""
        if delta == 0:
            return
        var li = self.line_info()
        var char_offset = li.char_offset
        if self._last_char_offset > char_offset:
            char_offset = self._last_char_offset
        self._last_char_offset = char_offset
        for _ in range(delta if delta > 0 else -delta):
            if delta > 0:
                if li.row_offset + 1 >= li.height and self._row < len(self._value) - 1:
                    self._row += 1
                    self._col = 0
                else:
                    var c = li.start_column + li.width + 2
                    var limit = len(self._value[self._row]) - 1
                    self._col = c if c < limit else limit
            else:
                if li.row_offset <= 0 and self._row > 0:
                    self._row -= 1
                    self._col = len(self._value[self._row])
                else:
                    self._col = li.start_column - 2
            li = self.line_info()
        var nli = self.line_info()
        self._col = nli.start_column
        if nli.width <= 0:
            return
        var offset = 0
        while offset < char_offset:
            if self._col >= len(self._value[self._row]) or offset >= nli.char_width - 1:
                break
            offset += _rw(self._value[self._row][self._col])
            self._col += 1

    def page_up(mut self):
        """CMP-TA-029: snap to the top visible row, else move up a page."""
        var offset = self.viewport.y_offset - self._cursor_line_number()
        if offset < 0:
            self._cursor_line_relative(offset)
            return
        self._cursor_line_relative(-self._height)

    def page_down(mut self):
        """CMP-TA-029: snap to the last visible row, else move down a page."""
        var offset = self._cursor_line_number() - self.viewport.y_offset
        if offset < self._height - 1:
            self._cursor_line_relative(self._height - 1 - offset)
            return
        self._cursor_line_relative(self._height)

    # -- editing (CMP-TA-031 .. CMP-TA-039) --------------------------------------------------

    def _merge_below(mut self, row: Int):
        if row >= len(self._value) - 1:
            return
        var below = self._value[row + 1].copy()
        for r in below:
            self._value[row].append(r)
        var out = List[List[String]]()
        for i in range(len(self._value)):
            if i != row + 1:
                out.append(self._value[i].copy())
        self._value = out^

    def _merge_above(mut self, row: Int):
        if row <= 0:
            return
        self._col = len(self._value[row - 1])
        self._row = row - 1
        var cur_row = self._value[row].copy()
        for r in cur_row:
            self._value[row - 1].append(r)
        var out = List[List[String]]()
        for i in range(len(self._value)):
            if i != row:
                out.append(self._value[i].copy())
        self._value = out^

    def delete_after_cursor(mut self):
        if self._col >= len(self._value[self._row]):
            self._merge_below(self._row)
            return
        var kept = List[String]()
        for i in range(self._col):
            kept.append(self._value[self._row][i])
        self._value[self._row] = kept^
        self.set_cursor_column(len(self._value[self._row]))

    def delete_before_cursor(mut self):
        if self._col <= 0:
            self._merge_above(self._row)
            return
        var kept = List[String]()
        for i in range(self._col, len(self._value[self._row])):
            kept.append(self._value[self._row][i])
        self._value[self._row] = kept^
        self.set_cursor_column(0)

    def delete_character_backward(mut self):
        if self._col <= 0:
            self._merge_above(self._row)
            return
        if len(self._value[self._row]) > 0:
            var out = List[String]()
            for i in range(len(self._value[self._row])):
                if i != self._col - 1:
                    out.append(self._value[self._row][i])
            self._value[self._row] = out^
            if self._col > 0:
                self.set_cursor_column(self._col - 1)

    def delete_character_forward(mut self):
        if len(self._value[self._row]) > 0 and self._col < len(self._value[self._row]):
            var out = List[String]()
            for i in range(len(self._value[self._row])):
                if i != self._col:
                    out.append(self._value[self._row][i])
            self._value[self._row] = out^
        if self._col >= len(self._value[self._row]):
            self._merge_below(self._row)

    def delete_word_backward(mut self):
        if self._col <= 0:
            self._merge_above(self._row)
            return
        if len(self._value[self._row]) > 0:
            var old = self._col
            self.set_cursor_column(self._col - 1)
            while _is_space(self._value[self._row][self._col]):
                if self._col <= 0:
                    break
                self.set_cursor_column(self._col - 1)
            while self._col > 0:
                if not _is_space(self._value[self._row][self._col - 1]):
                    self.set_cursor_column(self._col - 1)
                else:
                    break
            var out = List[String]()
            var n = len(self._value[self._row])
            if old > n:
                old = n
            for i in range(self._col):
                out.append(self._value[self._row][i])
            for i in range(old, n):
                out.append(self._value[self._row][i])
            self._value[self._row] = out^

    def delete_word_forward(mut self):
        if self._col >= len(self._value[self._row]) or len(self._value[self._row]) == 0:
            self._merge_below(self._row)
            return
        var old = self._col
        self.set_cursor_column(self._col + 1)
        while _is_space(self._value[self._row][self._col - 1]):
            if self._col < len(self._value[self._row]):
                self.set_cursor_column(self._col + 1)
            else:
                break
        while self._col < len(self._value[self._row]):
            if not _is_space(self._value[self._row][self._col]):
                self.set_cursor_column(self._col + 1)
            else:
                break
        var out = List[String]()
        for i in range(old):
            out.append(self._value[self._row][i])
        if self._col <= len(self._value[self._row]):
            for i in range(self._col, len(self._value[self._row])):
                out.append(self._value[self._row][i])
        self._value[self._row] = out^
        self.set_cursor_column(old)

    def insert_newline(mut self):
        if self._content_limit_reached():
            return
        var head = List[String]()
        var tail = List[String]()
        for i in range(len(self._value[self._row])):
            if i < self._col:
                head.append(self._value[self._row][i])
            else:
                tail.append(self._value[self._row][i])
        var out = List[List[String]]()
        for i in range(self._row):
            out.append(self._value[i].copy())
        out.append(head^)
        out.append(tail^)
        for i in range(self._row + 1, len(self._value)):
            out.append(self._value[i].copy())
        self._value = out^
        self._col = 0
        self._row += 1

    def transpose_left(mut self):
        var n = len(self._value[self._row])
        if self._col == 0 or n < 2:
            return
        if self._col >= n:
            self.set_cursor_column(n - 1)
        var tmp = self._value[self._row][self._col - 1]
        self._value[self._row][self._col - 1] = self._value[self._row][self._col]
        self._value[self._row][self._col] = tmp
        self.set_cursor_column(self._col + 1)

    def word(self) -> String:
        """CMP-TA-039: the whitespace-delimited word containing the rune
        before the cursor."""
        var line = self._value[self._row]
        var col = self._col - 1
        if col < 0:
            return String()
        if col >= len(line):
            col = len(line) - 1
        if col < 0 or _is_space(line[col]):
            return String()
        var start = col
        while start > 0 and not _is_space(line[start - 1]):
            start -= 1
        var end = col
        while end < len(line) - 1 and not _is_space(line[end + 1]):
            end += 1
        return _join(line, start, end + 1)

    # -- selection (CMP-TA-055 .. CMP-TA-059) ---------------------------------------------------

    def has_selection(self) -> Bool:
        return self._sel_active and (
            self._sel_anchor_row != self._sel_head_row
            or self._sel_anchor_col != self._sel_head_col
        )

    def clear_selection(mut self):
        self._sel_active = False
        self._selecting = False
        self._sel_anchor_row = 0
        self._sel_anchor_col = 0
        self._sel_head_row = 0
        self._sel_head_col = 0

    def _ordered(self) -> Tuple[Int, Int, Int, Int]:
        var ar = self._sel_anchor_row
        var ac = self._sel_anchor_col
        var hr = self._sel_head_row
        var hc = self._sel_head_col
        if hr < ar or (hr == ar and hc < ac):
            return Tuple(hr, hc, ar, ac)
        return Tuple(ar, ac, hr, hc)

    def selected_text(self) -> String:
        if not self.has_selection():
            return String()
        var r = self._ordered()
        var parts = List[String]()
        for row in range(r[0], r[2] + 1):
            var a = r[1] if row == r[0] else 0
            var b = r[3] if row == r[2] else len(self._value[row])
            parts.append(_join(self._value[row], a, b))
        return "\n".join(parts)

    def select_all(mut self):
        self._sel_active = True
        self._sel_anchor_row = 0
        self._sel_anchor_col = 0
        self._sel_head_row = len(self._value) - 1
        self._sel_head_col = len(self._value[self._sel_head_row])

    def copy_selection(self) -> Optional[String]:
        """CMP-TA-060: None without a selection, else the text the glue must
        write to the clipboard (OSC 52 via `tui.tea`)."""
        if not self.has_selection():
            return None
        return Optional[String](self.selected_text())

    # -- mouse selection API (CMP-TA-061) ---------------------------------------------------------

    def _gutter_width(self) -> Int:
        var w = self._prompt_width
        if self.show_line_numbers:
            w += self._digits(self.max_height) + 2
        return w

    def position_at(self, x: Int, y: Int) -> Tuple[Int, Int]:
        """(row, col) for textarea-relative cell (x, y): the gutter is
        subtracted, the viewport offset added, and out-of-range points clamp
        to the buffer start/end or the end of the line."""
        var target = y + self.viewport.y_offset
        var last = len(self._value) - 1
        if target < 0:
            return Tuple(0, 0)
        var content_x = x - self._gutter_width()
        if content_x < 0:
            content_x = 0
        var display = 0
        for row in range(len(self._value)):
            var wrapped = wrap(self._value[row], self._width)
            if len(wrapped) == 0:
                wrapped.append(List[String]())
            var base = 0
            for w in range(len(wrapped)):
                if display == target:
                    var idx = len(wrapped[w])
                    var acc = 0
                    for i in range(len(wrapped[w])):
                        var rw = _rw(wrapped[w][i])
                        if acc + rw > content_x:
                            idx = i
                            break
                        acc += rw
                    var col = base + idx
                    if col > len(self._value[row]):
                        col = len(self._value[row])
                    return Tuple(row, col)
                base += len(wrapped[w])
                display += 1
        return Tuple(last, len(self._value[last]))

    def begin_selection(mut self, x: Int, y: Int):
        var p = self.position_at(x, y)
        self._sel_active = True
        self._sel_anchor_row = p[0]
        self._sel_anchor_col = p[1]
        self._sel_head_row = p[0]
        self._sel_head_col = p[1]
        self._selecting = True
        self._row = p[0]
        self._col = p[1]

    def extend_selection(mut self, x: Int, y: Int):
        """No-op unless `begin_selection` started a drag."""
        if not self._selecting:
            return
        var p = self.position_at(x, y)
        self._sel_head_row = p[0]
        self._sel_head_col = p[1]
        self._sel_active = True
        self._row = p[0]
        self._col = p[1]

    def end_selection(mut self):
        """Keeps the range; a click without a drag (anchor == head) clears."""
        self._selecting = False
        if (
            self._sel_anchor_row == self._sel_head_row
            and self._sel_anchor_col == self._sel_head_col
        ):
            self.clear_selection()

    def delete_selection(mut self) -> Bool:
        """CMP-TA-059: remove the range, cursor to its start."""
        if not self.has_selection():
            return False
        var r = self._ordered()
        var head = List[String]()
        for i in range(r[1]):
            head.append(self._value[r[0]][i])
        for i in range(r[3], len(self._value[r[2]])):
            head.append(self._value[r[2]][i])
        var out = List[List[String]]()
        for i in range(r[0]):
            out.append(self._value[i].copy())
        out.append(head^)
        for i in range(r[2] + 1, len(self._value)):
            out.append(self._value[i].copy())
        self._value = out^
        self._row = r[0]
        self.clear_selection()
        self.set_cursor_column(r[1])
        return True

    def _select_move(mut self, kind: Int):
        if not self._sel_active:
            self._sel_active = True
            self._sel_anchor_row = self._row
            self._sel_anchor_col = self._col
        if kind == 0:
            self.character_right()
        elif kind == 1:
            self.character_left(False)
        elif kind == 2:
            self.word_right()
        elif kind == 3:
            self.word_left()
        elif kind == 4:
            self.cursor_up()
        else:
            self.cursor_down()
        self._sel_head_row = self._row
        self._sel_head_col = self._col

    # -- input (CMP-TA-002, CMP-TA-041) ----------------------------------------------------------

    def update_key(mut self, key: String, text: String = ""):
        if not self._focus:
            return
        if key == "shift+right":
            self._select_move(0)
            return
        if key == "shift+left":
            self._select_move(1)
            return
        if (
            key == "ctrl+shift+right"
            or key == "alt+shift+right"
            or key == "alt+shift+f"
        ):
            self._select_move(2)
            return
        if key == "ctrl+shift+left" or key == "alt+shift+left" or key == "alt+shift+b":
            self._select_move(3)
            return
        if key == "shift+up":
            self._select_move(4)
            return
        if key == "shift+down":
            self._select_move(5)
            return
        if key == "ctrl+g":
            self.select_all()
            return
        if key == "ctrl+shift+c":
            return  # CMP-TA-043: the copy command comes from `update_key_cmd`
        if key == "ctrl+v":
            # CMP-TA-043: delete the selection; the glue reads the clipboard
            # and feeds the text back through `paste`.
            _ = self.delete_selection()
            self._recalc_height()
            return
        var deleting = (
            key == "ctrl+k"
            or key == "ctrl+u"
            or key == "backspace"
            or key == "ctrl+h"
            or key == "delete"
            or key == "ctrl+d"
            or key == "alt+backspace"
            or key == "ctrl+w"
            or key == "ctrl+backspace"
            or key == "alt+delete"
            or key == "alt+d"
            or key == "ctrl+delete"
        )
        var moving = (
            key == "end"
            or key == "ctrl+e"
            or key == "home"
            or key == "ctrl+a"
            or key == "right"
            or key == "ctrl+f"
            or key == "left"
            or key == "ctrl+b"
            or key == "alt+right"
            or key == "ctrl+right"
            or key == "alt+f"
            or key == "alt+left"
            or key == "ctrl+left"
            or key == "alt+b"
            or key == "down"
            or key == "ctrl+n"
            or key == "up"
            or key == "ctrl+p"
            or key == "alt+<"
            or key == "ctrl+home"
            or key == "alt+>"
            or key == "ctrl+end"
            or key == "pgup"
            or key == "pgdown"
        )
        if deleting and self.delete_selection():
            self._recalc_height()
            return
        if moving:
            self.clear_selection()
        if key == "enter" or key == "ctrl+m":
            _ = self.delete_selection()
        elif text != "" and not deleting and not moving:
            _ = self.delete_selection()
        if key == "ctrl+k":
            self.delete_after_cursor()
        elif key == "ctrl+u":
            self.delete_before_cursor()
        elif key == "backspace" or key == "ctrl+h":
            self.delete_character_backward()
        elif key == "delete" or key == "ctrl+d":
            self.delete_character_forward()
        elif key == "alt+backspace" or key == "ctrl+w" or key == "ctrl+backspace":
            self.delete_word_backward()
        elif key == "alt+delete" or key == "alt+d" or key == "ctrl+delete":
            self.delete_word_forward()
        elif key == "enter" or key == "ctrl+m":
            self.insert_newline()
        elif key == "end" or key == "ctrl+e":
            self.cursor_end()
        elif key == "home" or key == "ctrl+a":
            self.cursor_start()
        elif key == "right" or key == "ctrl+f":
            self.character_right()
        elif key == "left" or key == "ctrl+b":
            self.character_left(False)
        elif key == "alt+right" or key == "ctrl+right" or key == "alt+f":
            self.word_right()
        elif key == "alt+left" or key == "ctrl+left" or key == "alt+b":
            self.word_left()
        elif key == "down" or key == "ctrl+n":
            self.cursor_down()
        elif key == "up" or key == "ctrl+p":
            self.cursor_up()
        elif key == "alt+<" or key == "ctrl+home":
            self.move_to_begin()
        elif key == "alt+>" or key == "ctrl+end":
            self.move_to_end()
        elif key == "pgup":
            self.page_up()
        elif key == "pgdown":
            self.page_down()
        elif key == "alt+c":
            self._do_word_right(3)
        elif key == "alt+l":
            self._do_word_right(2)
        elif key == "alt+u":
            self._do_word_right(1)
        elif key == "ctrl+t":
            self.transpose_left()
        elif text != "":
            self.insert_string(text)
        self._recalc_height()
        try:  # CMP-TA-044: rebuild the viewport content, then reposition
            self.sync()
        except:
            pass

    def update_key_cmd(mut self, key: String, text: String = "") -> TextAreaCmd:
        """CMP-TA-043: `update_key` plus the clipboard command the key asks
        for: `ctrl+v` reads the clipboard (feed the reply to `update_paste` or
        `update_paste_error`), `ctrl+shift+c` writes the selection."""
        if not self._focus:
            return TextAreaCmd()
        var cmd = TextAreaCmd()
        if key == "ctrl+v":
            cmd = TextAreaCmd(TA_READ_CLIPBOARD, String())
        elif key == "ctrl+shift+c":
            var sel = self.copy_selection()
            if sel:
                cmd = TextAreaCmd(TA_WRITE_CLIPBOARD, sel.value())
        self.update_key(key, text)
        return cmd^

    def update_paste(mut self, content: String):
        """CMP-TA-043: a paste message (bracketed paste or clipboard read)
        replaces the selection with `content`."""
        if self._focus:
            self.paste(content)
            self._recalc_height()
            try:
                self.sync()
            except:
                pass

    def update_paste_error(mut self, message: String):
        """CMP-TA-043: a failed clipboard read sets `err`."""
        self.err = message

    # -- view (CMP-TA-046, 047, 050) -----------------------------------------------------------------

    def _format_line_number(self, label: String) -> String:
        var w = self._digits(self.max_height)
        var s = label
        while s.byte_length() < w:
            s = " " + s.copy()
        return " " + s + " "

    def _content(mut self) raises -> String:
        var out = String()
        var widest_ln = 0
        var display_line = 0
        var li = self.line_info()
        for l in range(len(self._value)):
            var grid = wrap(self._value[l], self._width)
            for wl in range(len(grid)):
                out += self._prompt_view(display_line)
                display_line += 1
                var ln = String()
                if self.show_line_numbers:
                    if wl == 0:
                        ln = self._format_line_number(String(l + 1))
                    else:
                        ln = self._format_line_number(" ")
                    out += ln
                if cell_width(ln) > widest_ln:
                    widest_ln = cell_width(ln)
                var row = grid[wl].copy()
                var strwidth = _row_width(row)
                var padding = self._width - strwidth
                if strwidth > self._width:
                    if len(row) > 0 and row[len(row) - 1] == " ":
                        _ = row.pop()
                    padding -= self._width - strwidth
                if self._row == l and li.row_offset == wl:
                    out += _join(row, 0, li.column_offset)
                    if (
                        self._col >= len(self._value[l])
                        and li.char_offset >= self._width
                    ):
                        self._cursor.set_char(" ")
                        out += self._cursor.view()
                    else:
                        self._cursor.set_char(row[li.column_offset])
                        out += self._cursor.view()
                        out += _join(row, li.column_offset + 1, len(row))
                else:
                    out += _join(row, 0, len(row))
                for _ in range(padding if padding > 0 else 0):
                    out += " "
                out += "\n"
        for _ in range(self._height):
            out += self._prompt_view(display_line)
            display_line += 1
            var gap = self._width - cell_width(self.end_of_buffer) + widest_ln
            out += self.end_of_buffer
            for _ in range(gap if gap > 0 else 0):
                out += " "
            out += "\n"
        return out^

    def _reposition(mut self):
        var minimum = self.viewport.y_offset
        var maximum = minimum + self.viewport.height() - 1
        var row = self._cursor_line_number()
        if row < minimum:
            self.viewport.scroll_up(minimum - row)
        elif row > maximum:
            self.viewport.scroll_down(row - maximum)

    def set_cursor_style(mut self, var style: Style):
        """The virtual cursor's own style (its colour is the foreground)."""
        self._cursor.style = style^

    def set_virtual_cursor(mut self, v: Bool):
        """CMP-TA-005: off hides the cursor model; on restores blinking."""
        self._virtual_cursor = v
        if not v:
            _ = self._cursor.set_mode(HIDE)
        else:
            _ = self._cursor.set_mode(BLINK)

    def cursor_position(self) raises -> Optional[Tuple[Int, Int]]:
        """CMP-TA-052: the real cursor cell, or None when the virtual cursor
        is on or the textarea is unfocused (Base frame offsets applied)."""
        if self._virtual_cursor or not self._focus:
            return None
        var li = self.line_info()
        var ln_width = 0
        if self.show_line_numbers:
            ln_width = self._digits(self.max_height) + 2
        var b = self._active().base.copy()
        var x = li.char_offset + self._prompt_width + ln_width
        x += b.get_margin_left() + b.get_padding_left() + b.get_border_left_size()
        var y = self._cursor_line_number() - self.viewport.y_offset
        y += b.get_margin_top() + b.get_padding_top() + b.get_border_top_size()
        return Optional[Tuple[Int, Int]]((x, y))

    def scroll_percent(self) -> Float64:
        """CMP-TA-030: the internal viewport's scroll percentage."""
        return self.viewport.scroll_percent()

    def scroll_y_offset(self) -> Int:
        return self.viewport.y_offset

    def _placeholder_rows(self) -> List[String]:
        """Word wrap then hard wrap the placeholder to the text width."""
        var rows = List[String]()
        var cur = String()
        for word in self.placeholder.split(" "):
            var w = String(word)
            if cur == "":
                cur = w
            elif string_width(cur) + 1 + string_width(w) <= self._width:
                cur += " " + w
            else:
                rows.append(cur)
                cur = w
            while string_width(cur) > self._width and self._width > 0:
                var rs = runes_of(cur)
                var part = String()
                var k = 0
                while k < len(rs) and string_width(part + rs[k]) <= self._width:
                    part += rs[k]
                    k += 1
                if k == 0:
                    break
                rows.append(part)
                cur = _join(rs, k, len(rs))
        if cur != "":
            rows.append(cur)
        return rows^

    def _placeholder_view(mut self) raises -> String:
        var plines = self._placeholder_rows()
        var out = String()
        for i in range(self._height):
            var has_text = i < len(plines)
            out += self._prompt_view(i)
            if self.show_line_numbers:
                if i == 0:
                    out += self._format_line_number("1")
                elif has_text:
                    out += self._format_line_number(" ")
                else:
                    out += self._format_line_number(" ")
            if i == 0:
                var rs = runes_of(plines[0])
                self._cursor.set_char(rs[0])
                out += self._cursor.view()
                out += _join(rs, 1, len(rs))
                for _ in range(self._width - string_width(plines[0])):
                    out += " "
            elif has_text:
                out += plines[i]
                for _ in range(self._width - string_width(plines[i])):
                    out += " "
            else:
                out += self.end_of_buffer
            if i != self._height - 1:
                out += "\n"
        self.viewport.set_content(out)
        return self.viewport.view()

    # -- styled view (textarea.view / placeholderView with the style state) ----

    def _active(self) -> TextAreaStyles:
        """The focused or blurred style state (activeStyle)."""
        if self._focus:
            return self.styles.copy()
        return self.blurred_styles.copy()

    def _prompt_styled(self, st: TextAreaStyles, display_line: Int) raises -> String:
        return (
            st.prompt.copy()
            .inherit(st.base)
            .inline(True)
            .render(self._prompt_view(display_line))
        )

    def _content_styled(mut self, st: TextAreaStyles) raises -> String:
        """The rows, each piece rendered with the cursor-line or text style."""
        var out = String()
        var display_line = 0
        var widest_ln = 0
        var li = self.line_info()
        var cursor_line = st.cursor_line.copy().inherit(st.base).inline(True)
        var text = st.text.copy().inherit(st.base).inline(True)
        var ln_style = st.line_number.copy().inherit(st.base).inline(True)
        var cln_style = (
            st.cursor_line_number.copy()
            .inherit(st.cursor_line)
            .inherit(st.base)
            .inline(True)
        )
        var sel_style = (
            st.selection.copy().inherit(st.text).inherit(st.base).inline(True)
        )
        var sel_active = self.has_selection()
        var sel = self._ordered()
        self._cursor.text_style = cursor_line.copy()
        for l in range(len(self._value)):
            var grid = wrap(self._value[l], self._width)
            var wrapped_base = 0
            var style = cursor_line.copy() if self._row == l else text.copy()
            for wl in range(len(grid)):
                out += style.render(self._prompt_styled(st, display_line))
                display_line += 1
                if self.show_line_numbers:
                    var lbl = self._format_line_number(
                        String(l + 1) if wl == 0 else String(" ")
                    )
                    var lns = cln_style.copy() if self._row == l else ln_style.copy()
                    out += style.render(lns.render(lbl))
                    if cell_width(lbl) > widest_ln:
                        widest_ln = cell_width(lbl)
                var row = grid[wl].copy()
                var strwidth = _row_width(row)
                var padding = self._width - strwidth
                if strwidth > self._width:
                    if len(row) > 0 and row[len(row) - 1] == " ":
                        _ = row.pop()
                    padding -= self._width - strwidth
                var sel_from = 0
                var sel_to = 0
                var sel_hit = False
                if sel_active and l >= sel[0] and l <= sel[2]:
                    # selectionSpanFor: selected rune range of this segment.
                    var line_len = len(self._value[l])
                    var row_from = 0
                    var row_to = line_len
                    if l == sel[0]:
                        row_from = min(max(sel[1], 0), line_len)
                    if l == sel[2]:
                        row_to = min(max(sel[3], 0), line_len)
                    sel_from = max(row_from, wrapped_base)
                    sel_to = min(row_to, wrapped_base + len(row))
                    if sel_from < sel_to:
                        sel_hit = True
                        sel_from -= wrapped_base
                        sel_to -= wrapped_base
                if sel_hit:
                    # CMP-TA-048: the selection wins over the inline cursor.
                    out += style.render(_join(row, 0, sel_from))
                    out += sel_style.render(_join(row, sel_from, sel_to))
                    out += style.render(_join(row, sel_to, len(row)))
                elif self._row == l and li.row_offset == wl:
                    out += style.render(_join(row, 0, li.column_offset))
                    if (
                        self._col >= len(self._value[l])
                        and li.char_offset >= self._width
                    ):
                        self._cursor.set_char(" ")
                        out += self._cursor.view()
                    else:
                        self._cursor.set_char(row[li.column_offset])
                        out += style.render(self._cursor.view())
                        out += style.render(_join(row, li.column_offset + 1, len(row)))
                else:
                    out += style.render(_join(row, 0, len(row)))
                wrapped_base += len(row)
                var pad = String()
                for _ in range(padding if padding > 0 else 0):
                    pad += " "
                out += style.render(pad)
                out += "\n"
        var eob = st.end_of_buffer.copy().inherit(st.base).inline(True)
        for _ in range(self._height):
            out += self._prompt_styled(st, display_line)
            display_line += 1
            var gap = self._width - cell_width(self.end_of_buffer)
            var fill = self.end_of_buffer
            for _ in range(gap if gap > 0 else 0):
                fill += " "
            out += eob.render(fill)
            for _ in range(widest_ln):
                out += " "
            out += "\n"
        return out^

    def _placeholder_styled(mut self, st: TextAreaStyles) raises -> String:
        var plines = self._placeholder_rows()
        var placeholder = st.placeholder.copy().inherit(st.base).inline(True)
        var cursor_line = st.cursor_line.copy().inherit(st.base).inline(True)
        var cln_style = (
            st.cursor_line_number.copy()
            .inherit(st.cursor_line)
            .inherit(st.base)
            .inline(True)
        )
        var eob = st.end_of_buffer.copy().inherit(st.base).inline(True)
        var lbl1 = self._format_line_number("1")
        var lbl_rest = self._format_line_number(" ")
        var out = String()
        for i in range(self._height):
            var has_text = i < len(plines)
            var line_style = cursor_line.copy() if has_text else placeholder.copy()
            out += line_style.render(self._prompt_styled(st, i))
            if self.show_line_numbers and i < len(plines):
                out += line_style.render(cln_style.render(lbl1 if i == 0 else lbl_rest))
            if i == 0:
                self._cursor.text_style = placeholder.copy()
                var rs = runes_of(plines[0])
                self._cursor.set_char(rs[0])
                out += line_style.render(self._cursor.view())
                out += line_style.render(placeholder.render(_join(rs, 1, len(rs))))
                var gap = String()
                for _ in range(self._width - string_width(plines[0])):
                    gap += " "
                out += line_style.render(gap)
            elif has_text:
                var gap = String()
                for _ in range(self._width - string_width(plines[i])):
                    gap += " "
                out += line_style.render(plines[i] + gap)
            else:
                out += eob.render(self.end_of_buffer)
            out += "\n"
        self.viewport.set_content(out)
        return self.viewport.view()

    def view_styled(mut self) raises -> String:
        """`View` with the active (focused or blurred) style state applied."""
        var st = self._active()
        if (
            self.placeholder != ""
            and len(self._value) == 1
            and len(self._value[0]) == 0
            and self._row == 0
            and self._col == 0
        ):
            var v = self._placeholder_styled(st)
            return st.base.copy().render(v)
        self.viewport.set_content(self._content_styled(st))
        return st.base.copy().render(self.viewport.view())

    def view(mut self) raises -> String:
        if (
            self.placeholder != ""
            and len(self._value) == 1
            and len(self._value[0]) == 0
            and self._row == 0
            and self._col == 0
        ):
            return self._placeholder_view()
        self.viewport.set_content(self._content())
        return self.viewport.view()

    def sync(mut self) raises:
        """Refresh the viewport content and scroll after a mutation."""
        self.viewport.set_content(self._content())
        self._reposition()
