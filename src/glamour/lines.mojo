"""tui.glamour.lines — shared line primitives for the block parser.

Indentation measurement, blank-line tests, dedent, and fenced-code
open/close recognition. Split out of `block.mojo` so the reference
definition pre-pass (`refs.mojo`) can share them without a cycle.
"""

from tui.glamour.ast import _chars, _sl


def _leading_spaces(line: String) -> Int:
    var n = 0
    var blen = line.byte_length()
    while n < blen and _sl(line, n, n + 1) == " ":
        n += 1
    return n


def _is_blank(line: String) -> Bool:
    return line.strip() == ""


def _lstrip_spaces(line: String) -> String:
    return _sl(line, _leading_spaces(line), line.byte_length())


def _dedent(line: String, n: Int) -> String:
    var k = 0
    var blen = line.byte_length()
    while k < n and k < blen and _sl(line, k, k + 1) == " ":
        k += 1
    return _sl(line, k, blen)


def _fence_open(line: String) -> Tuple[Bool, String, Int, String]:
    var indent = _leading_spaces(line)
    if indent > 3:
        return (False, "", 0, "")
    var blen = line.byte_length()
    if indent >= blen:
        return (False, "", 0, "")
    var ch = _sl(line, indent, indent + 1)
    if ch != "`" and ch != "~":
        return (False, "", 0, "")
    var run = 0
    while indent + run < blen and _sl(line, indent + run, indent + run + 1) == ch:
        run += 1
    if run < 3:
        return (False, "", 0, "")
    var info = String(String(_sl(line, indent + run, blen)).strip())
    if ch == "`" and info.find("`").or_else(-1) >= 0:
        return (False, "", 0, "")
    return (True, ch^, run, info^)


def _fence_close(line: String, ch: String, flen: Int) -> Bool:
    var indent = _leading_spaces(line)
    if indent > 3:
        return False
    var blen = line.byte_length()
    var run = 0
    while indent + run < blen and _sl(line, indent + run, indent + run + 1) == ch:
        run += 1
    if run < flen:
        return False
    return _sl(line, indent + run, blen).strip() == ""


def _split_row(line: String) -> List[String]:
    var t = String(String(line).strip())
    if t.startswith("|"):
        t = _sl(t, 1, t.byte_length())
    if t.endswith("|") and not t.endswith("\\|"):
        t = _sl(t, 0, t.byte_length() - 1)
    var chs = _chars(t)
    var n = len(chs)
    var cells = List[String]()
    var cur = String()
    var i = 0
    while i < n:
        var c = chs[i]
        if c == "\\" and i + 1 < n and chs[i + 1] == "|":
            cur += "|"
            i += 2
            continue
        if c == "`":
            var j = i + 1
            while j < n and chs[j] != "`":
                j += 1
            var upto = j + 1 if j < n else n
            for k in range(i, upto):
                cur += chs[k]
            i = upto
            continue
        if c == "|":
            cells.append(String(cur.strip()))
            cur = String("")
            i += 1
            continue
        cur += c
        i += 1
    cells.append(String(cur.strip()))
    return cells^


def _table_sep(line: String) -> Tuple[Bool, List[Int]]:
    # The separator row must contain a pipe, so a plain `---` stays a
    # setext underline / thematic break instead of a one-column table.
    if line.find("-").or_else(-1) < 0 or line.find("|").or_else(-1) < 0:
        return (False, List[Int]())
    var cells = _split_row(line)
    var aligns = List[Int]()
    for cell in cells:
        var c = cell.copy()
        if c == "":
            return (False, List[Int]())
        var chs = _chars(c)
        var left_colon = chs[0] == ":"
        var right_colon = chs[len(chs) - 1] == ":"
        var dashes = 0
        var bad = False
        for ch in chs:
            if ch == "-":
                dashes += 1
            elif ch == ":":
                pass
            else:
                bad = True
        # Colons only at the ends.
        for k in range(len(chs)):
            if chs[k] == ":" and k != 0 and k != len(chs) - 1:
                bad = True
        if bad or dashes == 0:
            return (False, List[Int]())
        var align = 0
        if left_colon and right_colon and len(chs) > 1:
            align = 2
        elif right_colon:
            align = 3
        elif left_colon:
            align = 1
        aligns.append(align)
    return (True, aligns^)
