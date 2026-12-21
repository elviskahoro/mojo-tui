"""tui.glamour.render — turn `Block` trees into ANSI lines.

Inline nodes flatten to styled segments, then to word atoms, and a
greedy wrapper breaks lines at word boundaries (never inside an ANSI
sequence, since wrapping happens before styling). Headings, quotes,
lists, tasks, tables and code blocks render per theme; code goes
through the lexer set. Framing: an optional leading blank line, the
document margin on every non-blank line, and a trailing newline.

Documented simplifications versus upstream glamour: no OSC 8
hyperlinks (the URL is shown as text instead), link URLs render as
`text (url)` with parens, code highlighting is foreground-only (no
chroma background), blockquote tokens are unstyled, tables are
aligned text columns with a dash separator (no lipgloss table box,
no link footnotes, over-wide tables shrink then truncate cells), and
unknown code languages render plain.
"""

from tui.style.text import width as text_width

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
    inline_plain,
)
from tui.glamour.lexer import (
    LEX_UNKNOWN,
    LK_BUILTIN,
    LK_COMMENT,
    LK_FUNC,
    LK_KEYWORD,
    LK_NUMBER,
    LK_PLAIN,
    LK_STRING,
    LK_TYPE,
    lexer_kind,
    tokenize_code,
)
from tui.glamour.styles import EmSpec, Theme, _apply_spec, _merge_spec


def _apply(theme: Theme, text: String, spec: EmSpec) raises -> String:
    """Style a token; plain themes never emit escapes."""
    if theme.plain:
        return text.copy()
    return _apply_spec(text, spec)


def _spaces(n: Int) -> String:
    var out = String()
    for _ in range(n):
        out += " "
    return out^


def _rstrip_spaces(s: String) -> String:
    var out = s.copy()
    while out.endswith(" "):
        var t = _sl(out, 0, out.byte_length() - 1)
        out = t^
    return out^


def _doc_spec(theme: Theme) -> EmSpec:
    var s = EmSpec()
    s.fg = theme.doc_fg.copy()
    return s^


def _heading_spec(theme: Theme, level: Int) -> EmSpec:
    var s = EmSpec()
    var lv = level
    if lv < 1:
        lv = 1
    if lv > 6:
        lv = 6
    s.fg = theme.heading_fg[lv - 1].copy()
    s.bg = theme.heading_bg[lv - 1].copy()
    s.bold = theme.heading_bold[lv - 1]
    return s^


def _fg_spec(fg: String, bold: Bool, italic: Bool, ul: Bool, strike: Bool) -> EmSpec:
    var s = EmSpec()
    s.fg = fg.copy()
    s.bold = bold
    s.italic = italic
    s.underline = ul
    s.strike = strike
    return s^


struct Seg(Copyable, Movable):
    var text: String
    var spec: EmSpec
    var hard: Bool

    def __init__(out self, text: String, spec: EmSpec):
        self.text = text.copy()
        self.spec = spec.copy()
        self.hard = False

    def __init__(out self, text: String, spec: EmSpec, hard: Bool):
        self.text = text.copy()
        self.spec = spec.copy()
        self.hard = hard


struct Atom(Copyable, Movable):
    var word: String
    var spec: EmSpec
    var spaces: Int
    var hard: Bool

    def __init__(out self, word: String, spec: EmSpec, spaces: Int, hard: Bool):
        self.word = word.copy()
        self.spec = spec.copy()
        self.spaces = spaces
        self.hard = hard


def _marker_wrap(mut segs: List[Seg], start: Int, marker: String):
    """Plain-theme decoration: wrap segments[start:] with a marker."""
    if len(segs) <= start:
        return
    var last = segs.pop()
    if len(segs) == start:
        var only = last.text.copy()
        last.text = marker + only + marker
    else:
        last.text += marker
        segs.append(last^)
        var first = segs[start].copy()
        var ftext = first.text.copy()
        first.text = marker + ftext
        segs[start] = first^
        return
    segs.append(last^)


def _flatten(nodes: List[Inline], base: EmSpec, theme: Theme, mut segs: List[Seg]):
    for nd in nodes:
        var kind = nd.kind
        if kind == 0:  # text
            segs.append(Seg(nd.text, base))
        elif kind == 1:  # code span
            var cs = EmSpec()
            cs.fg = theme.code_fg.copy()
            cs.bg = theme.code_bg.copy()
            var spec = _merge_spec(base, cs)
            segs.append(Seg(theme.code_prefix + nd.text + theme.code_suffix, spec))
        elif kind == 2:  # emphasis
            var start = len(segs)
            var spec2 = _merge_spec(
                base, _fg_spec(theme.emph_fg, False, True, False, False)
            )
            _flatten(nd.children, spec2, theme, segs)
            if theme.plain:
                _marker_wrap(segs, start, "*")
        elif kind == 3:  # strong
            var start2 = len(segs)
            var spec3 = _merge_spec(
                base, _fg_spec(theme.strong_fg, True, False, False, False)
            )
            _flatten(nd.children, spec3, theme, segs)
            if theme.plain:
                _marker_wrap(segs, start2, "**")
        elif kind == 4:  # strikethrough
            var start3 = len(segs)
            var spec4 = _merge_spec(base, _fg_spec("", False, False, False, True))
            _flatten(nd.children, spec4, theme, segs)
            if theme.plain:
                _marker_wrap(segs, start3, "~~")
        elif kind == 5:  # link: text, then (url) unless text == url
            var ts = _merge_spec(
                base,
                _fg_spec(theme.link_text_fg, theme.link_text_bold, False, False, False),
            )
            _flatten(nd.children, ts, theme, segs)
            var display = inline_plain(nd.children)
            if nd.url != "":
                var ls = _merge_spec(
                    base, _fg_spec(theme.link_fg, False, False, True, False)
                )
                if display == "":
                    segs.append(Seg(nd.url, ls))
                elif nd.url != display:
                    segs.append(Seg(" (" + nd.url + ")", ls))
        elif kind == 6:  # image
            var its = _merge_spec(
                base, _fg_spec(theme.image_text_fg, False, False, False, False)
            )
            var ispec = _merge_spec(
                base, _fg_spec(theme.image_fg, False, False, True, False)
            )
            if nd.text != "":
                var txt = theme.image_format.replace("{text}", nd.text)
                segs.append(Seg(txt, its))
                if nd.url != "":
                    segs.append(Seg(" " + nd.url, ispec))
            elif nd.url != "":
                segs.append(Seg(nd.url, ispec))
        elif kind == 7:  # autolink: display only, underlined
            var aspec = _merge_spec(
                base,
                _fg_spec(theme.link_text_fg, theme.link_text_bold, False, True, False),
            )
            segs.append(Seg(nd.text, aspec))
        elif kind == 8:  # hard break
            segs.append(Seg(String(""), base, True))


def _atoms_from_segs(segs: List[Seg]) -> List[Atom]:
    var atoms = List[Atom]()
    var pending = 0
    for seg in segs:
        if seg.hard:
            atoms.append(Atom(String(""), seg.spec, 0, True))
            pending = 0
            continue
        var chs = _chars(seg.text)
        var n = len(chs)
        var i = 0
        while i < n:
            if chs[i] == " ":
                pending += 1
                i += 1
                continue
            var j = i
            while j < n and chs[j] != " ":
                j += 1
            var word = _join(chs, i, j)
            atoms.append(Atom(word, seg.spec, pending, False))
            pending = 0
            i = j
    return atoms^


def _split_word(word: String, maxw: Int) -> List[String]:
    var out = List[String]()
    var limit = maxw
    if limit < 1:
        limit = 1
    var cur = String()
    var cur_w = 0
    for ch in _chars(word):
        var one = ch.copy()
        var cw = text_width(one)
        if cur_w > 0 and cur_w + cw > limit:
            out.append(cur^)
            cur = String("")
            cur_w = 0
        cur += one
        cur_w += cw
    if cur != "":
        out.append(cur^)
    if len(out) == 0:
        out.append(String(""))
    return out^


def _wrap_atoms(
    atoms: List[Atom], theme: Theme, width: Int, first_width: Int
) raises -> List[String]:
    var eff = width if width > 0 else 1000000
    var eff_first = first_width if first_width > 0 else eff
    var lines = List[String]()
    var cur = String()
    var cur_w = 0
    var first = True
    for atom in atoms:
        if atom.hard:
            lines.append(cur.copy())
            cur = String("")
            cur_w = 0
            first = False
            continue
        var limit = eff_first if first else eff
        var ww = text_width(atom.word)
        if eff < 1000000 and ww > limit:
            if cur_w > 0:
                lines.append(cur.copy())
                cur = String("")
                cur_w = 0
                first = False
                limit = eff
            var chunks = _split_word(atom.word, limit)
            for chunk in chunks:
                if cur_w > 0:
                    lines.append(cur.copy())
                    cur = String("")
                    cur_w = 0
                    first = False
                var ctext = chunk.copy()
                cur = _apply(theme, ctext, atom.spec)
                cur_w = text_width(ctext)
            continue
        var sp = atom.spaces if cur_w > 0 else 0
        if cur_w > 0 and cur_w + sp + ww > limit:
            lines.append(cur.copy())
            cur = String("")
            cur_w = 0
            first = False
            sp = 0
        if sp > 0:
            cur += _apply(theme, _spaces(sp), atom.spec)
        var wtext = atom.word.copy()
        cur += _apply(theme, wtext, atom.spec)
        cur_w += sp + ww
    lines.append(cur^)
    return lines^


def _tokens_to_lines(
    nodes: List[Inline],
    base: EmSpec,
    theme: Theme,
    width: Int,
    first_width: Int,
) raises -> List[String]:
    var segs = List[Seg]()
    _flatten(nodes, base, theme, segs)
    var atoms = _atoms_from_segs(segs)
    var lines = _wrap_atoms(atoms, theme, width, first_width)
    while len(lines) > 1 and lines[len(lines) - 1] == "":
        _ = lines.pop()
    return lines^


def _inline_to_string(nodes: List[Inline], base: EmSpec, theme: Theme) raises -> String:
    var segs = List[Seg]()
    _flatten(nodes, base, theme, segs)
    var out = String()
    for seg in segs:
        if seg.hard:
            out += " "
        else:
            var t = seg.text.copy()
            out += _apply(theme, t, seg.spec)
    return out^


def _chroma_fg(theme: Theme, kind: Int) -> String:
    if kind == LK_KEYWORD:
        return theme.chroma_kw.copy()
    if kind == LK_COMMENT:
        return theme.chroma_comment.copy()
    if kind == LK_STRING:
        return theme.chroma_string.copy()
    if kind == LK_NUMBER:
        return theme.chroma_number.copy()
    if kind == LK_TYPE:
        return theme.chroma_type.copy()
    if kind == LK_FUNC:
        return theme.chroma_func.copy()
    if kind == LK_BUILTIN:
        return theme.chroma_builtin.copy()
    return theme.chroma_text.copy()


def highlight_lines(
    code: String, language: String, theme: Theme
) raises -> List[String]:
    """Highlighted code as styled lines (plain for plain themes and
    unknown languages)."""
    if theme.plain or lexer_kind(language) == LEX_UNKNOWN:
        var plain = List[String]()
        for part in code.split("\n"):
            plain.append(String(part))
        return plain^
    var toks = tokenize_code(code, language)
    var lines = List[String]()
    var cur = String()
    for tok in toks:
        var spec = EmSpec()
        spec.fg = _chroma_fg(theme, tok.kind)
        var pieces = List[String]()
        for part in tok.text.split("\n"):
            pieces.append(String(part))
        for pi in range(len(pieces)):
            if pi > 0:
                lines.append(cur.copy())
                cur = String("")
            var piece = pieces[pi].copy()
            cur += _apply(theme, piece, spec)
    lines.append(cur^)
    return lines^


def _cut_width(s: String, maxw: Int) -> String:
    var out = String()
    var w = 0
    for ch in _chars(s):
        var one = ch.copy()
        var cw = text_width(one)
        if w + cw > maxw:
            break
        out += one
        w += cw
    return out^


def _render_blocks(
    blocks: List[Block],
    theme: Theme,
    width: Int,
    base: EmSpec,
    depth: Int,
    tight: Bool,
) raises -> List[String]:
    var out = List[String]()
    var first_block = True
    var prev_kind = -1
    for b in blocks:
        var blines = _render_block(b, theme, width, base, depth, tight)
        if len(blines) == 0:
            continue
        if not first_block:
            # Inside a list item, a sublist follows the item text
            # directly (tight rendering); everything else is separated
            # by a blank line.
            var no_sep = tight and prev_kind == BK_PARA and b.kind == BK_LIST
            if not no_sep:
                out.append(String(""))
        first_block = False
        prev_kind = b.kind
        for l in blines:
            out.append(l.copy())
    return out^


def _render_block(
    b: Block, theme: Theme, width: Int, base: EmSpec, depth: Int, tight: Bool
) raises -> List[String]:
    var kind = b.kind
    if kind == BK_PARA:
        return _tokens_to_lines(b.inlines, base, theme, width, width)
    if kind == BK_HEADING:
        var level = b.level
        if level < 1:
            level = 1
        if level > 6:
            level = 6
        var hspec = _merge_spec(base, _heading_spec(theme, level))
        var prefix = theme.heading_prefix[level - 1].copy()
        var pw = text_width(prefix)
        var fw = width - pw if width > 0 else 0
        if width > 0 and fw < 1:
            fw = 1
        var lines = _tokens_to_lines(b.inlines, hspec, theme, width, fw)
        var first_line = lines[0].copy()
        lines[0] = _apply(theme, prefix, hspec) + first_line
        var suffix = theme.heading_suffix[level - 1].copy()
        if suffix != "":
            var last_line = lines[len(lines) - 1].copy()
            lines[len(lines) - 1] = last_line + _apply(theme, suffix, hspec)
        return lines^
    if kind == BK_CODE:
        var lang = b.lang.copy()
        var text = b.text.copy()
        return highlight_lines(text, lang, theme)
    if kind == BK_HR:
        var spec = EmSpec()
        spec.fg = theme.hr_fg.copy()
        var line = _apply(theme, theme.hr_text, spec)
        var out = List[String]()
        out.append(line^)
        return out^
    if kind == BK_QUOTE:
        var token = theme.quote_token.copy()
        var tw = text_width(token)
        var inner_w = width
        if width > 0:
            inner_w = width - tw
            if inner_w < 1:
                inner_w = 1
        var qspec = _merge_spec(
            base, _fg_spec(theme.quote_fg, False, theme.quote_italic, False, False)
        )
        var inner = _render_blocks(b.children, theme, inner_w, qspec, depth, tight)
        var token_trim = _rstrip_spaces(token)
        var out2 = List[String]()
        for l in inner:
            var one = l.copy()
            if one == "":
                if token_trim != "":
                    out2.append(_apply(theme, token_trim, qspec))
                else:
                    out2.append(String(""))
            else:
                out2.append(token + one)
        return out2^
    if kind == BK_LIST:
        return _render_list(b, theme, width, base, depth)
    if kind == BK_TABLE:
        var tbl = b.table.copy()
        return _render_table(tbl, theme, width, base)
    return List[String]()


def _render_list(
    b: Block, theme: Theme, width: Int, base: EmSpec, depth: Int
) raises -> List[String]:
    var indent = _spaces(depth * theme.list_indent)
    var avail = width
    if avail > 0:
        avail = width - depth * theme.list_indent
        if avail < 1:
            avail = 1
    var enum_spec = _merge_spec(
        base, _fg_spec(theme.enum_fg, False, False, False, False)
    )
    var lines = List[String]()
    for idx in range(len(b.children)):
        var item = b.children[idx].copy()
        if item.kind != BK_ITEM:
            continue
        var prefix_plain = String()
        if b.ordered:
            prefix_plain = String(item.num) + ". "
        else:
            prefix_plain = theme.item_bullet.copy()
        var task_str = String("")
        if item.checked == 1:
            task_str = theme.task_ticked.copy()
        elif item.checked == 0:
            task_str = theme.task_unticked.copy()
        var prefix_w = text_width(prefix_plain) + text_width(task_str)
        var child_w = 0
        if width > 0:
            child_w = avail - prefix_w
            if child_w < 1:
                child_w = 1
        var child_lines = _render_blocks(item.children, theme, child_w, base, 1, True)
        if len(child_lines) == 0:
            child_lines.append(String(""))
        var prefix_styled = String()
        if b.ordered:
            var pp = prefix_plain.copy()
            prefix_styled = _apply(theme, pp, enum_spec)
        else:
            prefix_styled = prefix_plain.copy()
        var full_prefix = prefix_styled + task_str
        var hang = _spaces(prefix_w)
        for li in range(len(child_lines)):
            var cl = child_lines[li].copy()
            if li == 0:
                if cl == "" and len(child_lines) == 1:
                    lines.append(_rstrip_spaces(indent + full_prefix))
                else:
                    lines.append(indent + full_prefix + cl)
            elif cl == "":
                lines.append(String(""))
            else:
                lines.append(indent + hang + cl)
        if b.loose and idx + 1 < len(b.children):
            lines.append(String(""))
    return lines^


def _render_table(
    tbl: GTable, theme: Theme, width: Int, base: EmSpec
) raises -> List[String]:
    var ncols = len(tbl.aligns)
    var out = List[String]()
    if ncols == 0:
        return out^
    var hspec_over = EmSpec()
    hspec_over.bold = True
    var hspec = _merge_spec(base, hspec_over)
    var header_strs = List[String]()
    for ci in range(ncols):
        var cell = List[Inline]()
        if ci < len(tbl.header):
            cell = tbl.header[ci].copy()
        header_strs.append(_inline_to_string(cell, hspec, theme))
    var row_strs = List[List[String]]()
    for r in tbl.rows:
        var row = List[String]()
        for ci in range(ncols):
            var cell2 = List[Inline]()
            if ci < len(r):
                cell2 = r[ci].copy()
            row.append(_inline_to_string(cell2, base, theme))
        row_strs.append(row^)
    var colw = List[Int]()
    for ci in range(ncols):
        var w = 1
        var hw = text_width(header_strs[ci])
        if hw > w:
            w = hw
        for row2 in row_strs:
            var rw = text_width(row2[ci])
            if rw > w:
                w = rw
        colw.append(w)
    var joiner_w = text_width(theme.table_joiner)
    var total = joiner_w * (ncols - 1)
    for w2 in colw:
        total += w2
    if width > 0 and total > width:
        var shrinking = True
        while shrinking and total > width:
            var widest = -1
            var widest_w = 3
            for ci in range(ncols):
                if colw[ci] > widest_w:
                    # strict > keeps the first widest column
                    if widest < 0 or colw[ci] > colw[widest]:
                        widest = ci
                        widest_w = colw[ci]
            if widest < 0:
                shrinking = False
            else:
                colw[widest] -= 1
                total -= 1
    var truncated = List[Bool]()
    for ci in range(ncols):
        truncated.append(text_width(header_strs[ci]) > colw[ci])
    var header_cells = List[String]()
    for ci in range(ncols):
        var cell3 = List[Inline]()
        if ci < len(tbl.header):
            cell3 = tbl.header[ci].copy()
        header_cells.append(
            _pad_cell(
                header_strs[ci],
                inline_plain(cell3),
                hspec,
                theme,
                colw[ci],
                tbl.aligns[ci],
            )
        )
    out.append(String(theme.table_joiner).join(header_cells))
    var segs = List[String]()
    for ci in range(ncols):
        segs.append(_spaces(colw[ci]).replace(" ", "-"))
    out.append(String(theme.table_sep_joiner).join(segs))
    for ri in range(len(row_strs)):
        var cells_out = List[String]()
        for ci in range(ncols):
            var raw = row_strs[ri][ci].copy()
            var src = List[Inline]()
            if ci < len(tbl.rows[ri]):
                src = tbl.rows[ri][ci].copy()
            cells_out.append(
                _pad_cell(raw, inline_plain(src), base, theme, colw[ci], tbl.aligns[ci])
            )
        out.append(String(theme.table_joiner).join(cells_out))
    return out^


def _pad_cell(
    styled: String,
    plain: String,
    spec: EmSpec,
    theme: Theme,
    colw: Int,
    align: Int,
) raises -> String:
    var w = text_width(styled)
    var text = styled.copy()
    if w > colw:
        var cut = _cut_width(plain, colw)
        text = _apply(theme, cut, spec)
        return text^
    var diff = colw - w
    if align == 3:
        return _spaces(diff) + text
    if align == 2:
        var left = diff // 2
        return _spaces(left) + text + _spaces(diff - left)
    return text + _spaces(diff)


def render_document(blocks: List[Block], theme: Theme, width: Int) raises -> String:
    var doc = _doc_spec(theme)
    var lines = _render_blocks(blocks, theme, width, doc, 0, False)
    if len(lines) == 0:
        return "\n"
    var margin = _spaces(theme.margin)
    var out = List[String]()
    for l in lines:
        var one = l.copy()
        if one == "":
            out.append(String(""))
        else:
            out.append(margin + one)
    var body = String("\n").join(out)
    var prefix = "\n" if theme.leading_blank else String("")
    return prefix + body + "\n"
