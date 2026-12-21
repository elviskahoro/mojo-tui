"""tui.glamour.refs — link reference definition extraction.

Pre-pass over the document lines (block.mojo): single-line
definitions `[label]: dest "title"` with the destination or title
allowed on the following line. Definitions inside fenced code are
literal text. Consumed lines become blank lines so surrounding
paragraph structure is preserved.
"""

from std.collections import Dict

from tui.glamour.ast import _chars, _join, _sl
from tui.glamour.entities import decode_entities_in
from tui.glamour.lines import _fence_close, _fence_open, _leading_spaces
from tui.glamour.links import _norm_label, _unescape


def _title_only(s: String) -> Bool:
    var t = String(s.strip())
    if t.byte_length() < 2:
        return False
    var chs = _chars(t)
    var first = chs[0]
    var last = chs[len(chs) - 1]
    if first == '"' and last == '"':
        return True
    if first == "'" and last == "'":
        return True
    if first == "(" and last == ")":
        return True
    return False


def _parse_ref_def(lines: List[String], idx: Int) -> Tuple[Bool, String, String, Int]:
    """One link reference definition at `idx`: (ok, label key,
    destination, lines consumed)."""
    var fail: Tuple[Bool, String, String, Int] = (False, "", "", 0)
    var line = lines[idx]
    var indent = _leading_spaces(line)
    if indent > 3:
        return fail
    var blen = line.byte_length()
    var i = indent
    if i >= blen or _sl(line, i, i + 1) != "[":
        return fail
    var label_start = i + 1
    var j = label_start
    var label_end = -1
    while j < blen:
        var c = _sl(line, j, j + 1)
        if c == "\\":
            j += 2
            continue
        if c == "[":
            return fail
        if c == "]":
            label_end = j
            break
        j += 1
    if (
        label_end < 0
        or label_end + 1 >= blen
        or _sl(line, label_end + 1, label_end + 2) != ":"
    ):
        return fail
    var label_raw = _sl(line, label_start, label_end)
    if label_raw.strip() == "":
        return fail
    var k = label_end + 2
    while k < blen and _sl(line, k, k + 1) == " ":
        k += 1
    var consumed = 1
    var dest = String("")
    var rest = String("")
    if k >= blen:
        # Destination on the next line.
        if idx + 1 >= len(lines):
            return fail
        var nl = String(lines[idx + 1].strip())
        if nl == "":
            return fail
        consumed = 2
        rest = nl.copy()
    else:
        rest = _sl(line, k, blen)
    # Destination token.
    var dest_end = 0
    var dest_ok = True
    if rest.startswith("<"):
        var chs = _chars(rest)
        var e = -1
        for t in range(1, len(chs)):
            if chs[t] == ">":
                e = t
                break
            if chs[t] == "<":
                dest_ok = False
                break
        if not dest_ok or e < 0:
            return fail
        dest = _join(chs, 1, e)
        dest_end = e + 1
    else:
        var chs2 = _chars(rest)
        var e2 = 0
        var depth = 0
        while e2 < len(chs2):
            var c2 = chs2[e2]
            if c2 == " " or c2 == "\t":
                break
            if c2 == "\\" and e2 + 1 < len(chs2):
                e2 += 2
                continue
            if c2 == "(":
                depth += 1
            elif c2 == ")":
                if depth == 0:
                    break
                depth -= 1
            e2 += 1
        if depth != 0 or e2 == 0:
            return fail
        dest = _join(chs2, 0, e2)
        dest_end = e2
    var tail = String(_join(_chars(rest), dest_end, len(_chars(rest))).strip())
    if tail != "" and not _title_only(tail):
        return fail
    if tail == "" and idx + consumed < len(lines):
        # Optional title on the following line.
        var next_line = lines[idx + consumed].copy()
        if _title_only(next_line):
            consumed += 1
    var key = _norm_label(_unescape(label_raw))
    var decoded = decode_entities_in(_unescape(dest))
    return (True, key^, decoded^, consumed)


def _extract_refs(
    lines: List[String],
) -> Tuple[Dict[String, String], List[String]]:
    var refs = Dict[String, String]()
    var out = List[String]()
    for l in lines:
        out.append(l.copy())
    var in_fence = False
    var fch = String("")
    var flen = 0
    var idx = 0
    while idx < len(lines):
        var line = lines[idx]
        if in_fence:
            if _fence_close(line, fch, flen):
                in_fence = False
            idx += 1
            continue
        var fo = _fence_open(line)
        if fo[0]:
            in_fence = True
            fch = fo[1].copy()
            flen = fo[2]
            idx += 1
            continue
        var parsed = _parse_ref_def(lines, idx)
        if parsed[0]:
            if parsed[1] not in refs:
                refs[parsed[1]] = parsed[2].copy()
            for t in range(parsed[3]):
                out[idx + t] = String("")
            idx += parsed[3]
            continue
        idx += 1
    return (refs^, out^)
