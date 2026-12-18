"""tui.roff.md2man: cobra's man markdown rendered to roff through the shared
writer (README D13; 09 §4.19 COB-393).

A focused equivalent of `md2man.Render` (cpuguy83/go-md2man v2.0.6 +
russross/blackfriday v2.1.0) that covers exactly the markdown cobra's
`doc/man_docs.go` emits — README D13 explicitly scopes the man task to "the
output structure below", not a full go-md2man port:

- a `% "TITLE" "SECTION" "DATE" "SOURCE" "MANUAL"` pandoc title block
  (blackfriday Titleblock: one Heading node, level 1, whose literal is the
  joined `%`-lines with the leading `% ` stripped),
- `#` (level-1) headings (SpaceHeadings),
- paragraphs (blank-line separated; a whitespace-only line is blank, and the
  paragraph content is trimmed like `renderParagraph`: leading spaces of the
  first line, one trailing newline, trailing spaces),
- ``` fenced code blocks (FencedCode; literal = the lines between the
  fences, each keeping its newline).

Inline constructs (blackfriday `inline.go` semantics, byte-verified against
the pinned upstream through `tests/goldens/gen/cmd/probedoc`):

- backslash escapes: a backslash + one of blackfriday's `escapeChars`
  ("\\`*_{}[]()#+-.!:|&<>~") becomes its own text node (the backslash is
  dropped); a backslash + anything else stays literal (and `escape_text` then
  doubles the backslash, which is why a backslash in a long description
  reaches the page doubled); a lone trailing backslash is dropped,
- `*emph*`/`_under_` and `**strong**` with NoIntraEmphasis; the content of
  an emphasis span is recursively inline-parsed (upstream calls `p.inline`
  on it),
- `` `code spans` `` (`codeSpan`: leading/trailing spaces trimmed, contents
  render through `\\fB..\\fR`),
- raw HTML spans like `<tags>` (dropped — the roff renderer ignores
  HTMLSpan),
- two-space hard breaks (`maybeLineBreak`: `\\n.br\\n`); a single space
  before a newline is swallowed, the newline starts the next text run,
- the final text run drops one trailing newline (`inline()`'s
  `data[end-1] == '\\n'` fixup).

The NAME special case from roff.go is ported verbatim: for text nodes of a
paragraph that directly follows a `NAME` heading (case-insensitive), the
first ` - ` splits the node and is re-emitted as ` \\- `. With cobra's
`name \\- short` source the escape splits the text before the dash can
match, so the byte the goldens show is a plain `-`; the rewrite only fires
for shorts that themselves contain ` - `.

Not ported (none of them appear in cobra's man markdown or the doc goldens;
09 §4.19 D13 scope): lists, tables, block quotes, links/autolinks,
footnotes, strikethrough, triple emphasis, definition lists, HTML blocks.
"""

from std.collections import List

from tui.roff.writer import (
    BREAK_TAG,
    CODESPAN_CLOSE_TAG,
    CODESPAN_TAG,
    EMPH_CLOSE_TAG,
    EMPH_TAG,
    STRONG_CLOSE_TAG,
    STRONG_TAG,
    escape_text,
)

# ---------------------------------------------------------------------------
# Inline token stream
# ---------------------------------------------------------------------------

comptime TOK_TEXT: UInt8 = 0
comptime TOK_STRONG_OPEN: UInt8 = 1
comptime TOK_STRONG_CLOSE: UInt8 = 2
comptime TOK_EMPH_OPEN: UInt8 = 3
comptime TOK_EMPH_CLOSE: UInt8 = 4
comptime TOK_CODE_OPEN: UInt8 = 5
comptime TOK_CODE_CLOSE: UInt8 = 6
comptime TOK_HARD_BREAK: UInt8 = 7


struct _Tok(Copyable, Movable):
    var kind: UInt8
    var text: String

    def __init__(out self, kind: UInt8, text: String = ""):
        self.kind = kind
        self.text = text


# ---------------------------------------------------------------------------
# blackfriday helpers (inline.go / markdown.go), byte-level
# ---------------------------------------------------------------------------


@always_inline
def _at(s: String, i: Int) -> UInt8:
    return s.unsafe_ptr()[unsafe_offset=i]


@always_inline
def _is_space(c: UInt8) -> Bool:
    # blackfriday isspace: horizontal + vertical whitespace
    return c == 32 or c == 9 or c == 10 or c == 13 or c == 12 or c == 11


def _in_set(c: UInt8, set: String) -> Bool:
    var n = set.byte_length()
    for i in range(n):
        if c == set.unsafe_ptr()[unsafe_offset=i]:
            return True
    return False


@always_inline
def _is_escape_char(c: UInt8) -> Bool:
    # blackfriday escapeChars (inline.go): the bytes a backslash escapes
    return _in_set(c, "\\`*_{}[]()#+-.!:|&<>~")


@always_inline
def _is_punct(c: UInt8) -> Bool:
    # blackfriday ispunct (markdown.go): used by NoIntraEmphasis only
    return _in_set(c, "!\"#$%&'()*+,-./:;<=>?@[\\]^_`{|}~")


def _find_emph_char(s: String, from_: Int, c: UInt8) -> Int:
    """`helperFindEmphChar` over `s[from_:]`; returns a relative index (0 =
    none). Skips escaped delimiters, code spans and `[...]` groups."""
    var n = s.byte_length()
    var i: Int = 0
    var base = from_
    while base + i < n:
        while (
            base + i < n
            and _at(s, base + i) != c
            and _at(s, base + i) != UInt8(96)
            and _at(s, base + i) != UInt8(91)
        ):
            i += 1
        if base + i >= n:
            return 0
        # do not count escaped chars (upstream checks the previous byte of
        # the slice)
        if i != 0 and _at(s, base + i - 1) == UInt8(92):
            i += 1
            continue
        if _at(s, base + i) == c:
            return i
        if _at(s, base + i) == UInt8(96):
            # skip a code span
            var tmp_i: Int = 0
            i += 1
            while base + i < n and _at(s, base + i) != UInt8(96):
                if tmp_i == 0 and _at(s, base + i) == c:
                    tmp_i = i
                i += 1
            if base + i >= n:
                return tmp_i
            i += 1
        elif _at(s, base + i) == UInt8(91):
            # skip a link group
            var tmp_i: Int = 0
            i += 1
            while base + i < n and _at(s, base + i) != UInt8(93):
                if tmp_i == 0 and _at(s, base + i) == c:
                    tmp_i = i
                i += 1
            i += 1
            while base + i < n and (_at(s, base + i) == 32 or _at(s, base + i) == 10):
                i += 1
            if base + i >= n:
                return tmp_i
            if _at(s, base + i) != UInt8(91) and _at(s, base + i) != UInt8(40):
                # not a link
                if tmp_i > 0:
                    return tmp_i
                continue
            var cc = _at(s, base + i)
            i += 1
            while base + i < n and _at(s, base + i) != cc:
                if tmp_i == 0 and _at(s, base + i) == c:
                    return i
                i += 1
            if base + i >= n:
                return tmp_i
            i += 1
    return 0


def _helper_emphasis(s: String, from_: Int, c: UInt8) -> Int:
    """`helperEmphasis` over `s[from_:]` (NoIntraEmphasis on): relative end
    of the emphasis content + 1, or 0 for no match."""
    var n = s.byte_length()
    var i: Int = 0
    # skip one symbol if coming from emph3
    if from_ + 1 < n and _at(s, from_) == c and _at(s, from_ + 1) == c:
        i = 1
    while from_ + i < n:
        var length = _find_emph_char(s, from_ + i, c)
        if length == 0:
            return 0
        i += length
        if from_ + i >= n:
            return 0
        if from_ + i + 1 < n and _at(s, from_ + i + 1) == c:
            i += 1
            continue
        if _at(s, from_ + i) == c and not _is_space(_at(s, from_ + i - 1)):
            if not (
                from_ + i + 1 == n
                or _is_space(_at(s, from_ + i + 1))
                or _is_punct(_at(s, from_ + i + 1))
            ):
                continue
            return i + 1
    return 0


def _helper_double_emphasis(s: String, from_: Int, c: UInt8) -> Int:
    """`helperDoubleEmphasis` over `s[from_:]`: relative end of the strong
    content + 2, or 0."""
    var i: Int = 0
    var n = s.byte_length()
    while from_ + i < n:
        var length = _find_emph_char(s, from_ + i, c)
        if length == 0:
            return 0
        i += length
        if (
            from_ + i + 1 < n
            and _at(s, from_ + i) == c
            and _at(s, from_ + i + 1) == c
            and i > 0
            and not _is_space(_at(s, from_ + i - 1))
        ):
            return i + 2
        i += 1
    return 0


def _code_span(s: String, from_: Int) -> Tuple[Int, Int, Int]:
    """`codeSpan` over `s[from_:]` (from_ at the opening backtick run).
    Returns (relative end, content begin, content end) with begin == end
    when the span is blank; end 0 means no matching run."""
    var n = s.byte_length()
    var rest = n - from_
    var nb: Int = 0
    while nb < rest and _at(s, from_ + nb) == UInt8(96):
        nb += 1
    var i: Int = 0
    var end = nb
    while from_ + end < n and i < nb:
        if _at(s, from_ + end) == UInt8(96):
            i += 1
        else:
            i = 0
        end += 1
    if i < nb and from_ + end >= n:
        return (0, 0, 0)
    var f_begin = nb
    while from_ + f_begin < from_ + end and _at(s, from_ + f_begin) == 32:
        f_begin += 1
    var f_end = end - nb
    while f_end > f_begin and _at(s, from_ + f_end - 1) == 32:
        f_end -= 1
    return (end, from_ + f_begin, from_ + f_end)


def _html_span_end(s: String, from_: Int) -> Int:
    """A raw `<tag ...>` span starting at `from_` (at `<`): relative length
    consumed, 0 when this is not a tag (blackfriday `leftAngle`/`tagLength`
    restricted to what cobra man markdown can contain: `<` + optional `/` +
    letter, then non-newline, non-`<` bytes up to `>`). Raw HTML spans are
    dropped by the roff renderer."""
    var n = s.byte_length()
    var i = from_ + 1
    if i < n and _at(s, i) == UInt8(47):
        i += 1
    if i >= n or not (
        (_at(s, i) >= UInt8(65) and _at(s, i) <= UInt8(90))
        or (_at(s, i) >= UInt8(97) and _at(s, i) <= UInt8(122))
    ):
        return 0
    while i < n:
        var c = _at(s, i)
        if c == UInt8(62):
            return i - from_ + 1
        if c == UInt8(10) or c == UInt8(60):
            return 0
        i += 1
    return 0


# ---------------------------------------------------------------------------
# Inline parser
# ---------------------------------------------------------------------------


def _parse_inline_into(mut toks: List[_Tok], content: String):
    """blackfriday `inline()` for the cobra man subset, appending into
    `toks` (emphasis content is recursively parsed, like upstream's
    `p.inline` call on the span content).

    Paragraph/heading content keeps interior newlines inside text runs; a
    single trailing newline (the block terminator) is stripped from the
    final text token exactly like `inline()`'s `data[end-1] == '\\n'`
    fixup."""
    var n = content.byte_length()
    var beg: Int = 0
    var end: Int = 0

    while end < n:
        var c = _at(content, end)
        if c == UInt8(92):
            # escape: `\` + escapeChars byte becomes its own text node
            # (backslash dropped); a trailing lone `\` is dropped.
            if end + 1 < n:
                if _is_escape_char(_at(content, end + 1)):
                    if end > beg:
                        toks.append(_Tok(TOK_TEXT, String(content[byte=beg:end])))
                    toks.append(
                        _Tok(
                            TOK_TEXT,
                            String(content[byte = end + 1 : end + 2]),
                        )
                    )
                    beg = end + 2
                    end = beg
                else:
                    end += 1
            else:
                if end > beg:
                    toks.append(_Tok(TOK_TEXT, String(content[byte=beg:end])))
                beg = end + 1
                end = beg
        elif c == UInt8(96):
            var span = _code_span(content, end)
            if span[0] == 0:
                end += 1
            else:
                if end > beg:
                    toks.append(_Tok(TOK_TEXT, String(content[byte=beg:end])))
                if span[1] != span[2]:
                    toks.append(_Tok(TOK_CODE_OPEN))
                    toks.append(
                        _Tok(TOK_TEXT, String(content[byte = span[1] : span[2]]))
                    )
                    toks.append(_Tok(TOK_CODE_CLOSE))
                beg = end + span[0]
                end = beg
        elif c == UInt8(42) or c == UInt8(95):
            # emphasis / strong (NoIntraEmphasis)
            var rest = n - end
            var consumed: Int
            if rest > 2 and _at(content, end + 1) != c:
                if _is_space(_at(content, end + 1)):
                    end += 1
                    continue
                var r = _helper_emphasis(content, end + 1, c)
                if r == 0:
                    end += 1
                    continue
                if end > beg:
                    toks.append(_Tok(TOK_TEXT, String(content[byte=beg:end])))
                toks.append(_Tok(TOK_EMPH_OPEN))
                # upstream: p.inline(emph, data[:i]) — recursive parse of
                # the span content.
                _parse_inline_into(toks, String(content[byte = end + 1 : end + r]))
                toks.append(_Tok(TOK_EMPH_CLOSE))
                consumed = r + 1
            elif rest > 3 and _at(content, end + 1) == c and _at(content, end + 2) != c:
                if _is_space(_at(content, end + 2)):
                    end += 1
                    continue
                var r = _helper_double_emphasis(content, end + 2, c)
                if r == 0:
                    end += 1
                    continue
                if end > beg:
                    toks.append(_Tok(TOK_TEXT, String(content[byte=beg:end])))
                toks.append(_Tok(TOK_STRONG_OPEN))
                _parse_inline_into(toks, String(content[byte = end + 2 : end + r]))
                toks.append(_Tok(TOK_STRONG_CLOSE))
                consumed = r + 2
            else:
                end += 1
                continue
            beg = end + consumed
            end = beg
        elif c == UInt8(60):
            var consumed = _html_span_end(content, end)
            if consumed == 0:
                end += 1
            else:
                # raw HTML spans are dropped by the roff renderer
                if end > beg:
                    toks.append(_Tok(TOK_TEXT, String(content[byte=beg:end])))
                beg = end + consumed
                end = beg
        elif c == UInt8(32):
            # maybeLineBreak: a space run before a newline. >= 2 spaces are
            # a hard break (the spaces are dropped); a single space before a
            # newline is swallowed, the newline starting the next text run.
            var j = end
            while j < n and _at(content, j) == 32:
                j += 1
            if j < n and _at(content, j) == UInt8(10):
                if j - end >= 2:
                    if end > beg:
                        toks.append(_Tok(TOK_TEXT, String(content[byte=beg:end])))
                    toks.append(_Tok(TOK_HARD_BREAK))
                    beg = j + 1
                    end = beg
                else:
                    if end > beg:
                        toks.append(_Tok(TOK_TEXT, String(content[byte=beg:end])))
                    beg = j
                    end = j
            else:
                end += 1
        else:
            end += 1
    if beg < n:
        var stop = n
        if n > 0 and _at(content, n - 1) == UInt8(10):
            stop = n - 1
        if stop > beg:
            toks.append(_Tok(TOK_TEXT, String(content[byte=beg:stop])))


def _parse_inline(content: String) -> List[_Tok]:
    var toks = List[_Tok]()
    _parse_inline_into(toks, content)
    return toks^


# ---------------------------------------------------------------------------
# Block parser
# ---------------------------------------------------------------------------

comptime BLOCK_TITLE: UInt8 = 0
comptime BLOCK_HEADING: UInt8 = 1
comptime BLOCK_PARAGRAPH: UInt8 = 2
comptime BLOCK_CODE: UInt8 = 3


struct _Block(Copyable, Movable):
    var kind: UInt8
    var content: String

    def __init__(out self, kind: UInt8, content: String):
        self.kind = kind
        self.content = content


@always_inline
def _is_blank_line(line: String) -> Bool:
    """blackfriday `isEmpty`: a line of only spaces/tabs (the newline itself
    is not part of the span here)."""
    var n = line.byte_length()
    var i: Int = 0
    while i < n:
        var c = line.unsafe_ptr()[unsafe_offset=i]
        if c != 32 and c != 9:
            return False
        i += 1
    return True


def _trim_paragraph(raw: String) -> String:
    """blackfriday `renderParagraph` trimming: leading spaces of the first
    line, one trailing newline, trailing spaces."""
    if raw == "":
        return ""
    var beg: Int = 0
    var n = raw.byte_length()
    while beg < n and _at(raw, beg) == 32:
        beg += 1
    var end = n
    if _at(raw, end - 1) == UInt8(10):
        end -= 1
    while end > beg and _at(raw, end - 1) == 32:
        end -= 1
    if end <= beg:
        return ""
    return String(raw[byte=beg:end])


def _parse_blocks(md: String) -> List[_Block]:
    """The block grammar of cobra's man markdown: an optional leading `%`
    title block, `# ` headings, ``` fences, and blank-line separated
    paragraphs (a whitespace-only line is blank and is consumed with the
    terminator, exactly like `paragraph()` + `isEmpty`)."""
    var blocks = List[_Block]()
    var split_lines = md.split("\n")
    # the input always ends with a newline; split then yields a trailing
    # empty piece that is not a line
    var n = len(split_lines)
    if n > 0 and split_lines[n - 1].byte_length() == 0:
        n -= 1
    var lines = List[String](capacity=n)
    for j in range(n):
        lines.append(String(split_lines[j]))
    var i: Int = 0

    # title block: leading lines starting with `%` (Titleblock extension)
    if n > 0 and lines[0].startswith("%"):
        var title = String(lines[0])
        if title.startswith("% "):
            var sliced = String(title[byte = 2 : title.byte_length()])
            title = sliced^
        while i + 1 < n and lines[i + 1].startswith("%"):
            var extra = String(lines[i + 1])
            if extra.startswith("% "):
                var extra_sliced = String(extra[byte = 2 : extra.byte_length()])
                extra = extra_sliced^
            title += "\n" + extra
            i += 1
        blocks.append(_Block(BLOCK_TITLE, title))
        i += 1

    while i < n:
        var line = String(lines[i])
        if _is_blank_line(line):
            i += 1
            continue
        if line == "```":
            var code = String()
            i += 1
            while i < n and lines[i] != "```":
                code += String(lines[i]) + "\n"
                i += 1
            if i < n:
                i += 1  # closing fence
            blocks.append(_Block(BLOCK_CODE, code))
            continue
        if line.startswith("# "):
            var head = String(line[byte = 2 : line.byte_length()])
            # prefixHeading trims trailing spaces
            var hlen = head.byte_length()
            while hlen > 0 and _at(head, hlen - 1) == 32:
                hlen -= 1
            blocks.append(_Block(BLOCK_HEADING, String(head[byte=0:hlen])))
            i += 1
            continue
        # paragraph: lines until a blank line, a heading, or a fence
        # (lazy continuation keeps everything, including tab-indented flag
        # usage lines and `- ` pseudo-list lines)
        var para = String()
        while i < n:
            var cur = String(lines[i])
            if _is_blank_line(cur):
                break
            if cur.startswith("# ") or cur == "```":
                break
            para += String(cur) + "\n"
            i += 1
        var content = _trim_paragraph(para)
        if content != "":
            blocks.append(_Block(BLOCK_PARAGRAPH, content))
    return blocks^


# ---------------------------------------------------------------------------
# Renderer
# ---------------------------------------------------------------------------


def _name_section_text(text: String) -> String:
    """roff.go's NAME special case for one text node: cut on the first
    ` - ` and re-emit it as ` \\- `."""
    var idx = text.find(" - ").or_else(-1)
    if idx < 0:
        return escape_text(text)
    var before = String(text[byte=0:idx])
    var after = String(text[byte = idx + 3 : text.byte_length()])
    return escape_text(before) + " \\- " + escape_text(after)


def _render_inline(toks: List[_Tok], name_section: Bool) -> String:
    var out = String()
    for t in toks:
        if t.kind == TOK_TEXT:
            if name_section:
                out += _name_section_text(t.text)
            else:
                out += escape_text(t.text)
        elif t.kind == TOK_STRONG_OPEN:
            out += STRONG_TAG
        elif t.kind == TOK_STRONG_CLOSE:
            out += STRONG_CLOSE_TAG
        elif t.kind == TOK_EMPH_OPEN:
            out += EMPH_TAG
        elif t.kind == TOK_EMPH_CLOSE:
            out += EMPH_CLOSE_TAG
        elif t.kind == TOK_CODE_OPEN:
            out += CODESPAN_TAG
        elif t.kind == TOK_CODE_CLOSE:
            out += CODESPAN_CLOSE_TAG
        elif t.kind == TOK_HARD_BREAK:
            out += BREAK_TAG
    return out^


def render_man_markdown(md: String) -> String:
    """`md2man.Render` for cobra's man markdown (see module docstring for the
    exact subset). Byte-for-byte what `doc.GenMan` produces upstream:
    `.nh` header, `.TH` for the title block, `\\n\\n.SH ` for further
    level-1 headings, `\\n` after a heading before its paragraph,
    `\\n.PP\\n` between paragraphs and after code blocks, `\\n.EX\\n/.EE\\n`
    for fenced code, and the go-md2man inline font switches."""
    var blocks = _parse_blocks(md)
    var out = String()
    out += ".nh\n"
    var first_header_done = False
    var prev_kind: UInt8 = 255  # none
    var last_heading = String()

    for b in blocks:
        if b.kind == BLOCK_TITLE:
            # The title block is the first heading: `.TH ` + inline content.
            out += ".TH "
            out += _render_inline(_parse_inline(b.content), False)
            first_header_done = True
        elif b.kind == BLOCK_HEADING:
            if not first_header_done:
                var head = _render_inline(_parse_inline(b.content), False)
                out += ".TH " + head
                first_header_done = True
            else:
                var head = _render_inline(_parse_inline(b.content), False)
                out += "\n\n.SH " + head
            last_heading = b.content
        elif b.kind == BLOCK_CODE:
            out += "\n.EX\n" + escape_text(b.content) + ".EE\n"
        elif b.kind == BLOCK_PARAGRAPH:
            if prev_kind == BLOCK_HEADING or prev_kind == BLOCK_TITLE:
                out += "\n"
            else:
                out += "\n.PP\n"
            var is_name_para = (
                prev_kind == BLOCK_HEADING and last_heading.upper() == "NAME"
            )
            out += _render_inline(_parse_inline(b.content), is_name_para)
            out += "\n"
        prev_kind = b.kind
    return out^
