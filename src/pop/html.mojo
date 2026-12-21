"""tui.pop.html: markdown -> HTML for email bodies (POP-010..014).

Uses the tui.glamour AST (the same bounded CommonMark+GFM parse the
renderer uses) and emits simple, email-safe HTML. Raw HTML in the
source is dropped to its text by the glamour inline parser (upstream
goldmark escapes it by default; --unsafe keeps it — not ported).
"""

from tui.glamour.ast import (
    BK_CODE,
    BK_HEADING,
    BK_HR,
    BK_ITEM,
    BK_LIST,
    BK_PARA,
    BK_QUOTE,
    BK_TABLE,
    IK_AUTOLINK,
    IK_BREAK,
    IK_CODE,
    IK_EMPH,
    IK_IMAGE,
    IK_LINK,
    IK_STRIKE,
    IK_STRONG,
    IK_TEXT,
    Block,
    Inline,
)
from tui.glamour.block import parse_document


def _esc(s: String) -> String:
    var out = String()
    for cp in s.codepoint_slices():
        var c = String(cp)
        if c == "&":
            out += "&amp;"
        elif c == "<":
            out += "&lt;"
        elif c == ">":
            out += "&gt;"
        elif c == '"':
            out += "&quot;"
        else:
            out += c
    return out^


def _inlines(nodes: List[Inline]) -> String:
    var out = String()
    for nd in nodes:
        if nd.kind == IK_TEXT:
            out += _esc(nd.text)
        elif nd.kind == IK_CODE:
            out += "<code>" + _esc(nd.text) + "</code>"
        elif nd.kind == IK_EMPH:
            out += "<em>" + _inlines(nd.children) + "</em>"
        elif nd.kind == IK_STRONG:
            out += "<strong>" + _inlines(nd.children) + "</strong>"
        elif nd.kind == IK_STRIKE:
            out += "<del>" + _inlines(nd.children) + "</del>"
        elif nd.kind == IK_LINK:
            out += '<a href="' + _esc(nd.url) + '">' + _inlines(nd.children) + "</a>"
        elif nd.kind == IK_IMAGE:
            out += '<img src="' + _esc(nd.url) + '" alt="' + _esc(nd.text) + '">'
        elif nd.kind == IK_AUTOLINK:
            out += '<a href="' + _esc(nd.text) + '">' + _esc(nd.text) + "</a>"
        elif nd.kind == IK_BREAK:
            out += "<br>\n"
        else:
            out += _inlines(nd.children)
    return out^


def _blocks(blocks: List[Block]) -> String:
    var out = String()
    for b in blocks:
        if b.kind == BK_PARA:
            out += "<p>" + _inlines(b.inlines) + "</p>\n"
        elif b.kind == BK_HEADING:
            var lvl = String(b.level if b.level >= 1 and b.level <= 6 else 1)
            out += "<h" + lvl + ">" + _inlines(b.inlines) + "</h" + lvl + ">\n"
        elif b.kind == BK_CODE:
            var cls = (
                '<pre><code class="language-'
                + _esc(b.lang)
                + '">' if b.lang.byte_length()
                > 0 else "<pre><code>"
            )
            out += cls + _esc(b.text) + "</code></pre>\n"
        elif b.kind == BK_HR:
            out += "<hr>\n"
        elif b.kind == BK_QUOTE:
            out += "<blockquote>\n" + _blocks(b.children) + "</blockquote>\n"
        elif b.kind == BK_LIST:
            var tag = "ol" if b.ordered else "ul"
            var start_attr = (
                ' start="' + String(b.start) + '"' if b.ordered
                and b.start != 1 else String()
            )
            out += "<" + tag + start_attr + ">\n"
            for item in b.children:
                out += "<li>"
                if item.checked >= 0:
                    out += (
                        '<input type="checkbox" disabled'
                        + (" checked" if item.checked == 1 else "")
                        + "> "
                    )
                # Tight items hold bare inline content in children[0].
                var joined = _blocks(item.children)
                if len(item.children) == 1 and item.children[0].kind == BK_PARA:
                    joined = _inlines(item.children[0].inlines)
                out += joined
                out += "</li>\n"
            out += "</" + tag + ">\n"
        elif b.kind == BK_TABLE and b.has_table:
            out += _table_html(b)
    return out^


def _table_html(b: Block) -> String:
    var out = String("<table>\n")
    if len(b.table.header) > 0:
        out += "<thead>\n<tr>"
        for cell in b.table.header:
            out += "<th>" + _inlines(cell) + "</th>"
        out += "</tr>\n</thead>\n"
        if len(b.table.rows) > 0:
            out += "<tbody>\n"
            for r in range(len(b.table.rows)):
                out += "<tr>"
                for cell in b.table.rows[r]:
                    out += "<td>" + _inlines(cell) + "</td>"
                out += "</tr>\n"
            out += "</tbody>\n"
    out += "</table>\n"
    return out^


def markdown_to_html(md: String) raises -> String:
    """POP-010: render markdown to an email HTML body."""
    var blocks = parse_document(md, False, False)
    return _blocks(blocks)
