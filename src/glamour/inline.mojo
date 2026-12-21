"""tui.glamour.inline — the bounded CommonMark/GFM inline parser.

One left-to-right scan over codepoints producing `Inline` nodes:
backslash escapes, code spans (matching-length backtick runs),
entity references, angle autolinks and inline HTML (tags dropped,
inner text kept), links/images (inline, full/collapsed/shortcut
references), emphasis with CommonMark flanking rules (the full
delimiter-stack algorithm and the rule of three are approximated —
see `_find_emph_close`), GFM strikethrough and bare autolinks, hard
breaks, and emoji shortcodes when enabled. Link destinations have
escapes and entities decoded; titles are parsed and stored but not
rendered.
"""

from std.collections import Dict

from tui.glamour.ast import (
    IK_AUTOLINK,
    IK_BREAK,
    IK_CODE,
    IK_EMPH,
    IK_IMAGE,
    IK_LINK,
    IK_STRIKE,
    IK_STRONG,
    IK_TEXT,
    Inline,
    _chars,
    _cp_int,
    _is_ascii_punct,
    _is_digit,
    _is_letter,
    _is_punct,
    _is_ws,
    _join,
    _lower_ascii,
    inline_plain,
)
from tui.glamour.entities import decode_entities_in, decode_entity, emoji_lookup
from tui.glamour.links import _find_code_close, _parse_bracket, _run_at


def _repeat(ch: String, n: Int) -> String:
    var out = String()
    for _ in range(n):
        out += ch
    return out^


def _emit_text(mut nodes: List[Inline], mut buf: String):
    if buf != "":
        nodes.append(Inline(IK_TEXT, buf, ""))
        buf = String("")


def _flanking(delim: String, prev: String, nxt: String) -> Tuple[Bool, Bool]:
    """CommonMark left/right flanking for a delimiter run; "" means
    start/end of the inline source. Returns (can_open, can_close)."""
    var next_exists = nxt != ""
    var prev_exists = prev != ""
    var next_ws = (not next_exists) or _is_ws(nxt)
    var prev_ws = (not prev_exists) or _is_ws(prev)
    var next_punct = next_exists and _is_punct(nxt)
    var prev_punct = prev_exists and _is_punct(prev)
    var left = (not next_ws) and (
        (not next_punct) or prev_ws or prev_punct or (not prev_exists)
    )
    var right = (not prev_ws) and (
        (not prev_punct) or next_ws or next_punct or (not next_exists)
    )
    if delim == "*":
        return (left, right)
    var can_open = left and ((not right) or prev_punct)
    var can_close = right and ((not left) or next_punct)
    return (can_open, can_close)


def _find_emph_close(
    chs: List[String], start: Int, delim: String, take: Int
) -> Tuple[Int, Int]:
    """Find a closing run of `delim` with a can-close flanking. Code
    spans and escapes are skipped. Approximation: a length-2 run that
    can also open is skipped when looking for a length-1 closer, so
    `*a **b** c*` nests correctly; the full rule of three is not
    modelled."""
    var k = start
    var n = len(chs)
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
            else:
                k += r
            continue
        if c == delim:
            var r = _run_at(chs, k, delim)
            var prev = chs[k - 1] if k > 0 else String("")
            var nxt = chs[k + r] if k + r < n else String("")
            var fl = _flanking(delim, prev, nxt)
            if fl[1] and r >= take:
                if take == 1 and r == 2 and fl[0]:
                    k += r
                    continue
                return (k, k + take)
            k += r
            continue
        k += 1
    return (-1, -1)


def _find_strike_close(chs: List[String], start: Int, take: Int) -> Tuple[Int, Int]:
    var k = start
    var n = len(chs)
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
            else:
                k += r
            continue
        if c == "~":
            var r = _run_at(chs, k, "~")
            if r >= take:
                return (k, k + take)
            k += r
            continue
        k += 1
    return (-1, -1)


def _has_prefix(chs: List[String], i: Int, pat: String) -> Bool:
    var p = _chars(pat)
    if i + len(p) > len(chs):
        return False
    for k in range(len(p)):
        if chs[i + k] != p[k]:
            return False
    return True


def _is_uri(s: String) -> Bool:
    var chs = _chars(s)
    var colon = -1
    for k in range(len(chs)):
        if chs[k] == ":":
            colon = k
            break
    if colon < 2 or colon > 32:
        return False
    if not _is_letter(chs[0]):
        return False
    for k in range(1, colon):
        var c = chs[k]
        var ok = _is_letter(c) or _is_digit(c) or c == "+" or c == "-" or c == "."
        if not ok:
            return False
    for k in range(colon + 1, len(chs)):
        var c = chs[k]
        if _is_ws(c) or _cp_int(c) < 0x20 or c == "<" or c == ">":
            return False
    return True


def _is_email_char(ch: String) -> Bool:
    if _is_letter(ch) or _is_digit(ch):
        return True
    var specials = ".!#$%&'*+/=?^_`{|}~-"
    for sc in _chars(specials):
        if sc == ch:
            return True
    return False


def _valid_email(chs: List[String], a: Int, b: Int) -> Bool:
    var at = -1
    for k in range(a, b):
        var c = chs[k]
        if _is_ws(c) or c == "<" or c == ">":
            return False
        if c == "@":
            if at >= 0:
                return False
            at = k
    if at <= a or at >= b - 1:
        return False
    for k in range(a, at):
        if not _is_email_char(chs[k]):
            return False
    var labels = 0
    var label_len = 0
    var dots = 0
    for k in range(at + 1, b):
        var c = chs[k]
        if c == ".":
            if label_len == 0:
                return False
            if not (_is_letter(chs[k - 1]) or _is_digit(chs[k - 1])):
                return False
            dots += 1
            labels += 1
            label_len = 0
            continue
        if not (_is_letter(c) or _is_digit(c) or c == "-"):
            return False
        label_len += 1
    if label_len == 0 or dots < 1:
        return False
    return True


def _is_tag(cand: String) -> Bool:
    var chs = _chars(cand)
    if len(chs) == 0:
        return False
    var c0 = chs[0]
    if c0 == "!" or c0 == "?":
        return True
    if _is_letter(c0):
        return True
    if c0 == "/" and len(chs) >= 2 and _is_letter(chs[1]):
        return True
    return False


def _match_bare(chs: List[String], i: Int) -> Tuple[Int, String, String]:
    """GFM bare autolink (URI, www., email) at `i`. Returns
    (end, display, url) with end=-1 on no match. Trailing sentence
    punctuation and unbalanced `)` are trimmed."""
    var n = len(chs)
    var is_www = False
    var plen = 0
    if _has_prefix(chs, i, "https://"):
        plen = 8
    elif _has_prefix(chs, i, "http://"):
        plen = 7
    elif _has_prefix(chs, i, "www."):
        plen = 4
        is_www = True
    if plen > 0:
        var j = i
        while j < n and not _is_ws(chs[j]) and chs[j] != "<":
            j += 1
        var end = j
        var trimming = True
        while trimming and end > i:
            var c = chs[end - 1]
            if (
                c == "."
                or c == ","
                or c == ";"
                or c == ":"
                or c == "!"
                or c == "?"
                or c == "'"
                or c == '"'
            ):
                end -= 1
                continue
            if c == ")":
                var opens = 0
                var closes = 0
                for k in range(i, end):
                    if chs[k] == "(":
                        opens += 1
                    elif chs[k] == ")":
                        closes += 1
                if closes > opens:
                    end -= 1
                    continue
            trimming = False
        if end - i <= plen:
            return (-1, "", "")
        var text = _join(chs, i, end)
        if is_www:
            var rest = _join(chs, i + 4, end)
            var has_dot = False
            for ch in _chars(rest):
                if ch == ".":
                    has_dot = True
            if not has_dot:
                return (-1, "", "")
            return (end, text, "http://" + text)
        return (end, text, text.copy())
    # Bare email: local@domain scan.
    if not _is_email_char(chs[i]):
        return (-1, "", "")
    var j2 = i
    while j2 < n and _is_email_char(chs[j2]):
        j2 += 1
    if j2 < n and chs[j2] == "@":
        var k = j2 + 1
        while k < n:
            var c = chs[k]
            if _is_letter(c) or _is_digit(c) or c == "-" or c == ".":
                k += 1
            else:
                break
        var end2 = k
        while end2 > i and (chs[end2 - 1] == "." or chs[end2 - 1] == "-"):
            end2 -= 1
        if _valid_email(chs, i, end2):
            var text2 = _join(chs, i, end2)
            return (end2, text2, "mailto:" + text2)
    return (-1, "", "")


def _emoji_at(chs: List[String], i: Int) -> Tuple[Int, String]:
    var n = len(chs)
    var j = i + 1
    while j < n and j - i <= 24:
        var c = chs[j]
        var ok = _is_letter(c) or _is_digit(c) or c == "_" or c == "+" or c == "-"
        if not ok:
            break
        j += 1
    if j < n and chs[j] == ":" and j > i + 1:
        var glyph = emoji_lookup(_lower_ascii(_join(chs, i + 1, j)))
        if glyph != "":
            return (j + 1, glyph^)
    return (-1, "")


def parse_inline(
    src: String,
    refs: Dict[String, String],
    emoji: Bool,
    preserve_new_lines: Bool = False,
) -> List[Inline]:
    var chs = _chars(src)
    var n = len(chs)
    var nodes = List[Inline]()
    var buf = String()
    var i = 0
    while i < n:
        var c = chs[i]
        # Backslash escapes and hard breaks.
        if c == "\\" and i + 1 < n:
            var nxt = chs[i + 1]
            if nxt == "\n":
                _emit_text(nodes, buf)
                nodes.append(Inline(IK_BREAK, "", ""))
                i += 2
                continue
            if _is_ascii_punct(nxt):
                buf += nxt
                i += 2
                continue
            buf += c
            i += 1
            continue
        # Code spans.
        if c == "`":
            var run = _run_at(chs, i, "`")
            var fc = _find_code_close(chs, i + run, run)
            if fc[0] >= 0:
                var content = _join(chs, i + run, fc[0]).replace("\n", " ")
                if (
                    content.byte_length() >= 2
                    and content.startswith(" ")
                    and content.endswith(" ")
                    and content.strip() != ""
                ):
                    var t = String(content[byte = 1 : content.byte_length() - 1])
                    content = t^
                _emit_text(nodes, buf)
                nodes.append(Inline(IK_CODE, content, ""))
                i = fc[1]
                continue
            buf += _repeat("`", run)
            i += run
            continue
        # Entity references.
        if c == "&":
            var j = i + 1
            var scanning = True
            while scanning and j < n and j - i <= 34:
                var cj = chs[j]
                if cj == ";" or cj == "&" or cj == " " or cj == "\n" or cj == "<":
                    scanning = False
                else:
                    j += 1
            if j < n and chs[j] == ";" and j > i + 1:
                var dec = decode_entity(_join(chs, i + 1, j))
                if dec != "":
                    buf += dec
                    i = j + 1
                    continue
            buf += "&"
            i += 1
            continue
        # Angle autolinks and inline HTML (tags dropped).
        if c == "<":
            var gt = -1
            var k = i + 1
            while k < n:
                if chs[k] == ">":
                    gt = k
                    break
                if chs[k] == "<":
                    break
                k += 1
            if gt >= 0:
                var cand = _join(chs, i + 1, gt)
                if _is_uri(cand):
                    _emit_text(nodes, buf)
                    nodes.append(Inline(IK_AUTOLINK, cand, cand.copy()))
                    i = gt + 1
                    continue
                var cchs = _chars(cand)
                if _valid_email(cchs, 0, len(cchs)):
                    _emit_text(nodes, buf)
                    nodes.append(Inline(IK_AUTOLINK, cand, "mailto:" + cand))
                    i = gt + 1
                    continue
                if _is_tag(cand):
                    i = gt + 1
                    continue
            buf += "<"
            i += 1
            continue
        # Images.
        if c == "!" and i + 1 < n and chs[i + 1] == "[":
            var pr = _parse_bracket(chs, i + 1, refs)
            if pr[0]:
                var alt_src = _join(chs, i + 2, pr[1])
                var alt = inline_plain(
                    parse_inline(alt_src, refs, emoji, preserve_new_lines)
                )
                _emit_text(nodes, buf)
                var nd = Inline(IK_IMAGE, alt, pr[2])
                nd.title = pr[3].copy()
                nodes.append(nd^)
                i = pr[4]
                continue
            buf += "!"
            i += 1
            continue
        # Links.
        if c == "[":
            var pr2 = _parse_bracket(chs, i, refs)
            if pr2[0]:
                var inner_src = _join(chs, i + 1, pr2[1])
                var children = parse_inline(inner_src, refs, emoji, preserve_new_lines)
                _emit_text(nodes, buf)
                var nd2 = Inline(IK_LINK, "", pr2[2], children^)
                nd2.title = pr2[3].copy()
                nodes.append(nd2^)
                i = pr2[4]
                continue
            buf += "["
            i += 1
            continue
        # GFM strikethrough.
        if c == "~":
            var run2 = _run_at(chs, i, "~")
            var take2 = 2 if run2 >= 2 else 1
            var opened = False
            if i + take2 < n:
                var after_c = chs[i + take2]
                if not _is_ws(after_c) and after_c != "~":
                    var fc2 = _find_strike_close(chs, i + take2, take2)
                    if fc2[0] >= 0:
                        var content2 = _join(chs, i + take2, fc2[0])
                        if content2.strip() != "":
                            if run2 > take2:
                                buf += _repeat("~", run2 - take2)
                            _emit_text(nodes, buf)
                            var inner2 = parse_inline(
                                content2, refs, emoji, preserve_new_lines
                            )
                            nodes.append(Inline(IK_STRIKE, "", "", inner2^))
                            i = fc2[1]
                            opened = True
            if opened:
                continue
            buf += "~"
            i += 1
            continue
        # Emphasis / strong.
        if c == "*" or c == "_":
            var run3 = _run_at(chs, i, c)
            var j3 = i + run3
            var prev3 = chs[i - 1] if i > 0 else String("")
            var next3 = chs[j3] if j3 < n else String("")
            var fl3 = _flanking(c, prev3, next3)
            var done3 = False
            if fl3[0]:
                var takes = List[Int]()
                if run3 >= 3:
                    takes.append(3)
                if run3 >= 2:
                    takes.append(2)
                takes.append(1)
                for take3 in takes:
                    var fc3 = _find_emph_close(chs, j3, c, take3)
                    if fc3[0] < 0:
                        continue
                    var content3 = _join(chs, j3, fc3[0])
                    if content3.strip() == "":
                        continue
                    if run3 > take3:
                        buf += _repeat(c, run3 - take3)
                    _emit_text(nodes, buf)
                    var inner3 = parse_inline(content3, refs, emoji, preserve_new_lines)
                    if take3 == 1:
                        nodes.append(Inline(IK_EMPH, "", "", inner3^))
                    elif take3 == 2:
                        nodes.append(Inline(IK_STRONG, "", "", inner3^))
                    else:
                        var strong = Inline(IK_STRONG, "", "", inner3^)
                        var wrap3 = List[Inline]()
                        wrap3.append(strong^)
                        nodes.append(Inline(IK_EMPH, "", "", wrap3^))
                    i = fc3[1]
                    done3 = True
                    break
            if done3:
                continue
            buf += _repeat(c, run3)
            i = j3
            continue
        # Emoji shortcodes.
        if emoji and c == ":":
            var em = _emoji_at(chs, i)
            if em[0] >= 0:
                buf += em[1]
                i = em[0]
                continue
        # GFM bare autolinks (word boundary only).
        if c == "h" or c == "w" or _is_email_char(c):
            var boundary = i == 0
            if i > 0:
                var pv = chs[i - 1]
                boundary = _is_ws(pv) or _is_punct(pv)
            if boundary:
                var bm = _match_bare(chs, i)
                if bm[0] >= 0:
                    _emit_text(nodes, buf)
                    nodes.append(Inline(IK_AUTOLINK, bm[1], bm[2].copy()))
                    i = bm[0]
                    continue
        # Newlines: hard break after 2+ spaces, else a soft break.
        if c == "\n":
            var bchs = _chars(buf)
            var sp = 0
            var k2 = len(bchs) - 1
            while k2 >= 0 and bchs[k2] == " ":
                sp += 1
                k2 -= 1
            if sp >= 2:
                buf = _join(bchs, 0, len(bchs) - sp)
                _emit_text(nodes, buf)
                nodes.append(Inline(IK_BREAK, "", ""))
            elif preserve_new_lines:
                # glamour WithPreservedNewLines: a soft break is a break.
                _emit_text(nodes, buf)
                nodes.append(Inline(IK_BREAK, "", ""))
            else:
                buf += " "
            i += 1
            continue
        buf += c
        i += 1
    _emit_text(nodes, buf)
    return nodes^
