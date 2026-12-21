"""tui.glamour.links — bracketed link/image destination parsing.

Balanced-bracket scanning plus inline `(dest "title")` and
reference-label forms, shared by the inline parser. Split out of
`inline.mojo`; `block.mojo` also uses the label normalization.
"""

from std.collections import Dict

from tui.glamour.ast import (
    _chars,
    _cp_int,
    _is_ascii_punct,
    _is_ws,
    _join,
    _lower_ascii,
)
from tui.glamour.entities import decode_entities_in


def _run_at(chs: List[String], i: Int, ch: String) -> Int:
    var n = 0
    while i + n < len(chs) and chs[i + n] == ch:
        n += 1
    return n


def _find_code_close(chs: List[String], start: Int, run: Int) -> Tuple[Int, Int]:
    var k = start
    var n = len(chs)
    while k < n:
        if chs[k] == "`":
            var r = _run_at(chs, k, "`")
            if r == run:
                return (k, k + r)
            k += r
        else:
            k += 1
    return (-1, -1)


def _norm_label(raw: String) -> String:
    """Reference-label matching key: case-folded (ASCII), whitespace
    runs collapsed to one space, ends trimmed (CommonMark §links)."""
    var chs = _chars(raw)
    var out = String()
    var pending_space = False
    var started = False
    for ch in chs:
        var one = ch.copy()
        if _is_ws(one):
            if started:
                pending_space = True
            continue
        if pending_space:
            out += " "
            pending_space = False
        out += _lower_ascii(one)
        started = True
    return out^


def _unescape(s: String) -> String:
    var chs = _chars(s)
    var n = len(chs)
    var out = String()
    var i = 0
    while i < n:
        var c = chs[i]
        if c == "\\" and i + 1 < n and _is_ascii_punct(chs[i + 1]):
            out += chs[i + 1]
            i += 2
            continue
        out += c
        i += 1
    return out^


def _skip_ws(chs: List[String], i: Int) -> Int:
    var k = i
    while k < len(chs) and _is_ws(chs[k]):
        k += 1
    return k


def _parse_link_parens(chs: List[String], i: Int) -> Tuple[Bool, String, String, Int]:
    """Parse `(dest "title")` at `i` (the opening paren). Returns
    (ok, dest, title, after-index)."""
    var n = len(chs)
    var k = _skip_ws(chs, i + 1)
    var dest = String()
    if k < n and chs[k] == "<":
        var j = k + 1
        var ok_angle = True
        while j < n and chs[j] != ">":
            if chs[j] == "\n" or chs[j] == "<":
                ok_angle = False
                break
            if chs[j] == "\\" and j + 1 < n:
                j += 1
            j += 1
        if not ok_angle or j >= n:
            return (False, "", "", i)
        dest = _join(chs, k + 1, j)
        k = j + 1
    else:
        var depth = 0
        var j = k
        var bad = False
        while j < n:
            var c = chs[j]
            if _is_ws(c) or _cp_int(c) < 0x20:
                break
            if c == "<":
                bad = True
                break
            if c == "\\" and j + 1 < n:
                j += 2
                continue
            if c == "(":
                depth += 1
            elif c == ")":
                if depth == 0:
                    break
                depth -= 1
            j += 1
        if bad or depth != 0:
            return (False, "", "", i)
        dest = _join(chs, k, j)
        k = j
    k = _skip_ws(chs, k)
    var title = String()
    if k < n and (chs[k] == '"' or chs[k] == "'" or chs[k] == "("):
        var open_ch = chs[k]
        var close_ch = ")" if open_ch == "(" else open_ch
        var j = k + 1
        var closed = False
        while j < n:
            var c = chs[j]
            if c == "\\" and j + 1 < n:
                j += 2
                continue
            if open_ch == "(" and c == "(":
                return (False, "", "", i)
            if c == close_ch:
                closed = True
                break
            j += 1
        if not closed:
            return (False, "", "", i)
        title = _join(chs, k + 1, j)
        k = _skip_ws(chs, j + 1)
    if k < n and chs[k] == ")":
        var decoded = decode_entities_in(_unescape(dest))
        return (True, decoded^, _unescape(title), k + 1)
    return (False, "", "", i)


def _ref_get(refs: Dict[String, String], key: String) -> String:
    """Destination for a normalized label, "" when undefined (the
    caller treats "" destinations via the `in` check first)."""
    try:
        var dest = refs[key].copy()
        return dest^
    except:
        return ""


def _parse_bracket(
    chs: List[String], open_i: Int, refs: Dict[String, String]
) -> Tuple[Bool, Int, String, String, Int]:
    """Parse a link/image starting at the `[` at `open_i`. Returns
    (ok, close-index of `]`, destination, title, after-index)."""
    var n = len(chs)
    var depth = 1
    var k = open_i + 1
    var close_i = -1
    while k < n:
        var c = chs[k]
        if c == "\\":
            k += 2
            continue
        if c == "`":
            var r = _run_at(chs, k, "`")
            var fc = _find_code_close(chs, k + r, r)
            if fc[0] >= 0:
                k = fc[1]
                continue
            k += r
            continue
        if c == "[":
            depth += 1
        elif c == "]":
            depth -= 1
            if depth == 0:
                close_i = k
                break
        k += 1
    if close_i < 0:
        return (False, -1, "", "", open_i)
    var after = close_i + 1
    if after < n and chs[after] == "(":
        var pr = _parse_link_parens(chs, after)
        if pr[0]:
            return (True, close_i, pr[1], pr[2], pr[3])
        return (False, close_i, "", "", open_i)
    if after < n and chs[after] == "[":
        var j = after + 1
        var label_end = -1
        var bad = False
        while j < n:
            var c = chs[j]
            if c == "\\":
                j += 2
                continue
            if c == "[":
                bad = True
                break
            if c == "]":
                label_end = j
                break
            j += 1
        if bad or label_end < 0:
            return (False, close_i, "", "", open_i)
        var label_src = String()
        if label_end == after + 1:
            label_src = _join(chs, open_i + 1, close_i)
        else:
            label_src = _join(chs, after + 1, label_end)
        var key = _norm_label(_unescape(label_src))
        if key in refs:
            return (True, close_i, _ref_get(refs, key), "", label_end + 1)
        return (False, close_i, "", "", open_i)
    var key2 = _norm_label(_unescape(_join(chs, open_i + 1, close_i)))
    if key2 in refs:
        return (True, close_i, _ref_get(refs, key2), "", after)
    return (False, close_i, "", "", open_i)
