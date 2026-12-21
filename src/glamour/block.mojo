"""tui.glamour.block — the bounded CommonMark/GFM block parser.

Line-based recursive descent producing `Block` trees: ATX and setext
headings, paragraphs, fenced (``` / ~~~) and indented code, thematic
breaks, nested blockquotes (with lazy paragraph continuation), lists
(bullet/ordered, nested by content indent, loose/tight, GFM task
items), GFM tables, and HTML blocks (tags stripped, text kept as a
paragraph — the documented choice). Link reference definitions are
extracted in a pre-pass (single-line definitions with an optional
one-line title; definitions inside blockquotes are not collected).

Bounded simplifications (D18): tabs expand to four spaces up front,
list-item content columns follow the `marker + 1..4 spaces` rule
without the blank-content special cases, and HTML blocks end at the
first blank line (or `</tag>` / `-->` for the usual raw elements).
"""

from std.collections import Dict

from tui.glamour.ast import (
    BK_CODE,
    BK_HEADING,
    BK_HR,
    BK_ITEM,
    BK_LIST,
    BK_PARA,
    BK_QUOTE,
    BK_TABLE,
    Block,
    GTable,
    Inline,
    _chars,
    _join,
    _sl,
    _strip_tags,
)
from tui.glamour.inline import parse_inline
from tui.glamour.lines import (
    _dedent,
    _fence_close,
    _fence_open,
    _is_blank,
    _leading_spaces,
    _lstrip_spaces,
    _split_row,
    _table_sep,
)
from tui.glamour.links import _norm_label, _unescape
from tui.glamour.refs import _extract_refs
from tui.glamour.entities import decode_entities_in


def _atx(line: String) -> Tuple[Int, String]:
    var indent = _leading_spaces(line)
    if indent > 3:
        return (-1, "")
    var blen = line.byte_length()
    var i = indent
    var level = 0
    while i < blen and _sl(line, i, i + 1) == "#":
        level += 1
        i += 1
    if level == 0 or level > 6:
        return (-1, "")
    if i < blen and _sl(line, i, i + 1) != " ":
        return (-1, "")
    var content = String(String(_sl(line, i, blen)).strip())
    # Optional closing sequence: trailing #'s preceded by a space (or
    # making up the whole content) are dropped.
    var clen = content.byte_length()
    var run = 0
    while run < clen and _sl(content, clen - 1 - run, clen - run) == "#":
        run += 1
    if run > 0:
        if run == clen:
            content = String("")
        elif _sl(content, clen - run - 1, clen - run) == " ":
            content = String(_sl(content, 0, clen - run).strip())
    return (level, content^)


def _hr(line: String) -> Bool:
    var indent = _leading_spaces(line)
    if indent > 3:
        return False
    var blen = line.byte_length()
    var ch = String("")
    var count = 0
    for k in range(indent, blen):
        var c = _sl(line, k, k + 1)
        if c == " " or c == "\t":
            continue
        if c != "-" and c != "*" and c != "_":
            return False
        if ch == "":
            ch = c.copy()
        elif c != ch:
            return False
        count += 1
    return count >= 3


def _setext(line: String) -> Int:
    var indent = _leading_spaces(line)
    if indent > 3:
        return 0
    var t = String(String(_sl(line, indent, line.byte_length())).strip())
    if t == "":
        return 0
    var chs = _chars(t)
    var first = chs[0]
    if first != "=" and first != "-":
        return 0
    for c in chs:
        if c != first:
            return 0
    return 1 if first == "=" else 2


def _quote(line: String) -> Tuple[Bool, String]:
    var indent = _leading_spaces(line)
    if indent > 3:
        return (False, "")
    var blen = line.byte_length()
    if indent < blen and _sl(line, indent, indent + 1) == ">":
        var rest = _sl(line, indent + 1, blen)
        if rest.startswith(" "):
            rest = _sl(rest, 1, rest.byte_length())
        return (True, rest^)
    return (False, "")


def _marker(
    line: String,
) -> Tuple[Bool, Bool, String, String, Int, Int, String]:
    """List marker parse: (is_list, ordered, bullet, delim, start,
    content_col, content)."""
    var fail: Tuple[Bool, Bool, String, String, Int, Int, String] = (
        False,
        False,
        "",
        "",
        0,
        0,
        "",
    )
    var indent = _leading_spaces(line)
    if indent > 3:
        return fail
    var blen = line.byte_length()
    if indent >= blen:
        return fail
    var first = _sl(line, indent, indent + 1)
    var ordered = False
    var bullet = String("")
    var delim = String("")
    var start = 0
    var mlen = 0
    if first == "-" or first == "+" or first == "*":
        bullet = first.copy()
        mlen = 1
    else:
        var i = indent
        var digits = 0
        var value = 0
        while i < blen:
            var c = _sl(line, i, i + 1)
            if c >= "0" and c <= "9":
                value = value * 10 + (ord_byte(c))
                digits += 1
                i += 1
            else:
                break
        if digits == 0 or digits > 9 or i >= blen:
            return fail
        var d = _sl(line, i, i + 1)
        if d != "." and d != ")":
            return fail
        ordered = True
        delim = d.copy()
        start = value
        mlen = digits + 1
    var after = indent + mlen
    if after < blen and _sl(line, after, after + 1) != " ":
        return fail
    var spaces = 0
    while (
        after + spaces < blen and _sl(line, after + spaces, after + spaces + 1) == " "
    ):
        spaces += 1
    var rest_blank = after + spaces >= blen
    var content_col = 0
    if rest_blank or spaces == 0 or spaces >= 5:
        content_col = indent + mlen + 1
    else:
        content_col = indent + mlen + spaces
    var content = String("")
    if content_col < blen:
        content = _sl(line, content_col, blen)
    return (True, ordered, bullet^, delim^, start, content_col, content^)


def ord_byte(ch: String) -> Int:
    for cp in ch.codepoints():
        return Int(cp) - 48
    return 0


def _same_list(
    m: Tuple[Bool, Bool, String, String, Int, Int, String],
    ordered: Bool,
    bullet: String,
    delim: String,
) -> Bool:
    if not m[0] or m[1] != ordered:
        return False
    if ordered:
        return m[3] == delim
    return m[2] == bullet


def _html_tag_name(rest: String) -> String:
    var chs = _chars(rest)
    var i = 0
    if i < len(chs) and chs[i] == "/":
        i += 1
    var name = String()
    while i < len(chs):
        var c = chs[i]
        var ok = (
            (c >= "a" and c <= "z")
            or (c >= "A" and c <= "Z")
            or (c >= "0" and c <= "9")
            or c == "-"
        )
        if not ok:
            break
        name += c
        i += 1
    return name^


def _html_start(line: String) -> Bool:
    var indent = _leading_spaces(line)
    if indent > 3:
        return False
    var rest = _sl(line, indent, line.byte_length())
    if not rest.startswith("<") or rest.byte_length() < 2:
        return False
    var chs = _chars(rest)
    var c1 = chs[1]
    if c1 == "!" or c1 == "?":
        return True
    var i = 1
    if c1 == "/":
        i = 2
        if i >= len(chs):
            return False
    if not _is_letter(chs[i]):
        return False
    i += 1
    while i < len(chs):
        var c = chs[i]
        var ok = _is_letter(c) or (c >= "0" and c <= "9") or c == "-"
        if not ok:
            break
        i += 1
    if i >= len(chs):
        return True
    # After the tag name must come whitespace, `>` or `/` (so an
    # autolink like `<https://x>` or `<a@b.c>` is not an HTML block).
    var nxt = chs[i]
    return nxt == " " or nxt == "\t" or nxt == ">" or nxt == "/"


def _is_letter(ch: String) -> Bool:
    return (ch >= "a" and ch <= "z") or (ch >= "A" and ch <= "Z")


def _starts_block(line: String) -> Bool:
    if _atx(line)[0] >= 0:
        return True
    if _fence_open(line)[0]:
        return True
    if _hr(line):
        return True
    if _quote(line)[0]:
        return True
    if _marker(line)[0]:
        return True
    if _html_start(line):
        return True
    return False


def _interrupts(line: String) -> Bool:
    """Whether `line` interrupts a paragraph (CommonMark: lists only
    with non-blank content, ordered lists only from 1)."""
    if _atx(line)[0] >= 0:
        return True
    if _fence_open(line)[0]:
        return True
    if _hr(line):
        return True
    if _quote(line)[0]:
        return True
    if _html_start(line):
        return True
    var m = _marker(line)
    if m[0] and m[6].strip() != "":
        if not m[1]:
            return True
        if m[4] == 1:
            return True
    return False


def _lazy_ok(line: String) -> Bool:
    if _setext(line) > 0:
        return True
    return not _starts_block(line)


def _join_lines(lines: List[String]) -> String:
    return String("\n").join(lines)


def _para_text(lines: List[String]) -> String:
    var out = List[String]()
    for l in lines:
        var one = l.copy()
        out.append(_lstrip_spaces(one))
    return _join_lines(out)


def _parse_list(
    lines: List[String],
    i0: Int,
    refs: Dict[String, String],
    emoji: Bool,
    preserve_new_lines: Bool = False,
) -> Tuple[Block, Int]:
    var m0 = _marker(lines[i0])
    var ordered = m0[1]
    var bullet = m0[2].copy()
    var delim = m0[3].copy()
    var start = m0[4]
    var items = List[Block]()
    var loose = False
    var i = i0
    var outer_done = False
    while i < len(lines) and not outer_done:
        var m = _marker(lines[i])
        if not _same_list(m, ordered, bullet, delim):
            break
        var content_col = m[5]
        var item_lines = List[String]()
        item_lines.append(m[6].copy())
        i += 1
        var ended = False
        while i < len(lines) and not ended:
            var l = lines[i]
            if _is_blank(l):
                var k = i
                while k < len(lines) and _is_blank(lines[k]):
                    k += 1
                var blanks = k - i
                if k >= len(lines):
                    i = k
                    ended = True
                    outer_done = True
                    break
                var mk = _marker(lines[k])
                var indented_next = _leading_spaces(lines[k]) >= content_col
                var same_next = _same_list(mk, ordered, bullet, delim) and (
                    _leading_spaces(lines[k]) < content_col
                )
                if blanks >= 2 and not indented_next:
                    i = k
                    ended = True
                    outer_done = True
                    break
                if same_next:
                    loose = True
                    i = k
                    break
                if indented_next:
                    loose = True
                    for _ in range(blanks):
                        item_lines.append(String(""))
                    i = k
                    continue
                i = k
                ended = True
                outer_done = True
                break
            if _leading_spaces(l) >= content_col:
                item_lines.append(_sl(l, content_col, l.byte_length()))
                i += 1
                continue
            var mk2 = _marker(l)
            if _same_list(mk2, ordered, bullet, delim) and (
                _leading_spaces(l) < content_col
            ):
                break
            var last_nonblank = len(item_lines) > 0 and not _is_blank(
                item_lines[len(item_lines) - 1]
            )
            if last_nonblank and _lazy_ok(l):
                item_lines.append(l.copy())
                i += 1
                continue
            ended = True
            outer_done = True
            break
        var checked = -1
        if len(item_lines) > 0:
            var fl = item_lines[0].copy()
            if fl.startswith("[ ] ") or fl == "[ ]":
                checked = 0
                item_lines[0] = _sl(
                    fl, 4, fl.byte_length()
                ) if fl.byte_length() >= 4 else String("")
            elif (
                fl.startswith("[x] ")
                or fl.startswith("[X] ")
                or fl == "[x]"
                or fl == "[X]"
            ):
                checked = 1
                item_lines[0] = _sl(
                    fl, 4, fl.byte_length()
                ) if fl.byte_length() >= 4 else String("")
        var children = parse_blocks(item_lines, refs, emoji, preserve_new_lines)
        var item = Block(BK_ITEM)
        item.checked = checked
        item.num = start + len(items)
        item.children = children^
        items.append(item^)
    var lst = Block(BK_LIST)
    lst.ordered = ordered
    lst.start = start
    lst.loose = loose
    lst.children = items^
    return (lst^, i)


def parse_blocks(
    lines: List[String],
    refs: Dict[String, String],
    emoji: Bool,
    preserve_new_lines: Bool = False,
) -> List[Block]:
    var out = List[Block]()
    var i = 0
    var n = len(lines)
    while i < n:
        var line = lines[i]
        if _is_blank(line):
            i += 1
            continue
        # Fenced code.
        var fence = _fence_open(line)
        if fence[0]:
            var fch = fence[1].copy()
            var flen = fence[2]
            var findent = _leading_spaces(line)
            var info = fence[3].copy()
            var code_lines = List[String]()
            i += 1
            while i < n and not _fence_close(lines[i], fch, flen):
                code_lines.append(_dedent(lines[i].copy(), findent))
                i += 1
            if i < n:
                i += 1
            var blk = Block(BK_CODE)
            blk.text = _join_lines(code_lines)
            blk.lang = info.copy()
            var sp = blk.lang.find(" ")
            if sp.or_else(-1) >= 0:
                blk.lang = _sl(blk.lang, 0, sp.or_else(-1))
            out.append(blk^)
            continue
        # ATX heading.
        var atx = _atx(line)
        if atx[0] >= 0:
            var hb = Block(BK_HEADING)
            hb.level = atx[0]
            hb.inlines = parse_inline(atx[1], refs, emoji, preserve_new_lines)
            out.append(hb^)
            i += 1
            continue
        # Thematic break.
        if _hr(line):
            out.append(Block(BK_HR))
            i += 1
            continue
        # Blockquote.
        if _quote(line)[0]:
            var qlines = List[String]()
            while i < n:
                var q = _quote(lines[i])
                if q[0]:
                    qlines.append(q[1])
                    i += 1
                    continue
                if _is_blank(lines[i]):
                    var k = i
                    while k < n and _is_blank(lines[k]):
                        k += 1
                    if k < n and _quote(lines[k])[0]:
                        for _ in range(k - i):
                            qlines.append(String(""))
                        i = k
                        continue
                    break
                var last_nb = len(qlines) > 0 and not _is_blank(qlines[len(qlines) - 1])
                if last_nb and _lazy_ok(lines[i]):
                    qlines.append(lines[i].copy())
                    i += 1
                    continue
                break
            var qb = Block(BK_QUOTE)
            qb.children = parse_blocks(qlines, refs, emoji, preserve_new_lines)
            out.append(qb^)
            continue
        # List.
        if _marker(line)[0]:
            var parsed = _parse_list(lines, i, refs, emoji, preserve_new_lines)
            out.append(parsed[0].copy())
            i = parsed[1]
            continue
        # GFM table.
        var is_table = False
        if i + 1 < n and line.find("|").or_else(-1) >= 0:
            var sep = _table_sep(lines[i + 1])
            if sep[0]:
                var header = _split_row(line)
                if len(header) == len(sep[1]) and len(header) >= 1:
                    is_table = True
                    var tbl = GTable()
                    tbl.aligns = sep[1].copy()
                    for cell in header:
                        var cc = cell.copy()
                        tbl.header.append(
                            parse_inline(cc, refs, emoji, preserve_new_lines)
                        )
                    var j = i + 2
                    while (
                        j < n
                        and not _is_blank(lines[j])
                        and not _starts_block(lines[j])
                    ):
                        var cells = _split_row(lines[j])
                        var row = List[List[Inline]]()
                        for ci in range(len(sep[1])):
                            var cell_text = String("")
                            if ci < len(cells):
                                cell_text = cells[ci].copy()
                            row.append(
                                parse_inline(cell_text, refs, emoji, preserve_new_lines)
                            )
                        tbl.rows.append(row^)
                        j += 1
                    var tb = Block(BK_TABLE)
                    tb.has_table = True
                    tb.table = tbl^
                    out.append(tb^)
                    i = j
        if is_table:
            continue
        # Indented code.
        if _leading_spaces(line) >= 4:
            var clines = List[String]()
            while i < n:
                var l2 = lines[i]
                if _leading_spaces(l2) >= 4:
                    clines.append(_sl(l2, 4, l2.byte_length()))
                    i += 1
                    continue
                if _is_blank(l2):
                    var k2 = i
                    while k2 < n and _is_blank(lines[k2]):
                        k2 += 1
                    if k2 < n and _leading_spaces(lines[k2]) >= 4:
                        for _ in range(k2 - i):
                            clines.append(String(""))
                        i = k2
                        continue
                    break
                break
            while len(clines) > 0 and _is_blank(clines[len(clines) - 1]):
                _ = clines.pop()
            var cb = Block(BK_CODE)
            cb.text = _join_lines(clines)
            cb.lang = ""
            out.append(cb^)
            continue
        # HTML block: tags stripped, text kept as a paragraph.
        if _html_start(line):
            var htag = _html_tag_name(
                _sl(line, _leading_spaces(line), line.byte_length())
            )
            var hlines = List[String]()
            if (
                htag == "script"
                or htag == "pre"
                or htag == "style"
                or htag == "textarea"
            ):
                var closer = "</" + htag
                while i < n:
                    hlines.append(lines[i].copy())
                    var has_close = lines[i].find(closer).or_else(-1) >= 0
                    i += 1
                    if has_close:
                        break
            elif (
                line.find("<!--").or_else(-1) >= 0 and line.find("-->").or_else(-1) < 0
            ):
                while i < n:
                    hlines.append(lines[i].copy())
                    var has_end = lines[i].find("-->").or_else(-1) >= 0
                    i += 1
                    if has_end:
                        break
            else:
                while i < n and not _is_blank(lines[i]):
                    hlines.append(lines[i].copy())
                    i += 1
            var text = _strip_tags(_join_lines(hlines))
            if text.strip() != "":
                var pb2 = Block(BK_PARA)
                pb2.inlines = parse_inline(text, refs, emoji, preserve_new_lines)
                out.append(pb2^)
            continue
        # Paragraph (possibly a setext heading).
        var plines = List[String]()
        plines.append(line.copy())
        i += 1
        var setext_level = 0
        while i < n:
            var l3 = lines[i]
            if _is_blank(l3):
                break
            var sx = _setext(l3)
            if sx > 0:
                setext_level = sx
                i += 1
                break
            if _interrupts(l3):
                break
            plines.append(l3.copy())
            i += 1
        var ptext = _para_text(plines)
        if setext_level > 0:
            var sh = Block(BK_HEADING)
            sh.level = setext_level
            sh.inlines = parse_inline(ptext, refs, emoji, preserve_new_lines)
            out.append(sh^)
        else:
            var pb = Block(BK_PARA)
            pb.inlines = parse_inline(ptext, refs, emoji, preserve_new_lines)
            out.append(pb^)
    return out^


def parse_document(
    md: String, emoji: Bool, preserve_new_lines: Bool = False
) -> List[Block]:
    """Parse a whole document: tabs expand to four spaces, reference
    definitions are extracted, then blocks are parsed."""
    var normalized = md.replace("\r\n", "\n").replace("\r", "\n").replace("\t", "    ")
    var lines = List[String]()
    for part in normalized.split("\n"):
        lines.append(String(part))
    var ex = _extract_refs(lines)
    return parse_blocks(ex[1], ex[0], emoji, preserve_new_lines)
