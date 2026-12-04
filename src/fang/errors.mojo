"""tui.fang.errors: the plain-profile error renderer (CLI-190..195, 120/121).

`title_first_word` is ASCII-only for now: Go's Unicode title casing needs
case tables that are not ported yet (non-ASCII first words pass through
unchanged).
"""

from tui.fang.core import is_usage_error
from tui.term.width import WidthTables, string_width


def _is_space(c: Int) -> Bool:
    return c == 32 or c == 9 or c == 10 or c == 13


def title_first_word(s: String) -> String:
    """Title-case the first whitespace-delimited word: after every '-' and at
    the first letter of each hyphen segment, upper-case it and lower-case the
    rest of the segment (golden unit/title_first_word.json, ASCII subset)."""
    var bytes = s.as_bytes()
    var n = len(bytes)
    var i = 0
    while i < n and _is_space(Int(bytes[i])):
        i += 1
    var out = String(s[byte=0:i])
    var seen_letter = False
    while i < n and not _is_space(Int(bytes[i])):
        var c = Int(bytes[i])
        if c == 45:  # '-' starts a new segment
            seen_letter = False
            out += "-"
        elif c >= 65 and c <= 90:
            if seen_letter:
                out += chr(c + 32)
            else:
                out += chr(c)
                seen_letter = True
        elif c >= 97 and c <= 122:
            if seen_letter:
                out += chr(c)
            else:
                out += chr(c - 32)
                seen_letter = True
        elif c >= 128:
            return s  # non-ASCII word: unchanged (see module docstring)
        else:
            out += chr(c)
        i += 1
    out += String(s[byte=i:])
    return out


def _pieces(word: String) -> List[String]:
    """Split after each '-' (ansi.Wrap breakpoints), keeping the hyphen."""
    var out = List[String]()
    var cur = String()
    for cp in word.codepoint_slices():
        cur += cp
        if cp == "-":
            out.append(cur)
            cur = String()
    if cur != "" or len(out) == 0:
        out.append(cur)
    return out^


def _wrap_line(t: WidthTables, line: String, width: Int) -> List[String]:
    """Greedy wrap of one line at `width` cells: break at spaces and after
    hyphens, hard-split anything still too wide."""
    var out = List[String]()
    var cur = String()
    var cur_w = 0
    var first_word = True
    var body = line
    # Leading spaces are kept as-is (indentation survives wrapping).
    var lead = 0
    for cp in line.codepoint_slices():
        if cp == " ":
            lead += 1
        else:
            break
    if lead > 0 and lead < line.count_codepoints():
        cur = String(" ") * lead
        cur_w = lead
        body = String(line[byte=lead:])
    for w in body.split(" "):
        var space = not first_word
        first_word = False
        for piece in _pieces(String(w)):
            var pw = string_width(t, piece)
            var extra = 1 if (space and cur_w > 0) else 0
            if cur_w + extra + pw <= width:
                if extra == 1:
                    cur += " "
                cur += piece
                cur_w += extra + pw
            else:
                if cur_w > 0 or space:
                    out.append(cur)
                cur = String()
                cur_w = 0
                var rest = piece
                while string_width(t, rest) > width:
                    var head = String()
                    var hw = 0
                    var tail = String()
                    var done = False
                    for cp in rest.codepoint_slices():
                        var cw = string_width(t, String(cp))
                        if not done and hw + cw <= width:
                            head += cp
                            hw += cw
                        else:
                            done = True
                            tail += cp
                    if head == "":
                        break
                    out.append(head)
                    rest = tail
                cur = rest
                cur_w = string_width(t, rest)
            space = False
    out.append(cur)
    return out^


def render_error(message: String, width: Int) -> String:
    """CLI-191..193 without colour: header block, wrapped padded text, blank
    line, and the usage hint for usage errors."""
    var text = title_first_word(message + ".").replace("\t", "    ")
    var inner = width - 4
    var t = WidthTables()
    var out = String(" ") * 10 + "\n   ERROR  \n" + String(" ") * 10 + "\n"
    for raw in text.split("\n"):
        if inner <= 0:
            out += "  " + String(raw) + "\n"
            continue
        for ln in _wrap_line(t, String(raw), inner):
            var pad = inner - string_width(t, ln)
            out += "  " + ln + String(" ") * (pad if pad > 0 else 0) + "\n"
    out += "\n"
    if is_usage_error(message):
        out += "  Try --help for usage.\n\n"
    return out
