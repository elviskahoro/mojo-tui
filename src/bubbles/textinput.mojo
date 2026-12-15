"""tui.bubbles.textinput: single-line text input (spec 03 CMP-TI).

Upstream: charm.land/bubbles/v2 textinput/textinput.go, read for behaviour
only. This slice covers value editing, the overflow window, echo modes, char
limit, placeholder and view rendering. Suggestions, the real (non-virtual)
cursor and clipboard commands are not ported yet. `Validate` is a closed
`Validator` data type (docs/decisions/w0-3-stored-callbacks.md), since Mojo
1.2 cannot store callbacks in a struct.
"""

from std.collections import List

from tui.bubbles.cursor import (
    BLINK,
    HIDE,
    BlinkCmd,
    Cursor,
    InitialBlinkMsg,
    initial_blink_msg,
)
from tui.bubbles.runeutil import Sanitizer
from tui.gocompat import utf8_decode, utf8_seq_len
from tui.style import Style, color, width as cell_width
from tui.term.width import string_width

comptime ECHO_NORMAL = 0
comptime ECHO_PASSWORD = 1
comptime ECHO_NONE = 2


def runes_of(s: String) -> List[String]:
    """One String per code point (invalid bytes are skipped)."""
    var out = List[String]()
    var i = 0
    var n = s.byte_length()
    while i < n:
        var w = utf8_seq_len(s, i)
        if w == 0:
            i += 1
            continue
        out.append(String(s[byte = i : i + w]))
        i += w
    return out^


def _is_space(r: String) -> Bool:
    if r.byte_length() == 1:
        var c = Int(r.unsafe_ptr()[unsafe_offset=0])
        return c == 0x20 or (c >= 0x09 and c <= 0x0D)
    var cp = utf8_decode(r, 0)
    return (
        cp == 0x85
        or cp == 0xA0
        or cp == 0x1680
        or (cp >= 0x2000 and cp <= 0x200A)
        or cp == 0x2028
        or cp == 0x2029
        or cp == 0x202F
        or cp == 0x205F
        or cp == 0x3000
    )


def _lower(s: String) -> String:
    var out = String()
    for i in range(s.byte_length()):
        var c = Int(s.unsafe_ptr()[unsafe_offset=i])
        out += chr(c + 32) if c >= 0x41 and c <= 0x5A else String(s[byte = i : i + 1])
    return out^


def _rune_width(r: String) -> Int:
    return string_width(r)


def _join(rs: List[String], a: Int, b: Int) -> String:
    var out = String()
    for i in range(a, b):
        out += rs[i]
    return out^


comptime VALIDATE_NONE: UInt8 = 0
comptime VALIDATE_REJECT_CHARS: UInt8 = 1
comptime VALIDATE_MAX_RUNES: UInt8 = 2


struct Validator(Copyable, Movable):
    """CMP-TI-029: `Validate` as data (no stored closures).

    `none` never errors; `reject_chars(chars, message)` errors when the value
    contains any rune of `chars`; `max_runes(n, message)` errors when the value
    has more than `n` runes. A new behaviour gets a new kind.
    """

    var kind: UInt8
    var chars: String
    var limit: Int
    var message: String

    def __init__(out self):
        self.kind = VALIDATE_NONE
        self.chars = String()
        self.limit = 0
        self.message = String()

    @staticmethod
    def reject_chars(chars: String, message: String) -> Self:
        var v = Validator()
        v.kind = VALIDATE_REJECT_CHARS
        v.chars = chars
        v.message = message
        return v^

    @staticmethod
    def max_runes(n: Int, message: String) -> Self:
        var v = Validator()
        v.kind = VALIDATE_MAX_RUNES
        v.limit = n
        v.message = message
        return v^

    def check(self, value: List[String]) -> String:
        """Return the error message, or "" when the value is valid."""
        if self.kind == VALIDATE_REJECT_CHARS:
            var banned = runes_of(self.chars)
            for r in value:
                for b in banned:
                    if r == b:
                        return self.message
        elif self.kind == VALIDATE_MAX_RUNES:
            if len(value) > self.limit:
                return self.message
        return String()


def blink() -> InitialBlinkMsg:
    """CMP-TI-042: package-level `Blink()`, the cursor's initial-blink
    message."""
    return initial_blink_msg()


@fieldwise_init
struct PasteResult(Copyable, Movable):
    """CMP-TI-042: what package-level `Paste()` yields once the clipboard
    read finishes: the internal text message, or the error message."""

    var text: String
    var error: String
    var failed: Bool


def paste(clipboard_text: String, read_error: String = "") -> PasteResult:
    """CMP-TI-042: package-level `Paste()` given the clipboard read's
    outcome (the read itself is the glue's OSC 52 query; a non-empty
    `read_error` yields the error message)."""
    if len(read_error.as_bytes()) > 0:
        return PasteResult(String(), read_error, True)
    return PasteResult(clipboard_text, String(), False)


struct StyleState(Copyable, Movable):
    var text: Style
    var placeholder: Style
    var suggestion: Style
    var prompt: Style

    def __init__(out self):
        self.text = Style()
        self.placeholder = Style()
        self.suggestion = Style()
        self.prompt = Style()

    @no_inline
    def __del__(deinit self):
        pass

    @no_inline
    def __moveinit__(out self, deinit take: Self):
        self.text = take.text^
        self.placeholder = take.placeholder^
        self.suggestion = take.suggestion^
        self.prompt = take.prompt^

    @no_inline
    def __copyinit__(out self, existing: Self):
        self.text = existing.text.copy()
        self.placeholder = existing.placeholder.copy()
        self.suggestion = existing.suggestion.copy()
        self.prompt = existing.prompt.copy()


struct TextInput(Movable):
    var prompt: String
    var placeholder: String
    var echo_mode: Int
    var echo_character: String
    var char_limit: Int
    var err: String
    var validate: Validator
    var focused_style: StyleState
    var blurred_style: StyleState
    var _cursor: Cursor
    var _width: Int
    var _value: List[String]
    var _focus: Bool
    var _pos: Int
    var _offset: Int
    var _offset_right: Int
    var show_suggestions: Bool
    var _virtual_cursor: Bool
    var _suggestions: List[String]
    var _matched: List[String]
    var _sug_index: Int
    var _san: Sanitizer

    def __init__(out self) raises:
        """CMP-TI-001, CMP-TI-002 (dark theme)."""
        self.prompt = "> "
        self.placeholder = String()
        self.echo_mode = ECHO_NORMAL
        self.echo_character = "*"
        self.char_limit = 0
        self.err = String()
        self.validate = Validator()
        var fs = StyleState()
        fs.placeholder = Style().foreground(color("240"))
        fs.suggestion = Style().foreground(color("240"))
        fs.prompt = Style().foreground(color("7"))
        var bs = StyleState()
        bs.placeholder = Style().foreground(color("240"))
        bs.suggestion = Style().foreground(color("240"))
        bs.prompt = Style().foreground(color("7"))
        bs.text = Style().foreground(color("7"))
        self.focused_style = fs^
        self.blurred_style = bs^
        self._cursor = Cursor()
        self._width = 0
        self._value = List[String]()
        self._focus = False
        self._pos = 0
        self._offset = 0
        self._offset_right = 0
        self.show_suggestions = False
        self._virtual_cursor = True
        self._suggestions = List[String]()
        self._matched = List[String]()
        self._sug_index = 0
        self._san = Sanitizer(" ", " ")

    @no_inline
    def __del__(deinit self):
        pass

    @no_inline
    def __moveinit__(out self, deinit take: Self):
        self.prompt = take.prompt^
        self.placeholder = take.placeholder^
        self.echo_mode = take.echo_mode^
        self.echo_character = take.echo_character^
        self.char_limit = take.char_limit^
        self.err = take.err^
        self.validate = take.validate^
        self.focused_style = take.focused_style^
        self.blurred_style = take.blurred_style^
        self._cursor = take._cursor^
        self._width = take._width^
        self._value = take._value^
        self._focus = take._focus^
        self._pos = take._pos^
        self._offset = take._offset^
        self._offset_right = take._offset_right^
        self.show_suggestions = take.show_suggestions^
        self._virtual_cursor = take._virtual_cursor^
        self._suggestions = take._suggestions^
        self._matched = take._matched^
        self._sug_index = take._sug_index^
        self._san = take._san^

    # -- accessors (CMP-TI-007 .. CMP-TI-010) ---------------------------------

    def value(self) -> String:
        return _join(self._value, 0, len(self._value))

    def position(self) -> Int:
        return self._pos

    def focused(self) -> Bool:
        return self._focus

    def width(self) -> Int:
        return self._width

    def set_cursor_style(mut self, var style: Style):
        """The cursor's own style (colour); the text style still applies to
        the character under it."""
        self._cursor.style = style^

    def set_width(mut self, w: Int):
        """CMP-TI-010: 0 means unlimited; width excludes the prompt."""
        self._width = w
        self._handle_overflow()

    def focus(mut self) -> Optional[BlinkCmd]:
        """CMP-TI-008: focus and return the virtual cursor's `Focus()` command
        (the initial blink in blink mode)."""
        self._focus = True
        return self._cursor.focus()

    def blur(mut self):
        """CMP-TI-008."""
        self._focus = False
        self._cursor.blur()

    def set_virtual_cursor(mut self, v: Bool):
        """CMP-TI-040: off hides the cursor model; on restores blinking."""
        self._virtual_cursor = v
        if not v:
            _ = self._cursor.set_mode(HIDE)
        else:
            _ = self._cursor.set_mode(BLINK)

    def cursor_position(self) raises -> Optional[Tuple[Int, Int]]:
        """CMP-TI-039: the real cursor cell, or None when the virtual cursor
        is on or the input is unfocused. `x` uses the rune index (upstream
        quirk), clamped to the width plus the prompt when a width is set."""
        if self._virtual_cursor or not self._focus:
            return None
        var pw = cell_width(self.prompt)
        var x = self._pos + pw
        if self._width > 0 and x > self._width + pw:
            x = self._width + pw
        return Optional[Tuple[Int, Int]]((x, 0))

    def reset(mut self):
        self._value = List[String]()
        self._set_pos(0)

    def set_cursor(mut self, pos: Int):
        var p = pos
        if p > len(self._value):
            p = len(self._value)
        if p < 0:
            p = 0
        self._set_pos(p)

    def cursor_start(mut self):
        self.set_cursor(0)

    def cursor_end(mut self):
        self.set_cursor(len(self._value))

    def _set_pos(mut self, p: Int):
        self._pos = p
        self._handle_overflow()

    # -- value (CMP-TI-004 .. CMP-TI-006, CMP-TI-011) ---------------------------

    def set_value(mut self, s: String):
        var rs = runes_of(self._san.sanitize(s))
        self._set_runes(rs)

    def _set_runes(mut self, rs: List[String]):
        var empty = len(self._value) == 0
        var limited = rs.copy()
        if self.char_limit > 0 and len(limited) > self.char_limit:
            var cut = List[String]()
            for i in range(self.char_limit):
                cut.append(limited[i])
            limited = cut^
        self._value = limited^
        self._run_validate()
        if (self._pos == 0 and empty) or self._pos > len(self._value):
            self._set_pos(len(self._value))
        else:
            self._handle_overflow()

    def insert_text(mut self, s: String):
        """CMP-TI-011: sanitize, truncate to the remaining room, insert at the
        cursor, advance."""
        var ins = runes_of(self._san.sanitize(s))
        if len(ins) == 0:
            return
        if self.char_limit > 0:
            var room = self.char_limit - len(self._value)
            if room <= 0:
                return
            if len(ins) > room:
                var cut = List[String]()
                for i in range(room):
                    cut.append(ins[i])
                ins = cut^
        var head = List[String]()
        for i in range(self._pos):
            head.append(self._value[i])
        var tail = List[String]()
        for i in range(self._pos, len(self._value)):
            tail.append(self._value[i])
        var all = head^
        var pos = self._pos
        for r in ins:
            all.append(r)
            pos += 1
        for r in tail:
            all.append(r)
        self._set_runes(all)
        self._set_pos(pos)

    # -- overflow (CMP-TI-012, CMP-TI-013) ----------------------------------------

    def _handle_overflow(mut self):
        var n = len(self._value)
        if self._width <= 0 or string_width(self.value()) <= self._width:
            self._offset = 0
            self._offset_right = n
            return
        if self._offset_right > n:
            self._offset_right = n
        if self._pos < self._offset:
            self._offset = self._pos
            var w = 0
            var i = 0
            while self._offset + i < n and w <= self._width:
                w += _rune_width(self._value[self._offset + i])
                if w <= self._width + 1:
                    i += 1
            self._offset_right = self._offset + i
        elif self._pos >= self._offset_right:
            self._offset_right = self._pos
            var w = 0
            var count = self._offset_right
            var i = count - 1
            while i > 0 and w < self._width:
                w += _rune_width(self._value[i])
                if w <= self._width:
                    i -= 1
            self._offset = self._offset_right - (count - 1 - i)

    # -- suggestions (CMP-TI-030 .. CMP-TI-032) --------------------------------

    def set_suggestions(mut self, sugs: List[String]):
        self._suggestions = sugs.copy()
        self._update_suggestions()

    def matched_suggestions(self) -> List[String]:
        return self._matched.copy()

    def current_suggestion_index(self) -> Int:
        return self._sug_index

    def current_suggestion(self) -> String:
        if self._sug_index >= 0 and self._sug_index < len(self._matched):
            return self._matched[self._sug_index]
        return String()

    def _update_suggestions(mut self):
        """CMP-TI-031."""
        if not self.show_suggestions:
            return
        if len(self._value) == 0 or len(self._suggestions) == 0:
            self._matched = List[String]()
            return
        var prefix = _lower(self.value())
        var matches = List[String]()
        for sug in self._suggestions:
            if _lower(sug).startswith(prefix):
                matches.append(sug)
        var same = len(matches) == len(self._matched)
        if same:
            for i in range(len(matches)):
                if matches[i] != self._matched[i]:
                    same = False
                    break
        if not same:
            self._sug_index = 0
        self._matched = matches^

    def next_suggestion(mut self):
        self._sug_index += 1
        if self._sug_index >= len(self._matched):
            self._sug_index = 0

    def previous_suggestion(mut self):
        self._sug_index -= 1
        if self._sug_index < 0:
            self._sug_index = len(self._matched) - 1

    # -- editing (CMP-TI-014 .. CMP-TI-019) ------------------------------------------

    def _splice(mut self, keep_to: Int, keep_from: Int):
        """value = value[:keep_to] + value[keep_from:]"""
        var out = List[String]()
        for i in range(keep_to):
            out.append(self._value[i])
        for i in range(keep_from, len(self._value)):
            out.append(self._value[i])
        self._value = out^
        self._run_validate()

    def _run_validate(mut self):
        """CMP-TI-029: error goes to `err`, never blocks the edit."""
        if self.validate.kind != VALIDATE_NONE:
            self.err = self.validate.check(self._value)

    def delete_character_backward(mut self):
        self.err = String()
        if len(self._value) == 0:
            return
        if self._pos == 0:
            self._splice(0, 0)
        else:
            self._splice(self._pos - 1, self._pos)
            self._set_pos(self._pos - 1)

    def delete_character_forward(mut self):
        if len(self._value) > 0 and self._pos < len(self._value):
            self._splice(self._pos, self._pos + 1)
            self._handle_overflow()

    def delete_before_cursor(mut self):
        self._splice(0, self._pos)
        self._offset = 0
        self._set_pos(0)

    def delete_after_cursor(mut self):
        self._splice(self._pos, len(self._value))
        self.set_cursor(len(self._value))

    def delete_word_backward(mut self):
        if self._pos == 0 or len(self._value) == 0:
            return
        if self.echo_mode != ECHO_NORMAL:
            self.delete_before_cursor()
            return
        var old = self._pos
        self.set_cursor(self._pos - 1)
        while _is_space(self._value[self._pos]):
            if self._pos <= 0:
                break
            self.set_cursor(self._pos - 1)
        while self._pos > 0:
            if not _is_space(self._value[self._pos - 1]):
                self.set_cursor(self._pos - 1)
            else:
                break
        if old > len(self._value):
            self._splice(self._pos, len(self._value))
        else:
            self._splice(self._pos, old)

    def delete_word_forward(mut self):
        if self._pos >= len(self._value) or len(self._value) == 0:
            return
        if self.echo_mode != ECHO_NORMAL:
            self.delete_after_cursor()
            return
        var old = self._pos
        self.set_cursor(self._pos + 1)
        while self._pos < len(self._value) and _is_space(self._value[self._pos]):
            self.set_cursor(self._pos + 1)
        while self._pos < len(self._value):
            if not _is_space(self._value[self._pos]):
                self.set_cursor(self._pos + 1)
            else:
                break
        if self._pos > len(self._value):
            self._splice(old, len(self._value))
        else:
            self._splice(old, self._pos)
        self.set_cursor(old)

    def word_backward(mut self):
        if self._pos == 0 or len(self._value) == 0:
            return
        if self.echo_mode != ECHO_NORMAL:
            self.cursor_start()
            return
        var i = self._pos - 1
        while i >= 0:
            if _is_space(self._value[i]):
                self.set_cursor(self._pos - 1)
                i -= 1
            else:
                break
        while i >= 0:
            if not _is_space(self._value[i]):
                self.set_cursor(self._pos - 1)
                i -= 1
            else:
                break

    def word_forward(mut self):
        if self._pos >= len(self._value) or len(self._value) == 0:
            return
        if self.echo_mode != ECHO_NORMAL:
            self.cursor_end()
            return
        var i = self._pos
        while i < len(self._value):
            if _is_space(self._value[i]):
                self.set_cursor(self._pos + 1)
                i += 1
            else:
                break
        while i < len(self._value):
            if not _is_space(self._value[i]):
                self.set_cursor(self._pos + 1)
                i += 1
            else:
                break

    def is_paste_key(self, key: String) -> Bool:
        """CMP-TI-023: the Paste binding (`ctrl+v`). `update_key` returns at
        once for it, skipping suggestion and cursor updates; the glue then
        reads the clipboard (`tui.tea` read_clipboard_seq) and delivers
        `paste_msg` or `clipboard_error`."""
        return key == "ctrl+v"

    def paste_msg(mut self, text: String):
        """CMP-TI-025: a bracketed paste or the clipboard text message."""
        self.insert_text(text)
        self._update_suggestions()
        self._handle_overflow()

    def handle_paste_result(mut self, result: PasteResult):
        """CMP-TI-042: route a `paste()` result to `paste_msg` or
        `clipboard_error` (CMP-TI-025)."""
        if result.failed:
            self.clipboard_error(result.error)
        else:
            self.paste_msg(result.text)

    def clipboard_error(mut self, message: String):
        """CMP-TI-025: the clipboard-error message sets `err`."""
        self.err = message

    def update_key(mut self, key: String, text: String = ""):
        """CMP-TI-020, CMP-TI-022: dispatch in upstream order; unfocused is a
        no-op. `text` is the typed text for plain keys (CMP-TI-027)."""
        if not self._focus:
            return
        if self.is_paste_key(key):  # CMP-TI-023: the caller issues the read
            return
        if key == "tab" and len(self._matched) > 0:  # CMP-TI-021
            var sug = runes_of(self.current_suggestion())
            if len(sug) > len(self._value):
                var all = self._value.copy()
                for i in range(len(self._value), len(sug)):
                    all.append(sug[i])
                self._set_runes(all)
                self.cursor_end()
            self._handle_overflow()
            self._update_suggestions()
            return
        if key == "alt+backspace" or key == "ctrl+w" or key == "ctrl+backspace":
            self.delete_word_backward()
        elif key == "backspace" or key == "ctrl+h":
            self.delete_character_backward()
        elif key == "alt+left" or key == "ctrl+left" or key == "alt+b":
            self.word_backward()
        elif key == "left" or key == "ctrl+b":
            if self._pos > 0:
                self.set_cursor(self._pos - 1)
        elif key == "alt+right" or key == "ctrl+right" or key == "alt+f":
            self.word_forward()
        elif key == "right" or key == "ctrl+f":
            if self._pos < len(self._value):
                self.set_cursor(self._pos + 1)
        elif key == "home" or key == "ctrl+a":
            self.cursor_start()
        elif key == "delete" or key == "ctrl+d":
            self.delete_character_forward()
        elif key == "end" or key == "ctrl+e":
            self.cursor_end()
        elif key == "ctrl+k":
            self.delete_after_cursor()
        elif key == "ctrl+u":
            self.delete_before_cursor()
        elif key == "alt+delete" or key == "alt+d" or key == "ctrl+delete":
            self.delete_word_forward()
        elif key == "down" or key == "ctrl+n":
            self.next_suggestion()
        elif key == "up" or key == "ctrl+p":
            self.previous_suggestion()
        else:
            self.insert_text(text)
        self._update_suggestions()  # CMP-TI-024
        self._handle_overflow()  # CMP-TI-026: overflow is recomputed last

    def update_key_cmd(mut self, key: String, text: String = "") -> Optional[BlinkCmd]:
        """CMP-TI-026: `update_key`, then with the virtual cursor on: if the
        position changed and the cursor is in blink mode, show it
        (`is_blinked = False`) and return the next blink command."""
        var before = self._pos
        self.update_key(key, text)
        if self._virtual_cursor and self._pos != before:
            if self._cursor.mode() == BLINK:
                self._cursor.is_blinked = False
                return self._cursor.blink()
        return None

    def update_blink(mut self, id: Int, tag: Int) -> Optional[BlinkCmd]:
        """CMP-TI-026: blink messages are forwarded to the virtual cursor."""
        if not self._virtual_cursor:
            return None
        return self._cursor.update_blink(id, tag)

    # -- view (CMP-TI-028, 033 .. 036, 041) ---------------------------------------------

    def _echo(self, s: String) -> String:
        if self.echo_mode == ECHO_NONE:
            return String()
        if self.echo_mode == ECHO_PASSWORD:
            var out = String()
            for _ in range(string_width(s)):
                out += self.echo_character
            return out^
        return s

    def view(self) raises -> String:
        if len(self._value) == 0 and self.placeholder != "":
            return self._placeholder_view()
        var cur = self._cursor.copy()
        var focused = self._focus
        var text_style = (
            self.focused_style.text.copy() if focused else self.blurred_style.text.copy()
        ).inline(True)
        var prompt = (
            self.focused_style.prompt.copy() if focused else self.blurred_style.prompt.copy()
        ).render(self.prompt)
        # Upstream leaves the cursor's text style alone on this path (only
        # the suggestion and placeholder branches set it).
        cur.text_style = Style()
        var pos = self._pos - self._offset
        if pos < 0:
            pos = 0
        var visible = List[String]()
        for i in range(self._offset, self._offset_right):
            visible.append(self._value[i])
        var v = text_style.render(self._echo(_join(visible, 0, pos)))
        if pos < len(visible):
            cur.set_char(self._echo(visible[pos]))
            v += cur.view()
            v += text_style.render(self._echo(_join(visible, pos + 1, len(visible))))
            v += self._completion_view(1)
        else:
            var sug = runes_of(self.current_suggestion())
            if focused and len(self._matched) > 0 and len(self._value) < len(sug):
                var sstyle = (
                    self.focused_style.suggestion.copy() if focused else self.blurred_style.suggestion.copy()
                )
                cur.text_style = sstyle^
                cur.set_char(self._echo(sug[pos]))
                v += cur.view()
                v += self._completion_view(1)
            else:
                cur.set_char(" ")
                v += cur.view()
        var val_width = string_width(_join(visible, 0, len(visible)))
        if self._width > 0 and val_width <= self._width:
            var padding = self._width - val_width
            if padding < 0:
                padding = 0
            if val_width + padding <= self._width and pos < len(visible):
                padding += 1
            var pad = String()
            for _ in range(padding):
                pad += " "
            v += text_style.render(pad)
        return prompt + v

    def _completion_view(self, offset: Int) -> String:
        """The suggestion tail after the cursor (empty unless a match exists)."""
        if len(self._matched) == 0:
            return String()
        var sug = runes_of(self.current_suggestion())
        if len(self._value) < len(sug):
            var style = self.focused_style.suggestion.copy().inline(True)
            if not self._focus:
                style = self.blurred_style.suggestion.copy().inline(True)
            try:
                return style.render(
                    self._echo(_join(sug, len(self._value) + offset, len(sug)))
                )
            except:
                return String()
        return String()

    def _placeholder_view(self) raises -> String:
        var cur = self._cursor.copy()
        var focused = self._focus
        var style = (
            self.focused_style.placeholder.copy() if focused else self.blurred_style.placeholder.copy()
        )
        var render_style = style.copy().inline(True)
        var prompt = (
            self.focused_style.prompt.copy() if focused else self.blurred_style.prompt.copy()
        ).render(self.prompt)
        var ph = runes_of(self.placeholder)
        var p = List[String]()
        for i in range(self._width + 1):
            p.append(ph[i] if i < len(ph) else "\x00")  # Go zero runes
        cur.text_style = style^
        var first = p[0]
        cur.set_char(first)
        var v = cur.view()
        if self._width < 1 and len(p) <= 1:
            return prompt + v
        if self._width > 0:
            var min_width = cell_width(self.placeholder)
            var avail = self._width - min_width + 1
            if avail < 0:
                min_width += avail
                avail = 0
            var mid = String()
            for i in range(1, min_width):
                if i < len(p):
                    mid += p[i]
            var pad = String()
            for _ in range(avail):
                pad += " "
            v += render_style.render(mid)
            v += render_style.render(pad)
        return prompt + v
