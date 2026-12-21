"""tui.sequin.explain — human-readable ANSI sequences (SEQ-001..).

Port of upstream sequin's `process` loop and handler tables
(handlers.go and friends), rendered as plain text: the kind label is
right-aligned in width 4 like the upstream lipgloss style, followed by
the (trimmed, Go-quoted) sequence, `: `, and the explanation. Colour
styling is dropped (upstream strips it off-tty anyway via colorprofile).
"""

from tui.term.seq import MISSING_PARAM, SeqParser, STATE_NORMAL, decode_sequence

comptime UNKNOWN = "Unknown"
comptime ERR_UNHANDLED = "TODO: unhandled sequence"
comptime ERR_INVALID = "invalid sequence"


def _hex2u(b: Int) -> String:
    var digits = String("0123456789ABCDEF")
    var hi = (b >> 4) & 15
    var lo = b & 15
    var h = String(digits[byte = hi : hi + 1])
    var l = String(digits[byte = lo : lo + 1])
    return h + l


def _hex2(b: Int) -> String:
    var digits = String("0123456789abcdef")
    var hi = (b >> 4) & 15
    var lo = b & 15
    var h = String(digits[byte = hi : hi + 1])
    var l = String(digits[byte = lo : lo + 1])
    return h + l


def go_quote_content(seq: List[UInt8]) -> String:
    """Go `%q` of the bytes, without the surrounding quotes."""
    var out = String()
    for b in seq:
        var c = Int(b)
        if c == 34:
            out += '\\"'
        elif c == 92:
            out += "\\\\"
        elif c == 7:
            out += "\\a"
        elif c == 8:
            out += "\\b"
        elif c == 12:
            out += "\\f"
        elif c == 10:
            out += "\\n"
        elif c == 13:
            out += "\\r"
        elif c == 9:
            out += "\\t"
        elif c == 11:
            out += "\\v"
        elif c >= 0x20 and c < 0x7F:
            out += chr(c)
        else:
            out += "\\x" + _hex2(c)
    return out^


def _trim_prefix(s: String, prefix: String) -> String:
    if s.startswith(prefix):
        var t = String(s[byte = prefix.byte_length() :])
        return t^
    return s.copy()


def _trim_suffix(s: String, suffix: String) -> String:
    if s.endswith(suffix) and s.byte_length() >= suffix.byte_length():
        var t = String(s[byte = 0 : s.byte_length() - suffix.byte_length()])
        return t^
    return s.copy()


def trim_sequence(seq: List[UInt8]) -> String:
    """The seqPrint trimming (introducers/terminators off the quoted form)."""
    var s = go_quote_content(seq)
    s = _trim_prefix(s, "\\x9b")
    s = _trim_prefix(s, "\\x1b[")
    s = _trim_prefix(s, "\\x90")
    s = _trim_prefix(s, "\\x1bP")
    s = _trim_prefix(s, "\\x9d")
    s = _trim_prefix(s, "\\x1b]")
    var is_bel = len(seq) == 1 and Int(seq[0]) == 7
    if not is_bel:
        s = _trim_suffix(s, "\\a")
    s = _trim_prefix(s, "\\x98")
    s = _trim_prefix(s, "\\x1bX")
    s = _trim_prefix(s, "\\x9e")
    s = _trim_prefix(s, "\\x1b^")
    s = _trim_prefix(s, "\\x9f")
    s = _trim_prefix(s, "\\x1b_")
    var is_esc = len(seq) == 1 and Int(seq[0]) == 0x1B
    if not is_esc:
        s = _trim_prefix(s, "\\x1b")
    var is_st = len(seq) == 1 and Int(seq[0]) == 0x9C
    if not is_st:
        s = _trim_suffix(s, "\\x9c")
    s = _trim_suffix(s, "\\x1b\\\\")
    return s^


def _kind_label(kind: String) -> String:
    """Right-aligned width-4 kind + margin space (theme.go)."""
    var k = kind.copy()
    while k.byte_length() < 4:
        var padded = " " + k.copy()
        k = padded^
    return k + " "


def _p(p: SeqParser, i: Int, default: Int) -> Tuple[Int, Bool]:
    """(value, present) mirroring upstream `p.Param(i, default)`."""
    if i < 0 or i >= p.params_len:
        return (default, False)
    var v = p.param_vals[i]
    if v == MISSING_PARAM:
        return (default, False)
    return (v, True)


def _default1(i: Int) -> Int:
    return 1 if i == 0 else i


def _basic_color(i: Int) -> String:
    if i == 0:
        return "Black"
    if i == 1:
        return "Red"
    if i == 2:
        return "Green"
    if i == 3:
        return "Yellow"
    if i == 4:
        return "Blue"
    if i == 5:
        return "Magenta"
    if i == 6:
        return "Cyan"
    return "White"


def _palette_hex(n: Int) -> String:
    """Standard xterm 256-palette RGB as #RRGGBB."""
    var base = List[UInt8]()
    # First 16 are theme-dependent upstream; use the common xterm values.
    var table = List[String]()
    table.append("#000000")
    table.append("#800000")
    table.append("#008000")
    table.append("#808000")
    table.append("#000080")
    table.append("#800080")
    table.append("#008080")
    table.append("#C0C0C0")
    table.append("#808080")
    table.append("#FF0000")
    table.append("#00FF00")
    table.append("#FFFF00")
    table.append("#0000FF")
    table.append("#FF00FF")
    table.append("#00FFFF")
    table.append("#FFFFFF")
    _ = base
    if n < 16:
        return table[n].copy()
    if n >= 232:
        var v = 8 + (n - 232) * 10
        return "#" + _hex2u(v) + _hex2u(v) + _hex2u(v)
    var m = n - 16
    var levels = List[Int]()
    levels.append(0)
    levels.append(95)
    levels.append(135)
    levels.append(175)
    levels.append(215)
    levels.append(255)
    return (
        "#"
        + _hex2u(levels[m // 36])
        + _hex2u(levels[(m // 6) % 6])
        + _hex2u(levels[m % 6])
    )


# --- SGR colour reading (sgr.go readColor/getColorLabel) ---------------------


struct SeqColor(Copyable, Movable):
    var mode: Int  # 0 none, 5 indexed, 2 rgb
    var r: Int
    var g: Int
    var b: Int

    def __init__(out self):
        self.mode = 0
        self.r = 0
        self.g = 0
        self.b = 0


def _read_color(p: SeqParser, start: Int) -> Tuple[SeqColor, Int]:
    """Read an SGR extended colour at `start` (the 38/48/58 itself is at
    start-1's next). Returns (color, params consumed after the 38)."""
    var c = SeqColor()
    var mode_at = _p(p, start, 0)
    if not mode_at[1]:
        return (c^, 0)
    if mode_at[0] == 5:
        var v = _p(p, start + 1, 0)
        c.mode = 5
        c.r = v[0]
        return (c^, 2)
    if mode_at[0] == 2:
        # Colon form may carry colorspace/id sub-params (58:2::r:g:b):
        # skip missing markers, then take r, g, b.
        var vals = List[Int]()
        var i = start + 1
        while i < p.params_len and len(vals) < 3:
            var pv = _p(p, i, 0)
            if pv[1]:
                vals.append(pv[0])
            i += 1
        c.mode = 2
        if len(vals) > 0:
            c.r = vals[0]
        if len(vals) > 1:
            c.g = vals[1]
        if len(vals) > 2:
            c.b = vals[2]
        return (c^, i - start)
    return (c^, 0)


def _color_type(c: SeqColor) -> String:
    if c.mode == 5:
        return "ANSI256"
    if c.mode == 2:
        return "24-bit RGB"
    return UNKNOWN


def _color_label(c: SeqColor) -> String:
    if c.mode == 0:
        return ""
    if c.mode == 5:
        var n = c.r
        if n < 8:
            return String(n) + " (" + _basic_color(n) + ")"
        if n < 16:
            var nm = _basic_color(n - 8)
            return String(n) + " (" + nm.lower() + ")"
        return String(n) + " (" + _palette_hex(n) + ")"
    return "#" + _hex2u(c.r) + _hex2u(c.g) + _hex2u(c.b)


def _handle_sgr(p: SeqParser) -> Tuple[String, Bool]:
    """(explanation, is_error). Port of sgr.go handleSgr."""
    if p.params_len == 0:
        return (String("Reset style"), False)
    var out = String()
    var comma = False
    var i = 0
    while i < p.params_len:
        if comma:
            out += ", "
        comma = True
        var v = _p(p, i, 0)[0]
        if v == 0:
            out += "Reset style"
        elif v == 1:
            out += "Bold"
        elif v == 2:
            out += "Faint"
        elif v == 3:
            out += "Italic"
        elif v == 4:
            out += "Underline"
            if p.param_more_at(i) and i + 1 < p.params_len:
                var nxt = _p(p, i + 1, 0)[0]
                if nxt >= 1 and nxt <= 5:
                    i += 1
                    if nxt == 1:
                        out += " (Single)"
                    elif nxt == 2:
                        out += " (Double)"
                    elif nxt == 3:
                        out += " (Curly)"
                    elif nxt == 4:
                        out += " (Dotted)"
                    else:
                        out += " (Dashed)"
        elif v == 5 or v == 6:
            out += "Blink"
        elif v == 7:
            out += "Inverse"
        elif v == 8:
            out += "Invisible"
        elif v == 9:
            out += "Crossed-out"
        elif v == 22:
            out += "Normal intensity"
        elif v == 23:
            out += "No italic"
        elif v == 24:
            out += "No underline"
        elif v == 25:
            out += "No blink"
        elif v == 27:
            out += "No reverse"
        elif v == 28:
            out += "No conceal"
        elif v == 29:
            out += "No crossed-out"
        elif v >= 30 and v <= 37:
            out += "ANSI foreground color: " + _basic_color(v - 30)
        elif v == 38:
            var rc = _read_color(p, i + 1)
            i += rc[1]
            out += _color_type(rc[0]) + " foreground color: " + _color_label(rc[0])
        elif v == 39:
            out += "Default foreground color"
        elif v >= 40 and v <= 47:
            out += "ANSI background color: " + _basic_color(v - 40)
        elif v == 48:
            var rc2 = _read_color(p, i + 1)
            i += rc2[1]
            out += _color_type(rc2[0]) + " background color: " + _color_label(rc2[0])
        elif v == 49:
            out += "Default background color"
        elif v == 58:
            var rc3 = _read_color(p, i + 1)
            i += rc3[1]
            out += _color_type(rc3[0]) + " underline color: " + _color_label(rc3[0])
        elif v == 59:
            out += "Default underline color"
        elif v >= 90 and v <= 97:
            out += "ANSI foreground color: Bright " + _basic_color(v - 90)
        elif v >= 100 and v <= 107:
            out += "ANSI background color: Bright " + _basic_color(v - 100)
        else:
            out += UNKNOWN
        i += 1
    return (out^, False)


# --- remaining CSI handlers ---------------------------------------------------


def _desc_cursor_style(i: Int) -> String:
    if i == 0 or i == 1:
        return "Blinking block"
    if i == 2:
        return "Steady block"
    if i == 3:
        return "Blinking underline"
    if i == 4:
        return "Steady underline"
    if i == 5:
        return "Blinking bar"
    if i == 6:
        return "Steady bar"
    return UNKNOWN


def _handle_cursor(p: SeqParser) -> Tuple[String, Bool]:
    var cnt = _p(p, 0, 1)
    var count = cnt[0] if cnt[1] and cnt[0] > 0 else 1
    var f = p.final_b
    if f == 65:
        return ("Cursor up " + String(_default1(count)), False)
    if f == 66:
        return ("Cursor down " + String(_default1(count)), False)
    if f == 67:
        return ("Cursor right " + String(_default1(count)), False)
    if f == 68:
        return ("Cursor left " + String(_default1(count)), False)
    if f == 69:
        return ("Cursor next line " + String(_default1(count)), False)
    if f == 70:
        return ("Cursor previous line " + String(_default1(count)), False)
    if f == 72:
        var row = _p(p, 0, 1)
        var col = _p(p, 1, 1)
        var r = row[0] if row[1] and row[0] > 0 else 1
        var c = col[0] if col[1] and col[0] > 0 else 1
        return (
            "Set cursor position row=" + String(r) + " col=" + String(c),
            False,
        )
    if f == 110:
        if count != 6:
            return (String(ERR_INVALID), True)
        if p.prefix_b == 63:
            return (String("Request extended cursor position"), False)
        return (String("Request cursor position"), False)
    if f == 115:
        return (String("Save cursor position"), False)
    if f == 117:
        return (String("Restore cursor position"), False)
    if f == 113:
        return ("Set cursor style " + _desc_cursor_style(count), False)
    return (String(ERR_UNHANDLED), True)


def _handle_screen(p: SeqParser) -> Tuple[String, Bool]:
    var cnt = _p(p, 0, 0)
    var count = cnt[0] if cnt[1] else 0
    if p.final_b == 74:
        if count == 0:
            return (String("Erase screen bellow"), False)
        if count == 1:
            return (String("Erase screen above"), False)
        if count == 2:
            return (String("Erase entire screen"), False)
        if count == 3:
            return (String("Erase entire display"), False)
    if p.final_b == 114:
        var top = _p(p, 0, 1)
        var bot = _p(p, 1, 0)
        var t = top[0] if top[1] else 1
        var b = bot[0] if bot[1] else 0
        return (
            "Set scrolling region to top=" + String(t) + " bottom=" + String(b),
            False,
        )
    return (String(ERR_UNHANDLED), True)


def _handle_line(p: SeqParser) -> Tuple[String, Bool]:
    var cnt = _p(p, 0, 0)
    var count = cnt[0] if cnt[1] else 0
    if p.final_b == 75:
        if count == 0:
            return (String("Erase line right"), False)
        if count == 1:
            return (String("Erase line left"), False)
        if count == 2:
            return (String("Erase entire line"), False)
    elif p.final_b == 76:
        return ("Insert " + String(_default1(count)) + " blank lines", False)
    elif p.final_b == 77:
        return ("Delete " + String(_default1(count)) + " lines", False)
    elif p.final_b == 83:
        return ("Scroll up " + String(_default1(count)) + " lines", False)
    elif p.final_b == 84:
        return ("Scroll down " + String(_default1(count)) + " lines", False)
    return (String(ERR_UNHANDLED), True)


def _mode_desc(m: Int) -> String:
    if m == 1:
        return "cursor keys"
    if m == 25:
        return "cursor visibility"
    if m == 1000:
        return "show mouse"
    if m == 1001:
        return "mouse hilite"
    if m == 1002:
        return "mouse cell motion"
    if m == 1003:
        return "mouse all motion"
    if m == 1004:
        return "report focus"
    if m == 1006:
        return "mouse SGR ext"
    if m == 1049:
        return "altscreen"
    if m == 2004:
        return "bracketed paste"
    if m == 2026:
        return "synchronized output"
    if m == 2027:
        return "grapheme clustering"
    if m == 9001:
        return "win32 input"
    return UNKNOWN


def _handle_mode(p: SeqParser) -> Tuple[String, Bool]:
    var cnt = _p(p, 0, 0)
    var mode = _mode_desc(cnt[0] if cnt[1] else 0)
    var priv = "private " if p.prefix_b == 63 else ""
    if p.final_b == 112:
        return ("Request " + priv + 'mode "' + mode + '"', False)
    if p.final_b == 104:
        return ("Enable " + priv + 'mode "' + mode + '"', False)
    if p.final_b == 108:
        return ("Disable " + priv + 'mode "' + mode + '"', False)
    return (String(ERR_UNHANDLED), True)


def _kitty_flags(flag: Int) -> String:
    var parts = List[String]()
    if flag & 1 != 0:
        parts.append("Disambiguate escape codes")
    if flag & 2 != 0:
        parts.append("Report event types")
    if flag & 4 != 0:
        parts.append("Report alternate keys")
    if flag & 8 != 0:
        parts.append("Report all keys as escape codes")
    if flag & 16 != 0:
        parts.append("Report associated text")
    return ", ".join(parts)


def _handle_kitty(p: SeqParser) -> Tuple[String, Bool]:
    var first_at = _p(p, 0, 0)
    var first = first_at[0] if first_at[1] else 0
    if p.prefix_b == 63:
        return (String("Request Kitty keyboard"), False)
    if p.prefix_b == 62:
        if first == 0:
            return (String("Disable Kitty keyboard"), False)
        return ('Push "' + _kitty_flags(first) + '" Kitty keyboard flag', False)
    if p.prefix_b == 60:
        return ("Pop " + String(first) + " Kitty keyboard flags", False)
    if p.prefix_b == 61:
        var second = _p(p, 1, 0)
        if second[1]:
            var md = UNKNOWN + " mode"
            if second[0] == 1:
                md = "Set given flags and unset all others"
            elif second[0] == 2:
                md = "Set given flags and keep existing flags unchanged"
            elif second[0] == 3:
                md = "Unset given flags and keep existing flags unchanged"
            return (
                'Set "'
                + _kitty_flags(first)
                + '" Kitty keyboard flags to "'
                + md
                + '"',
                False,
            )
    return (String(ERR_UNHANDLED), True)


def _handle_xt(p: SeqParser) -> Tuple[String, Bool]:
    var cnt = _p(p, 0, 0)
    if cnt[1] and cnt[0] != 0:
        return (String(ERR_INVALID), True)
    return (String("Request XT Version"), False)


def _explain_csi(mut p: SeqParser) -> Tuple[String, Bool]:
    """Dispatch per handlers.go csiHandlers; (text, is_error)."""
    var f = p.final_b
    if f == 109:
        return _handle_sgr(p^)
    if f == 99 and p.prefix_b == 0 and p.intermed_b == 0:
        return (String("Request primary device attributes"), False)
    if f == 117 and p.prefix_b != 0:
        return _handle_kitty(p^)
    if f == 65 or f == 66 or f == 67 or f == 68 or f == 69 or f == 70:
        return _handle_cursor(p^)
    if f == 72 or f == 115 or f == 110:
        return _handle_cursor(p^)
    if f == 117 and p.prefix_b == 0 and p.intermed_b == 0:
        return _handle_cursor(p^)
    if f == 113 and p.intermed_b == 32:
        return _handle_cursor(p^)
    if f == 114:
        return _handle_screen(p^)
    if f == 74:
        return _handle_screen(p^)
    if f == 75 or f == 76 or f == 77 or f == 83 or f == 84:
        return _handle_line(p^)
    if f == 112 and p.intermed_b == 36:
        return _handle_mode(p^)
    if f == 104 or f == 108:
        return _handle_mode(p^)
    if f == 113 and p.prefix_b == 62:
        return _handle_xt(p^)
    return (String(ERR_UNHANDLED), True)


# --- OSC/DCS/ESC handlers -------------------------------------------------------


def _split_semis(data: List[UInt8]) -> List[String]:
    var out = List[String]()
    var cur = List[UInt8]()
    for b in data:
        if Int(b) == 59:
            out.append(String(unsafe_from_utf8=Span[UInt8](cur)))
            cur = List[UInt8]()
        else:
            cur.append(b)
    out.append(String(unsafe_from_utf8=Span[UInt8](cur)))
    return out^


def _b64_decode(s: String) -> Tuple[String, Bool]:
    """Base64 decode (std alphabet, padding required-ish); (text, ok)."""
    var table = String(
        "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    )
    var vals = List[Int]()
    var bs = s.as_bytes()
    var i = 0
    while i < len(bs):
        var b = Int(bs[i])
        if b == 61:
            break
        if b == 32 or b == 10 or b == 13:
            i += 1
            continue
        var at = -1
        for k in range(table.byte_length()):
            if Int(table.as_bytes()[k]) == b:
                at = k
                break
        if at < 0:
            return (String(), False)
        vals.append(at)
        i += 1
    var out = List[UInt8]()
    var j = 0
    while j + 4 <= len(vals):
        var n = (vals[j] << 18) | (vals[j + 1] << 12) | (vals[j + 2] << 6) | vals[j + 3]
        out.append(UInt8((n >> 16) & 255))
        out.append(UInt8((n >> 8) & 255))
        out.append(UInt8(n & 255))
        j += 4
    var rem = len(vals) - j
    if rem == 2:
        var n2 = (vals[j] << 18) | (vals[j + 1] << 12)
        out.append(UInt8((n2 >> 16) & 255))
    elif rem == 3:
        var n3 = (vals[j] << 18) | (vals[j + 1] << 12) | (vals[j + 2] << 6)
        out.append(UInt8((n3 >> 16) & 255))
        out.append(UInt8((n3 >> 8) & 255))
    elif rem == 1:
        return (String(), False)
    return (String(unsafe_from_utf8=Span[UInt8](out)), True)


def _from_hex(s: String) -> Tuple[String, Bool]:
    var bs = s.as_bytes()
    if len(bs) % 2 != 0:
        return (String(), False)
    var out = List[UInt8]()
    var i = 0
    while i < len(bs):
        var hi = _hex_val(Int(bs[i]))
        var lo = _hex_val(Int(bs[i + 1]))
        if hi < 0 or lo < 0:
            return (String(), False)
        out.append(UInt8(hi * 16 + lo))
        i += 2
    return (String(unsafe_from_utf8=Span[UInt8](out)), True)


def _hex_val(c: Int) -> Int:
    if c >= 48 and c <= 57:
        return c - 48
    if c >= 97 and c <= 102:
        return c - 87
    if c >= 65 and c <= 70:
        return c - 55
    return -1


def _bytes_of(s: String) -> List[UInt8]:
    var out = List[UInt8]()
    for b in s.as_bytes():
        out.append(b)
    return out^


def _go_q(s: String) -> String:
    """Go %q with quotes."""
    return '"' + go_quote_content(_bytes_of(s)) + '"'


def _explain_osc(p: SeqParser) -> Tuple[String, Bool]:
    var parts = _split_semis(p.data)
    var cmd = p.osc_cmd
    if cmd == 0 or cmd == 1 or cmd == 2:
        if len(parts) != 2:
            return (String(ERR_INVALID), True)
        if cmd == 0:
            return ("Set icon name and window title to " + _go_q(parts[1]), False)
        if cmd == 1:
            return ("Set icon name to " + _go_q(parts[1]), False)
        return ("Set window title to " + _go_q(parts[1]), False)
    if cmd == 7:
        if len(parts) != 2:
            return (String(ERR_INVALID), True)
        var path = parts[1]
        if not path.startswith("file://"):
            return (String(ERR_INVALID), True)
        var rest = String(path[byte=7:])
        var slash = rest.find("/").or_else(-1)
        if slash < 0:
            return (String(ERR_INVALID), True)
        var host = String(rest[byte = 0 : slash.value()])
        var pth = String(rest[byte = slash.value() :])
        return (
            "Set working directory to " + pth + " (on " + host + ")",
            False,
        )
    if cmd == 8:
        if len(parts) != 3:
            return (String(ERR_INVALID), True)
        var opts = List[String]()
        for o in parts[1].split(":"):
            opts.append(String(o))
        return ("Set hyperlink, " + ", ".join(opts) + " to " + _go_q(parts[2]), False)
    if cmd == 9:
        if len(parts) != 2:
            return (String(ERR_INVALID), True)
        return ("Notify " + _go_q(parts[1]), False)
    if cmd == 10 or cmd == 11 or cmd == 12:
        if len(parts) != 2:
            return (String(ERR_INVALID), True)
        var buf = String("Request") if parts[1] == "?" else String("Set")
        if cmd == 10:
            buf += " foreground color"
        elif cmd == 11:
            buf += " background color"
        else:
            buf += " cursor color"
        if parts[1] == "?":
            buf += " to " + parts[1]
        return (buf^, False)
    if cmd == 22:
        if len(parts) != 2:
            return (String(ERR_INVALID), True)
        return ("Set pointer shape to " + _go_q(parts[1]), False)
    if cmd == 52:
        if len(parts) != 3:
            return (String(ERR_INVALID), True)
        var name = String()
        if parts[1] == "c":
            name = "system"
        elif parts[1] == "p":
            name = "primary"
        if parts[2] == "?":
            return ('Request "' + name + '" clipboard', False)
        var dec = _b64_decode(parts[2])
        if not dec[1]:
            return (String("illegal base64 data"), True)
        return ('Set clipboard "' + name + '" to ' + _go_q(dec[0]), False)
    if cmd == 110 or cmd == 111 or cmd == 112:
        if len(parts) != 1:
            return (String(ERR_INVALID), True)
        if cmd == 110:
            return (String("Reset foreground color"), False)
        if cmd == 111:
            return (String("Reset background color"), False)
        return (String("Reset cursor color"), False)
    if cmd == 133:
        if len(parts) < 2 or parts[1].byte_length() != 1:
            return (String(ERR_INVALID), True)
        var c = parts[1]
        if c == "A":
            return (String("Prompt start"), False)
        if c == "B":
            return (String("Command start"), False)
        if c == "C":
            return (String("Command executed"), False)
        if c == "D":
            var buf2 = String("Command finished")
            if len(parts) > 2 and parts[2].byte_length() > 1:
                buf2 += ", exit code: " + parts[2]
            return (buf2^, False)
        return (String(ERR_INVALID), True)
    return (String(ERR_UNHANDLED), True)


def _explain_dcs(p: SeqParser) -> Tuple[String, Bool]:
    # termcap: DCS + q ... with intermed '+'.
    if p.final_b == 113 and p.intermed_b == 43:
        if len(p.data) == 0:
            return (String(ERR_INVALID), True)
        var parts = _split_semis(p.data)
        var caps = List[String]()
        for part in parts:
            if part.byte_length() == 0:
                continue
            var dec = _from_hex(part)
            if not dec[1]:
                return (String("encoding/hex: invalid byte"), True)
            caps.append(dec[0])
        if len(caps) == 0:
            return (String(ERR_INVALID), True)
        return ("Request termcap entry for " + ", ".join(caps), False)
    return (String(ERR_UNHANDLED), True)


def _explain_esc(final_b: Int) -> Tuple[String, Bool]:
    if final_b == 55:
        return (String("Save cursor"), False)
    if final_b == 56:
        return (String("Restore cursor"), False)
    if final_b == 62:
        return (String("Normal Keypad"), False)
    if final_b == 61:
        return (String("Application Keypad"), False)
    if final_b == 92:
        return (String("String terminator"), False)
    return (String(ERR_UNHANDLED), True)


def ctrl_name(b: Int) -> String:
    """C0/C1 control names (main.go ctrlCodes)."""
    if b == 0:
        return "Null"
    if b == 1:
        return "Start of heading"
    if b == 2:
        return "Start of text"
    if b == 3:
        return "End of text"
    if b == 4:
        return "End of transmission"
    if b == 5:
        return "Enquiry"
    if b == 6:
        return "Acknowledge"
    if b == 7:
        return "Bell"
    if b == 8:
        return "Backspace"
    if b == 9:
        return "Horizontal tab"
    if b == 10:
        return "Line feed"
    if b == 11:
        return "Vertical tab"
    if b == 12:
        return "Form feed"
    if b == 13:
        return "Carriage return"
    if b == 14:
        return "Shift out"
    if b == 15:
        return "Shift in"
    if b == 16:
        return "Data link escape"
    if b == 17:
        return "Device control 1"
    if b == 18:
        return "Device control 2"
    if b == 19:
        return "Device control 3"
    if b == 20:
        return "Device control 4"
    if b == 21:
        return "Negative acknowledge"
    if b == 22:
        return "Synchronous idle"
    if b == 23:
        return "End of transmission block"
    if b == 24:
        return "Cancel"
    if b == 25:
        return "End of medium"
    if b == 26:
        return "Substitute"
    if b == 27:
        return "Escape"
    if b == 28:
        return "File separator"
    if b == 29:
        return "Group separator"
    if b == 30:
        return "Record separator"
    if b == 31:
        return "Unit separator"
    if b == 127:
        return "Delete"
    if b == 128:
        return "Padding character"
    if b == 129:
        return "High octet preset"
    if b == 130:
        return "Break permitted here"
    if b == 131:
        return "No break here"
    if b == 132:
        return "Index"
    if b == 133:
        return "Next line"
    if b == 134:
        return "Start of selected area"
    if b == 135:
        return "End of selected area"
    if b == 136:
        return "Character tabulation set"
    if b == 137:
        return "Character tabulation with justification"
    if b == 138:
        return "Line tabulation set"
    if b == 139:
        return "Partial line forward"
    if b == 140:
        return "Partial line backward"
    if b == 141:
        return "Reverse line feed"
    if b == 142:
        return "Single shift 2"
    if b == 143:
        return "Single shift 3"
    if b == 144:
        return "Device control string"
    if b == 145:
        return "Private use 1"
    if b == 146:
        return "Private use 2"
    if b == 147:
        return "Set transmit state"
    if b == 148:
        return "Cancel character"
    if b == 149:
        return "Message waiting"
    if b == 150:
        return "Start of guarded area"
    if b == 151:
        return "End of guarded area"
    if b == 152:
        return "Start of string"
    if b == 153:
        return "Single graphic character introducer"
    if b == 154:
        return "Single character introducer"
    if b == 155:
        return "Control sequence introducer"
    if b == 156:
        return "String terminator"
    if b == 157:
        return "Operating system command"
    if b == 158:
        return "Privacy message"
    if b == 159:
        return "Application program command"
    return ""


# --- the process loop -----------------------------------------------------------


def _classify(seq: List[UInt8]) -> String:
    """Sequence kind from its leading bytes (upstream Has*Prefix)."""
    if len(seq) == 0:
        return ""
    var b0 = Int(seq[0])
    if b0 == 0x9B:
        return "CSI"
    if b0 == 0x90:
        return "DCS"
    if b0 == 0x9D:
        return "OSC"
    if b0 == 0x98:
        return "SOS"
    if b0 == 0x9E:
        return "PM"
    if b0 == 0x9F:
        return "APC"
    if b0 == 0x1B and len(seq) >= 2:
        var b1 = Int(seq[1])
        if b1 == 91:
            return "CSI"
        if b1 == 93:
            return "OSC"
        if b1 == 80:
            return "DCS"
        if b1 == 95:
            return "APC"
        if b1 == 94:
            return "PM"
        if b1 == 88:
            return "SOS"
        return "ESC"
    if b0 == 0x1B:
        return "ESC"
    return ""


def _flush_text(mut buf: List[UInt8], raw: Bool) -> String:
    if len(buf) == 0:
        return String()
    var t = String(unsafe_from_utf8=Span[UInt8](buf))
    buf = List[UInt8]()
    if raw:
        return t^
    return _kind_label("Text") + t + "\n"


def explain_bytes(data: List[UInt8], raw: Bool) -> String:
    """SEQ-001: the sequin `process` loop as plain text (see module doc)."""
    var out = String()
    var text_buf = List[UInt8]()

    var p = SeqParser()
    var state = STATE_NORMAL
    var pos = 0
    while pos < len(data):
        var res = decode_sequence(data, pos, state, p)
        var read = res[0]
        state = res[1]
        var complete = res[2]
        if read <= 0:
            break
        var seq = List[UInt8]()
        for i in range(pos, min(pos + read, len(data))):
            seq.append(data[i])
        pos += read
        if not complete:
            out += _flush_text(text_buf, raw)
            if raw:
                out += go_quote_content(seq)
            else:
                out += _kind_label("") + trim_sequence(seq) + ': Unknown "'
                out += go_quote_content(seq) + '"\n'
            continue
        var kind = _classify(seq)
        var b0 = Int(seq[0])
        var is_text = (
            kind == ""
            and read >= 1
            and not (
                read == 1 and (b0 < 0x20 or b0 == 0x7F or (b0 >= 0x80 and b0 < 0xC0))
            )
        )
        if is_text:
            for b in seq:
                text_buf.append(b)
            continue
        out += _flush_text(text_buf, raw)
        if raw:
            out += go_quote_content(seq)
            continue
        if kind == "CSI":
            var ex = _explain_csi(p)
            out += _kind_label("CSI") + trim_sequence(seq) + ": " + ex[0] + "\n"
        elif kind == "OSC":
            var ex2 = _explain_osc(p)
            out += _kind_label("OSC") + trim_sequence(seq) + ": " + ex2[0] + "\n"
        elif kind == "DCS":
            var ex3 = _explain_dcs(p)
            out += _kind_label("DCS") + trim_sequence(seq) + ": " + ex3[0] + "\n"
        elif kind == "PM":
            out += (
                _kind_label("PM")
                + ": Privacy message "
                + _go_q(trim_sequence(seq))
                + "\n"
            )
        elif kind == "SOS":
            out += (
                _kind_label("SOS")
                + ": Control string "
                + _go_q(trim_sequence(seq))
                + "\n"
            )
        elif kind == "APC":
            out += _kind_label("APC") + trim_sequence(seq) + ": \n"
        elif kind == "ESC":
            if len(seq) == 1:
                out += _kind_label("ESC") + "ESC: Escape\n"
            else:
                var ex4 = _explain_esc(p.final_b if p.final_b != 0 else Int(seq[1]))
                out += _kind_label("ESC") + trim_sequence(seq) + ": " + ex4[0] + "\n"
        elif read == 1 and (b0 < 0x20 or b0 == 0x7F or b0 >= 0x80):
            out += (
                _kind_label("Ctrl") + trim_sequence(seq) + ": " + ctrl_name(b0) + "\n"
            )
        else:
            out += _kind_label("") + trim_sequence(seq) + ': Unknown "'
            out += go_quote_content(seq) + '"\n'
    out += _flush_text(text_buf, raw)
    return out^


def explain_text(text: String, raw: Bool) -> String:
    """SEQ-002: explain a String input (UTF-8 bytes)."""
    return explain_bytes(_bytes_of(text), raw)
