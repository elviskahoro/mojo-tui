"""tui.glamour.ast — the bounded document tree (D18).

Mojo port of the `charm.land/glamour/v2` rendering model, written from
scratch for behavior only: goldmark's AST is replaced by two small value
trees. `Block` is self-recursive through `List[Block]` (list items are
`BK_ITEM` blocks, so no mutual recursion is needed) and `Inline` is
self-recursive through `List[Inline]`.

Block kinds: paragraph, heading, fenced/indented code, thematic break,
blockquote, list, list item, GFM table. Inline kinds: text, code span,
emphasis, strong, strikethrough, link, image, autolink, hard break.
"""

# Block kinds.
comptime BK_PARA: Int = 0
comptime BK_HEADING: Int = 1
comptime BK_CODE: Int = 2
comptime BK_HR: Int = 3
comptime BK_QUOTE: Int = 4
comptime BK_LIST: Int = 5
comptime BK_ITEM: Int = 6
comptime BK_TABLE: Int = 7

# Inline kinds.
comptime IK_TEXT: Int = 0
comptime IK_CODE: Int = 1
comptime IK_EMPH: Int = 2
comptime IK_STRONG: Int = 3
comptime IK_STRIKE: Int = 4
comptime IK_LINK: Int = 5
comptime IK_IMAGE: Int = 6
comptime IK_AUTOLINK: Int = 7
comptime IK_BREAK: Int = 8


struct Inline(Copyable, Movable):
    """One inline node. `text` holds literal/code/alt/display text."""

    var kind: Int
    var text: String
    var url: String
    var title: String
    var children: List[Inline]

    def __init__(out self, kind: Int, text: String, url: String):
        self.kind = kind
        self.text = text.copy()
        self.url = url.copy()
        self.title = ""
        self.children = List[Inline]()

    def __init__(
        out self,
        kind: Int,
        text: String,
        url: String,
        var children: List[Inline],
    ):
        self.kind = kind
        self.text = text.copy()
        self.url = url.copy()
        self.title = ""
        self.children = children^


struct GTable(Copyable, Movable):
    """A GFM table: per-column alignment (0 none, 1 left, 2 center,
    3 right), the header-row cells and the body rows. Each cell is a
    parsed inline list."""

    var aligns: List[Int]
    var header: List[List[Inline]]
    var rows: List[List[List[Inline]]]

    def __init__(out self):
        self.aligns = List[Int]()
        self.header = List[List[Inline]]()
        self.rows = List[List[List[Inline]]]()


struct Block(Copyable, Movable):
    """One block node.

    - `level`: heading level 1-6.
    - `text`: code content for BK_CODE (lines joined by `\\n`, no
      trailing newline); unused otherwise.
    - `lang`: fenced-code info-string language (first word).
    - `inlines`: parsed inline content for BK_PARA / BK_HEADING.
    - `children`: child blocks for BK_QUOTE; BK_ITEM blocks for
      BK_LIST; content blocks for BK_ITEM.
    - `ordered` / `start`: BK_LIST ordering and first number.
    - `num`: BK_ITEM enumeration number.
    - `checked`: BK_ITEM task state: -1 none, 0 unticked, 1 ticked.
    - `loose`: BK_LIST had a blank line between items or inside one.
    - `table`: BK_TABLE payload (always present; see `has_table`).
    """

    var kind: Int
    var level: Int
    var text: String
    var lang: String
    var inlines: List[Inline]
    var children: List[Block]
    var ordered: Bool
    var start: Int
    var num: Int
    var checked: Int
    var loose: Bool
    var has_table: Bool
    var table: GTable

    def __init__(out self, kind: Int):
        self.kind = kind
        self.level = 0
        self.text = ""
        self.lang = ""
        self.inlines = List[Inline]()
        self.children = List[Block]()
        self.ordered = False
        self.start = 1
        self.num = 0
        self.checked = -1
        self.loose = False
        self.has_table = False
        self.table = GTable()


# ---------------------------------------------------------------------------
# Small string helpers shared by the parser modules. Slicing by byte is
# only used at ASCII boundaries (indentation, markers), where a byte
# index is always a codepoint boundary.
# ---------------------------------------------------------------------------


def _sl(s: String, a: Int, b: Int) -> String:
    """`s[byte=a:b]` as an owned String."""
    return String(s[byte=a:b])


def _chars(s: String) -> List[String]:
    """Split `s` into one String per codepoint."""
    var out = List[String]()
    for cp in s.codepoints():
        out.append(String(cp))
    return out^


def _join(chs: List[String], a: Int, b: Int) -> String:
    """Join codepoints `chs[a:b]`."""
    var out = String()
    for k in range(a, b):
        out += chs[k]
    return out^


def _cp_int(ch: String) -> Int:
    """Codepoint value of a one-codepoint string (0 when empty)."""
    for cp in ch.codepoints():
        return Int(cp)
    return 0


def _is_ws(ch: String) -> Bool:
    return ch == " " or ch == "\t" or ch == "\n" or ch == "\r"


def _is_ascii_punct(ch: String) -> Bool:
    if ch.byte_length() != 1:
        return False
    var c = _cp_int(ch)
    return (
        (c >= 33 and c <= 47)
        or (c >= 58 and c <= 64)
        or (c >= 91 and c <= 96)
        or (c >= 123 and c <= 126)
    )


def _is_punct(ch: String) -> Bool:
    """Punctuation test for flanking rules: ASCII punctuation plus the
    general-punctuation blocks (approximation of Unicode punctuation)."""
    if _is_ascii_punct(ch):
        return True
    var c = _cp_int(ch)
    return (c >= 0x2000 and c <= 0x2FFF) or c == 0x00A1 or c == 0x00BF


def _is_digit(ch: String) -> Bool:
    return ch >= "0" and ch <= "9"


def _is_letter(ch: String) -> Bool:
    return (ch >= "a" and ch <= "z") or (ch >= "A" and ch <= "Z")


def _lower_ascii(s: String) -> String:
    var out = String()
    for cp in s.codepoints():
        var c = Int(cp)
        if c >= 65 and c <= 90:
            out += String(Codepoint(UInt8(c + 32)))
        else:
            out += String(cp)
    return out^


def _strip_tags(html: String) -> String:
    """Drop `<...>` spans, keep the text between them (the documented
    HTML-block simplification: tags are stripped, text is kept)."""
    var chs = _chars(html)
    var n = len(chs)
    var out = String()
    var i = 0
    while i < n:
        if chs[i] == "<":
            var j = i + 1
            var closed = False
            while j < n:
                if chs[j] == ">":
                    closed = True
                    break
                j += 1
            if closed:
                i = j + 1
                continue
        out += chs[i]
        i += 1
    return out^


def inline_plain(nodes: List[Inline]) -> String:
    """Plain-text content of an inline list (markup removed)."""
    var out = String()
    for nd in nodes:
        if nd.kind == IK_TEXT or nd.kind == IK_CODE or nd.kind == IK_AUTOLINK:
            out += nd.text
        elif nd.kind == IK_IMAGE:
            out += nd.text
        elif nd.kind == IK_BREAK:
            out += " "
        else:
            out += inline_plain(nd.children)
    return out^
