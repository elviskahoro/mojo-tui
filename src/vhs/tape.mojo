"""tui.vhs.tape: the VHS tape language lexer/parser (VHS-001..).

Port of upstream `lexer`+`parser` producing the same Command list
(Type/Options/Args) and error strings for common tapes. `Source`
expansion happens in the executor (it needs file IO); the parser emits
a SOURCE marker command with the path in Args.
"""


struct TapeToken(Copyable, Movable):
    var type: String
    var literal: String
    var line: Int
    var column: Int

    def __init__(out self, type: String, literal: String, line: Int, column: Int):
        self.type = type.copy()
        self.literal = literal.copy()
        self.line = line
        self.column = column


def _is_digit(c: Int) -> Bool:
    return c >= 48 and c <= 57


def _is_letter(c: Int) -> Bool:
    return (c >= 65 and c <= 90) or (c >= 97 and c <= 122)


def keyword_type(ident: String) -> String:
    """token.Keywords + LookupIdentifier (unknown bare words are STRING)."""
    var table = List[Tuple[String, String]]()
    table.append(("em", "EM"))
    table.append(("px", "PX"))
    table.append(("ms", "MILLISECONDS"))
    table.append(("s", "SECONDS"))
    table.append(("m", "MINUTES"))
    table.append(("Set", "SET"))
    table.append(("Sleep", "SLEEP"))
    table.append(("Type", "TYPE"))
    table.append(("Enter", "ENTER"))
    table.append(("Space", "SPACE"))
    table.append(("Backspace", "BACKSPACE"))
    table.append(("Delete", "DELETE"))
    table.append(("Insert", "INSERT"))
    table.append(("Ctrl", "CTRL"))
    table.append(("Alt", "ALT"))
    table.append(("Shift", "SHIFT"))
    table.append(("Down", "DOWN"))
    table.append(("Left", "LEFT"))
    table.append(("Right", "RIGHT"))
    table.append(("Up", "UP"))
    table.append(("PageUp", "PAGE_UP"))
    table.append(("PageDown", "PAGE_DOWN"))
    table.append(("ScrollUp", "SCROLL_UP"))
    table.append(("ScrollDown", "SCROLL_DOWN"))
    table.append(("Tab", "TAB"))
    table.append(("Escape", "ESCAPE"))
    table.append(("End", "END"))
    table.append(("Hide", "HIDE"))
    table.append(("Require", "REQUIRE"))
    table.append(("Show", "SHOW"))
    table.append(("Output", "OUTPUT"))
    table.append(("Shell", "SHELL"))
    table.append(("FontFamily", "FONT_FAMILY"))
    table.append(("MarginFill", "MARGIN_FILL"))
    table.append(("Margin", "MARGIN"))
    table.append(("WindowBar", "WINDOW_BAR"))
    table.append(("WindowBarSize", "WINDOW_BAR_SIZE"))
    table.append(("BorderRadius", "BORDER_RADIUS"))
    table.append(("FontSize", "FONT_SIZE"))
    table.append(("Framerate", "FRAMERATE"))
    table.append(("Height", "HEIGHT"))
    table.append(("LetterSpacing", "LETTER_SPACING"))
    table.append(("LineHeight", "LINE_HEIGHT"))
    table.append(("PlaybackSpeed", "PLAYBACK_SPEED"))
    table.append(("TypingSpeed", "TYPING_SPEED"))
    table.append(("Padding", "PADDING"))
    table.append(("Theme", "THEME"))
    table.append(("Width", "WIDTH"))
    table.append(("Rows", "ROWS"))
    table.append(("Columns", "COLUMNS"))
    table.append(("LoopOffset", "LOOP_OFFSET"))
    table.append(("WaitTimeout", "WAIT_TIMEOUT"))
    table.append(("WaitPattern", "WAIT_PATTERN"))
    table.append(("Wait", "WAIT"))
    table.append(("Source", "SOURCE"))
    table.append(("CursorBlink", "CURSOR_BLINK"))
    table.append(("true", "BOOLEAN"))
    table.append(("false", "BOOLEAN"))
    table.append(("Screenshot", "SCREENSHOT"))
    table.append(("Copy", "COPY"))
    table.append(("Paste", "PASTE"))
    table.append(("Env", "ENV"))
    for kv in table:
        if kv[0] == ident:
            return kv[1].copy()
    return String("STRING")


def lex_tape(input: String) -> List[TapeToken]:
    """Tokenize a whole tape (upstream lexer, materialized)."""
    var bs = List[UInt8]()
    for b in input.as_bytes():
        bs.append(b)
    var out = List[TapeToken]()
    var pos = 0
    var line = 1
    var line_start = 0

    while pos < len(bs):
        var b = Int(bs[pos])
        if b == 10:
            line += 1
            pos += 1
            line_start = pos
            continue
        if b == 32 or b == 9 or b == 13:
            pos += 1
            continue
        var start = pos
        if b == 35:  # # comment
            while pos < len(bs) and Int(bs[pos]) != 10:
                pos += 1
            out.append(
                TapeToken(
                    "COMMENT",
                    String(unsafe_from_utf8=Span[UInt8](_slice(bs, start + 1, pos))),
                    line,
                    (start - line_start + 1),
                )
            )
            continue
        if (
            b == 64
            or b == 61
            or b == 43
            or b == 37
            or b == 94
            or b == 92
            or b == 91
            or b == 93
            or b == 45
        ):
            var ty = String()
            if b == 64:
                ty = "@"
            elif b == 61:
                ty = "="
            elif b == 43:
                ty = "+"
            elif b == 37:
                ty = "%"
            elif b == 94:
                ty = "^"
            elif b == 92:
                ty = "\\"
            elif b == 91:
                ty = "["
            elif b == 93:
                ty = "]"
            else:
                ty = "-"
            out.append(TapeToken(ty, chr(b), line, (start - line_start + 1)))
            pos += 1
            continue
        if b == 34 or b == 39 or b == 96:  # " ' `
            pos += 1
            var s0 = pos
            while pos < len(bs):
                var cb = Int(bs[pos])
                if cb == b or cb == 10:
                    break
                pos += 1
            out.append(
                TapeToken(
                    "STRING",
                    String(unsafe_from_utf8=Span[UInt8](_slice(bs, s0, pos))),
                    line,
                    (start - line_start + 1),
                )
            )
            if pos < len(bs) and Int(bs[pos]) == b:
                pos += 1
            continue
        if b == 47:  # / regex
            pos += 1
            var s0 = pos
            while pos < len(bs):
                var cb = Int(bs[pos])
                if cb == 10:
                    break
                if cb == 92:
                    # Count backslashes; odd run escapes the delimiter.
                    var run = 0
                    while pos < len(bs) and Int(bs[pos]) == 92:
                        run += 1
                        pos += 1
                    if pos < len(bs) and Int(bs[pos]) == 47 and run % 2 == 0:
                        break
                    continue
                if cb == 47:
                    break
                pos += 1
            out.append(
                TapeToken(
                    "REGEX",
                    String(unsafe_from_utf8=Span[UInt8](_slice(bs, s0, pos))),
                    line,
                    (start - line_start + 1),
                )
            )
            if pos < len(bs) and Int(bs[pos]) == 47:
                pos += 1
            continue
        if b == 123:  # { JSON (naive, to first })
            pos += 1
            var s0 = pos
            while pos < len(bs) and Int(bs[pos]) != 125 and Int(bs[pos]) != 10:
                pos += 1
            var lit = String(unsafe_from_utf8=Span[UInt8](_slice(bs, start, pos)))
            if pos < len(bs) and Int(bs[pos]) == 125:
                lit += "}"
                pos += 1
            out.append(TapeToken("JSON", lit, line, (start - line_start + 1)))
            continue
        if _is_digit(b) or (
            b == 46 and pos + 1 < len(bs) and _is_digit(Int(bs[pos + 1]))
        ):
            while pos < len(bs) and (_is_digit(Int(bs[pos])) or Int(bs[pos]) == 46):
                pos += 1
            out.append(
                TapeToken(
                    "NUMBER",
                    String(unsafe_from_utf8=Span[UInt8](_slice(bs, start, pos))),
                    line,
                    (start - line_start + 1),
                )
            )
            continue
        if _is_letter(b) or b == 46:
            while pos < len(bs):
                var cb = Int(bs[pos])
                if (
                    _is_letter(cb)
                    or cb == 46
                    or cb == 45
                    or cb == 95
                    or cb == 47
                    or cb == 37
                    or _is_digit(cb)
                ):
                    pos += 1
                else:
                    break
            var lit = String(unsafe_from_utf8=Span[UInt8](_slice(bs, start, pos)))
            out.append(
                TapeToken(keyword_type(lit), lit, line, (start - line_start + 1))
            )
            continue
        out.append(TapeToken("ILLEGAL", chr(b), line, (start - line_start + 1)))
        pos += 1
    out.append(TapeToken("EOF", String(), line, (pos - line_start + 1)))
    return out^


def _slice(bs: List[UInt8], a: Int, b: Int) -> List[UInt8]:
    var out = List[UInt8]()
    var i = min(a, len(bs))
    while i < min(b, len(bs)):
        out.append(bs[i])
        i += 1
    return out^


struct TapeCommand(Copyable, Movable):
    var type: String
    var options: String
    var args: String

    def __init__(out self, type: String, options: String, args: String):
        self.type = type.copy()
        self.options = options.copy()
        self.args = args.copy()

    def __str__(self) -> String:
        if self.options.byte_length() > 0 and self.args.byte_length() > 0:
            return self.type + " " + self.options + " " + self.args
        if self.options.byte_length() > 0:
            return self.type + " " + self.options
        return self.type + " " + self.args


struct TapeError(Copyable, Movable):
    var line: Int
    var column: Int
    var msg: String

    def __init__(out self, line: Int, column: Int, msg: String):
        self.line = line
        self.column = column
        self.msg = msg.copy()

    def __str__(self) -> String:
        var ln = String(self.line)
        if self.line < 10:
            var padded_ln = " " + ln.copy()
            ln = padded_ln^
        var col = String(self.column)
        if self.column < 10:
            var padded_col = col.copy() + " "
            col = padded_col^
        return ln + ":" + col + " │ " + self.msg


struct TapeParser(Movable):
    var toks: List[TapeToken]
    var pos: Int  # index of cur
    var errors: List[TapeError]

    def __init__(out self, toks: List[TapeToken]):
        self.toks = toks.copy()
        self.pos = 0
        self.errors = List[TapeError]()

    def cur(self) -> TapeToken:
        return self.toks[self.pos].copy()

    def peek(self) -> TapeToken:
        var n = self.pos + 1
        if n >= len(self.toks):
            return self.toks[len(self.toks) - 1].copy()
        return self.toks[n].copy()

    def next_token(mut self):
        if self.pos + 1 < len(self.toks):
            self.pos += 1

    def err(mut self, tok: TapeToken, msg: String):
        self.errors.append(TapeError(tok.line, tok.column, msg))

    def parse_speed(mut self) -> String:
        if self.peek().type == "@":
            self.next_token()
            return self.parse_time()
        return String()

    def parse_time(mut self) -> String:
        var pk = self.peek()
        if pk.type != "NUMBER":
            self.err(self.cur(), "Expected time after " + self.cur().literal)
            return String()
        var t = pk.literal.copy()
        self.next_token()
        var pk2 = self.peek()
        if pk2.type in ["MILLISECONDS", "SECONDS", "MINUTES"]:
            t += pk2.literal
            self.next_token()
        else:
            t += "s"
        return t^

    def parse_repeat(mut self) -> String:
        var pk = self.peek()
        if pk.type == "NUMBER":
            var c = pk.literal.copy()
            self.next_token()
            return c^
        return String("1")

    def parse_keypress(mut self, ty: String) -> TapeCommand:
        var cmd = TapeCommand(ty, String(), String())
        cmd.options = self.parse_speed()
        cmd.args = self.parse_repeat()
        return cmd^

    def parse(mut self) -> List[TapeCommand]:
        var cmds = List[TapeCommand]()
        while self.cur().type != "EOF":
            if self.cur().type == "COMMENT":
                self.next_token()
                continue
            var batch = self.parse_command()
            for c in batch:
                cmds.append(c.copy())
            self.next_token()
        return cmds^

    def parse_command(mut self) -> List[TapeCommand]:
        var out = List[TapeCommand]()
        var ty = self.cur().type
        if ty in [
            "SPACE",
            "BACKSPACE",
            "DELETE",
            "INSERT",
            "ENTER",
            "ESCAPE",
            "TAB",
            "DOWN",
            "LEFT",
            "RIGHT",
            "UP",
            "PAGE_UP",
            "PAGE_DOWN",
            "SCROLL_UP",
            "SCROLL_DOWN",
            "HOME",
            "END",
        ]:
            out.append(self.parse_keypress(ty))
        elif ty == "SET":
            out.append(self.parse_set())
        elif ty == "OUTPUT":
            out.append(self.parse_output())
        elif ty == "SLEEP":
            var c = TapeCommand("SLEEP", String(), self.parse_time())
            out.append(c^)
        elif ty == "TYPE":
            out.append(self.parse_type_like("TYPE"))
        elif ty == "COPY":
            out.append(self.parse_type_like("COPY"))
        elif ty == "PASTE":
            out.append(TapeCommand("PASTE", String(), String()))
        elif ty == "CTRL":
            out.append(self.parse_ctrl())
        elif ty == "ALT":
            out.append(self.parse_alt_like("ALT"))
        elif ty == "SHIFT":
            out.append(self.parse_alt_like("SHIFT"))
        elif ty == "HIDE":
            out.append(TapeCommand("HIDE", String(), String()))
        elif ty == "SHOW":
            out.append(TapeCommand("SHOW", String(), String()))
        elif ty == "REQUIRE":
            var rc = TapeCommand("REQUIRE", String(), String())
            var pk = self.peek()
            if pk.type != "STRING":
                self.err(pk, self.cur().literal + " expects one string")
            rc.args = pk.literal
            self.next_token()
            out.append(rc^)
        elif ty == "WAIT":
            out.append(self.parse_wait())
        elif ty == "SOURCE":
            var sc = TapeCommand("SOURCE", String(), String())
            var pk2 = self.peek()
            if pk2.type != "STRING":
                self.err(self.cur(), "Expected path after Source")
                self.next_token()
            else:
                sc.args = pk2.literal
                self.next_token()
            out.append(sc^)
        elif ty == "SCREENSHOT":
            var sc2 = TapeCommand("SCREENSHOT", String(), String())
            var pk3 = self.peek()
            if pk3.type != "STRING":
                self.err(self.cur(), "Expected path after Screenshot")
                self.next_token()
            else:
                if not pk3.literal.endswith(".png"):
                    self.err(pk3, "Expected file with .png extension")
                sc2.args = pk3.literal
                self.next_token()
            out.append(sc2^)
        elif ty == "ENV":
            var ec = TapeCommand("ENV", self.peek().literal, String())
            self.next_token()
            var pk4 = self.peek()
            if pk4.type != "STRING":
                self.err(pk4, self.cur().literal + " expects string")
            ec.args = pk4.literal
            self.next_token()
            out.append(ec^)
        else:
            self.err(self.cur(), "Invalid command: " + self.cur().literal)
            out.append(TapeCommand("ILLEGAL", String(), String()))
        return out^

    def parse_wait(mut self) -> TapeCommand:
        var cmd = TapeCommand("WAIT", String(), "Line")
        if self.peek().type == "+":
            self.next_token()
            var pk = self.peek()
            if pk.type != "STRING" or (pk.literal != "Line" and pk.literal != "Screen"):
                self.err(pk, "Wait+ expects Line or Screen")
                return cmd^
            cmd.args = pk.literal
            self.next_token()
        cmd.options = self.parse_speed()
        if cmd.options.byte_length() > 0:
            var dur = parse_duration_ms(cmd.options)
            if dur <= 0:
                self.err(self.peek(), "Wait expects positive duration")
                return cmd^
        var pk2 = self.peek()
        if pk2.type == "REGEX":
            self.next_token()
            cmd.args += " " + self.cur().literal
        return cmd^

    def parse_ctrl(mut self) -> TapeCommand:
        var args = List[String]()
        var in_chain = True
        while self.peek().type == "+":
            self.next_token()
            var pk = self.peek()
            var kw = keyword_type(pk.literal)
            if kw == "ALT" or kw == "SHIFT":
                if not in_chain:
                    self.err(self.cur(), "Modifiers must come before other characters")
                    args = List[String]()
                    continue
                args.append(pk.literal)
                self.next_token()
                continue
            in_chain = False
            var valid = pk.type in [
                "ENTER",
                "SPACE",
                "BACKSPACE",
                "-",
                "@",
                "[",
                "]",
                "^",
                "\\",
                "LEFT",
                "RIGHT",
                "UP",
                "DOWN",
            ] or (pk.type == "STRING" and pk.literal.byte_length() == 1)
            if valid:
                args.append(pk.literal)
            else:
                self.err(self.cur(), "Not a valid modifier")
                self.err(self.cur(), "Invalid control argument: " + self.cur().literal)
            self.next_token()
        if len(args) == 0:
            self.err(
                self.cur(),
                "Expected control character with args, got " + self.cur().literal,
            )
        return TapeCommand("CTRL", String(), " ".join(args))

    def parse_alt_like(mut self, ty: String) -> TapeCommand:
        var cmd = TapeCommand(ty, String(), String())
        if self.peek().type == "+":
            self.next_token()
            var pk = self.peek()
            if pk.type in ["STRING", "ENTER", "[", "]", "TAB"]:
                cmd.args = pk.literal
                self.next_token()
                return cmd^
        var what = "alt" if ty == "ALT" else "shift"
        self.err(
            self.cur(), "Expected " + what + " character, got " + self.cur().literal
        )
        return cmd^

    def parse_output(mut self) -> TapeCommand:
        var cmd = TapeCommand("OUTPUT", String(), String())
        var pk = self.peek()
        if pk.type != "STRING":
            self.err(self.cur(), "Expected file path after output")
            return cmd^
        var dot = pk.literal.rfind(".").or_else(-1)
        var slash = pk.literal.rfind("/").or_else(-1)
        if dot > slash and dot >= 0:
            cmd.options = String(pk.literal[byte=dot:])
        else:
            cmd.options = ".png"
            if not pk.literal.endswith("/"):
                self.err(pk, "Expected folder with trailing slash")
        cmd.args = pk.literal
        self.next_token()
        return cmd^

    def parse_set(mut self) -> TapeCommand:
        var cmd = TapeCommand("SET", String(), String())
        var pk = self.peek()
        if _is_setting(pk.type):
            cmd.options = pk.literal
        else:
            self.err(pk, "Unknown setting: " + pk.literal)
        self.next_token()
        var cur_ty = self.cur().type
        if cur_ty == "WAIT_TIMEOUT":
            cmd.args = self.parse_time()
        elif cur_ty == "WAIT_PATTERN":
            cmd.args = self.peek().literal
            self.next_token()
        elif cur_ty == "LOOP_OFFSET":
            cmd.args = self.peek().literal + "%"
            self.next_token()
            if self.peek().type == "%":
                self.next_token()
        elif cur_ty == "TYPING_SPEED":
            cmd.args = self.peek().literal
            self.next_token()
            var pk2 = self.peek()
            if pk2.type in ["MILLISECONDS", "SECONDS"]:
                cmd.args += pk2.literal
                self.next_token()
            elif cmd.options == "TypingSpeed":
                cmd.args += "s"
        elif cur_ty == "WINDOW_BAR":
            cmd.args = self.peek().literal
            self.next_token()
            if not _valid_window_bar(cmd.args):
                self.err(self.cur(), cmd.args + " is not a valid bar style.")
        elif cur_ty == "MARGIN_FILL":
            cmd.args = self.peek().literal
            self.next_token()
            if cmd.args.startswith("#"):
                var hex_ok = cmd.args.byte_length() == 7
                if hex_ok:
                    for cp in String(cmd.args[byte=1:]).codepoint_slices():
                        var cb = String(cp).as_bytes()[0]
                        var ok = (
                            (cb >= 48 and cb <= 57)
                            or (cb >= 65 and cb <= 70)
                            or (cb >= 97 and cb <= 102)
                        )
                        if not ok:
                            hex_ok = False
                if not hex_ok:
                    self.err(self.cur(), '"' + cmd.args + '" is not a valid color.')
        elif cur_ty == "CURSOR_BLINK":
            cmd.args = self.peek().literal
            self.next_token()
            if self.cur().type != "BOOLEAN":
                self.err(self.cur(), "expected boolean value.")
        else:
            cmd.args = self.peek().literal
            self.next_token()
        return cmd^

    def parse_type_like(mut self, ty: String) -> TapeCommand:
        var cmd = TapeCommand(ty, String(), String())
        if ty == "TYPE":
            cmd.options = self.parse_speed()
        var pk = self.peek()
        if pk.type != "STRING":
            self.err(pk, self.cur().literal + " expects string")
        while self.peek().type == "STRING":
            self.next_token()
            cmd.args += self.cur().literal
            if self.peek().type == "STRING":
                cmd.args += " "
        return cmd^


def _is_setting(ty: String) -> Bool:
    return ty in [
        "SHELL",
        "FONT_FAMILY",
        "FONT_SIZE",
        "LETTER_SPACING",
        "LINE_HEIGHT",
        "FRAMERATE",
        "TYPING_SPEED",
        "THEME",
        "PLAYBACK_SPEED",
        "HEIGHT",
        "WIDTH",
        "ROWS",
        "COLUMNS",
        "PADDING",
        "LOOP_OFFSET",
        "MARGIN_FILL",
        "MARGIN",
        "WINDOW_BAR",
        "WINDOW_BAR_SIZE",
        "BORDER_RADIUS",
        "CURSOR_BLINK",
        "WAIT_TIMEOUT",
        "WAIT_PATTERN",
    ]


def _valid_window_bar(w: String) -> Bool:
    return w in ["", "Colorful", "ColorfulRight", "Rings", "RingsRight"]


def parse_duration_ms(s: String) -> Int:
    """Go time.ParseDuration subset -> milliseconds (-1 on failure)."""
    var t = String(s).strip()
    if t.byte_length() == 0:
        return -1
    try:
        if t.endswith("ms"):
            return Int(Float64(String(t[byte = 0 : t.byte_length() - 2])))
        if t.endswith("s"):
            return Int(Float64(String(t[byte = 0 : t.byte_length() - 1])) * 1000.0)
        if t.endswith("m"):
            return Int(Float64(String(t[byte = 0 : t.byte_length() - 1])) * 60000.0)
        return Int(Float64(t) * 1000.0)
    except:
        return -1


def parse_tape(text: String) -> Tuple[List[TapeCommand], List[TapeError]]:
    """VHS-001: lex + parse a tape into commands and errors."""
    var toks = lex_tape(text)
    var p = TapeParser(toks^)
    var cmds = p.parse()
    return (cmds^, p.errors.copy())
