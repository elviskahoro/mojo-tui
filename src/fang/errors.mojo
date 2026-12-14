"""tui.fang.errors: the plain-profile error renderer (CLI-190..195, 120/121).

`title_first_word` is ASCII-only for now: Go's Unicode title casing needs
case tables that are not ported yet (non-ASCII first words pass through
unchanged).
"""

from tui.cobra import CobraError, ErrorKind
from tui.fang.core import is_usage_error
from tui.fang.paint import Painter
from tui.term.cellwidth import cell_width


def _is_space(c: Int) -> Bool:
    return c == 32 or c == 9 or c == 10 or c == 13


def _is_upper(c: Int) -> Bool:
    return (c >= 65 and c <= 90) or (c >= 0xC0 and c <= 0xDE and c != 0xD7)


def _is_lower(c: Int) -> Bool:
    return (c >= 97 and c <= 122) or (c >= 0xE0 and c <= 0xFE and c != 0xF7)


def _to_lower(c: Int) -> Int:
    return c + 32 if _is_upper(c) else c


def _to_upper(c: Int) -> Int:
    return c - 32 if _is_lower(c) else c


def title_first_word(s: String) -> String:
    """Title-case the first whitespace-delimited word: after every '-' and at
    the first cased letter of each hyphen segment, upper-case it and
    lower-case the rest of the segment. Cases ASCII and Latin-1 letters;
    other scripts (CJK) pass through (Unicode tables are not ported)."""
    var out = String()
    var in_word = False
    var done = False
    var seen_letter = False
    for cp in s.codepoint_slices():
        var c = Int(ord(cp))
        if done:
            out += cp
            continue
        var space = c == 32 or c == 9 or c == 10 or c == 13
        if not in_word:
            if space:
                out += cp
            else:
                in_word = True
                out += _cased(c, False)  # the first rune may be a letter
                if _is_upper(c) or _is_lower(c):
                    seen_letter = True
            continue
        if space:
            done = True
            out += cp
            continue
        if c == 45:
            seen_letter = False
            out += cp
        elif _is_upper(c) or _is_lower(c):
            out += _cased(c, seen_letter)
            seen_letter = True
        else:
            out += cp
    return out^


def _cased(c: Int, rest: Bool) -> String:
    if _is_upper(c) or _is_lower(c):
        return chr(_to_lower(c) if rest else _to_upper(c))
    return chr(c)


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


def _wrap_line(line: String, width: Int) -> List[String]:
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
            var pw = cell_width(piece)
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
                while cell_width(rest) > width:
                    var head = String()
                    var hw = 0
                    var tail = String()
                    var done = False
                    for cp in rest.codepoint_slices():
                        var cw = cell_width(String(cp))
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
                cur_w = cell_width(rest)
            space = False
    out.append(cur)
    return out^


def is_usage_failure(err: CobraError) -> Bool:
    """CLI-194: unknown-command and invalid-argument parser errors are
    usage errors by kind; flag-parse errors (which also include non-usage
    texts such as "bad flag syntax") and user-raised errors fall back to the
    message prefix. (tui.cobra has no dedicated `ErrorKind.USAGE`, and
    src/cobra is outside this task's scope, so the kinds that carry the
    usage messages play that role.)"""
    if (
        err.kind == ErrorKind.UNKNOWN_COMMAND
        or err.kind == ErrorKind.INVALID_ARGUMENT
    ):
        return True
    return is_usage_error(err.message)


def render_error(message: String, width: Int) -> String:
    """The plain error page."""
    return render_error_with(message, width, Painter(), is_usage_error(message))


def render_error_with(message: String, width: Int, p: Painter, usage: Bool) -> String:
    """CLI-191..193 without colour: header block, wrapped padded text, blank
    line, and the usage hint for usage errors."""
    var text = title_first_word(message + ".").replace("\t", "    ")
    var inner = width - 4
    var out = (
        String(" ") * 10
        + "\n  "
        + p.error_header()
        + " \n"
        + String(" ") * 10
        + "\n"
    )
    for raw in text.split("\n"):
        if inner <= 0:
            out += "  " + String(raw) + "\n"
            continue
        for ln in _wrap_line(String(raw), inner):
            var pad = inner - cell_width(ln)
            out += "  " + ln + String(" ") * (pad if pad > 0 else 0) + "\n"
    out += "\n"
    if usage:
        out += "  Try" + p.program_flag(" --help ") + "for usage.\n\n"
    return out
