"""tui.glamour.styles — themes (upstream `styles/*.json` values) and the
small resolved-style record the renderer composes.

The seven upstream themes (`dark`, `light`, `pink`, `ascii`, `notty`,
`dracula`, `tokyo-night`) are carried as data: SGR colour strings in
upstream's own spellings (256-palette indices or `#RRGGBB`, fed to
`tui.style.color`), heading prefixes, and the textual decorations.
`ascii`/`notty` are the no-ANSI themes (`plain`): they emit no escape
sequences at all and ASCII-only decoration (bullet `-`, task `[x]`,
image arrow `->`), a deliberate tightening of upstream's ascii style,
which still uses `•` and `→`.

Simplifications versus upstream's cascading `StyleConfig`: background
colours of highlighted code tokens are dropped (foreground only), the
document block prefix/suffix become a leading blank line plus the
document margin, and `pink` (whose document has no block prefix) gets
no leading blank line. Unknown theme names raise, like upstream's
`getDefaultStyle` error path.
"""

from tui.style import Style, color


struct EmSpec(Copyable, ImplicitlyCopyable, Movable):
    """A resolved inline style: colour strings ("" = inherit/none) and
    attribute flags. Composed with `_merge_spec` (child wins for
    colours, flags accumulate)."""

    var fg: String
    var bg: String
    var bold: Bool
    var italic: Bool
    var underline: Bool
    var strike: Bool

    def __init__(out self):
        self.fg = ""
        self.bg = ""
        self.bold = False
        self.italic = False
        self.underline = False
        self.strike = False

    def is_plain(self) -> Bool:
        return (
            self.fg == ""
            and self.bg == ""
            and not self.bold
            and not self.italic
            and not self.underline
            and not self.strike
        )


def _merge_spec(base: EmSpec, over: EmSpec) -> EmSpec:
    var out = EmSpec()
    out.fg = over.fg if over.fg != "" else base.fg.copy()
    out.bg = over.bg if over.bg != "" else base.bg.copy()
    out.bold = base.bold or over.bold
    out.italic = base.italic or over.italic
    out.underline = base.underline or over.underline
    out.strike = base.strike or over.strike
    return out^


def _apply_spec(text: String, spec: EmSpec) raises -> String:
    """Render one single-line token through `tui.style.Style`."""
    if text == "" or spec.is_plain():
        return text.copy()
    if text.find("\t").or_else(-1) >= 0:
        # Style.Render converts tabs to spaces; keep code tabs literal
        # by styling the tab-free chunks and rejoining with tabs.
        var parts = List[String]()
        for part in text.split("\t"):
            parts.append(_apply_spec(String(part), spec))
        return String("\t").join(parts)
    var st = Style()
    if spec.fg != "":
        st = st.foreground(color(spec.fg))
    if spec.bg != "":
        st = st.background(color(spec.bg))
    if spec.bold:
        st = st.bold(True)
    if spec.italic:
        st = st.italic(True)
    if spec.underline:
        st = st.underline(True)
    if spec.strike:
        st = st.strikethrough(True)
    var t = text.copy()
    return st.render(t)


struct Theme(Copyable, Movable):
    """One glamour style, flattened to the fields the renderer needs."""

    var plain: Bool
    var leading_blank: Bool
    var margin: Int
    var doc_fg: String
    var heading_fg: List[String]
    var heading_bg: List[String]
    var heading_bold: List[Bool]
    var heading_prefix: List[String]
    var heading_suffix: List[String]
    var emph_fg: String
    var strong_fg: String
    var enum_fg: String
    var link_fg: String
    var link_text_fg: String
    var link_text_bold: Bool
    var image_fg: String
    var image_text_fg: String
    var image_format: String
    var code_fg: String
    var code_bg: String
    var code_prefix: String
    var code_suffix: String
    var code_block_fg: String
    var hr_fg: String
    var hr_text: String
    var quote_token: String
    var quote_fg: String
    var quote_italic: Bool
    var list_indent: Int
    var item_bullet: String
    var task_ticked: String
    var task_unticked: String
    var table_joiner: String
    var table_sep_joiner: String
    var chroma_text: String
    var chroma_kw: String
    var chroma_comment: String
    var chroma_string: String
    var chroma_number: String
    var chroma_type: String
    var chroma_func: String
    var chroma_builtin: String

    def __init__(out self):
        self.plain = False
        self.leading_blank = True
        self.margin = 2
        self.doc_fg = ""
        self.heading_fg = List[String]()
        self.heading_bg = List[String]()
        self.heading_bold = List[Bool]()
        self.heading_prefix = List[String]()
        self.heading_suffix = List[String]()
        self.emph_fg = ""
        self.strong_fg = ""
        self.enum_fg = ""
        self.link_fg = ""
        self.link_text_fg = ""
        self.link_text_bold = False
        self.image_fg = ""
        self.image_text_fg = ""
        self.image_format = "Image: {text} \u2192"
        self.code_fg = ""
        self.code_bg = ""
        self.code_prefix = ""
        self.code_suffix = ""
        self.code_block_fg = ""
        self.hr_fg = ""
        self.hr_text = "--------"
        self.quote_token = "\u2502 "
        self.quote_fg = ""
        self.quote_italic = False
        self.list_indent = 2
        self.item_bullet = "\u2022 "
        self.task_ticked = "[\u2713] "
        self.task_unticked = "[ ] "
        self.table_joiner = " \u2502 "
        self.table_sep_joiner = "-\u253c-"
        self.chroma_text = ""
        self.chroma_kw = ""
        self.chroma_comment = ""
        self.chroma_string = ""
        self.chroma_number = ""
        self.chroma_type = ""
        self.chroma_func = ""
        self.chroma_builtin = ""


def known_theme(name: String) -> Bool:
    return (
        name == "dark"
        or name == "light"
        or name == "pink"
        or name == "ascii"
        or name == "notty"
        or name == "dracula"
        or name == "tokyo-night"
    )


def _six(
    a: String, b: String, c: String, d: String, e: String, f: String
) -> List[String]:
    var out = List[String]()
    out.append(a.copy())
    out.append(b.copy())
    out.append(c.copy())
    out.append(d.copy())
    out.append(e.copy())
    out.append(f.copy())
    return out^


def _sixb(a: Bool, b: Bool, c: Bool, d: Bool, e: Bool, f: Bool) -> List[Bool]:
    var out = List[Bool]()
    out.append(a)
    out.append(b)
    out.append(c)
    out.append(d)
    out.append(e)
    out.append(f)
    return out^


def _num_prefixes() -> List[String]:
    return _six("# ", "## ", "### ", "#### ", "##### ", "###### ")


def _empty_six() -> List[String]:
    return _six("", "", "", "", "", "")


def theme_for(name: String) raises -> Theme:
    """The named theme; raises `Error` for an unknown style name."""
    var th = Theme()
    if name == "dark":
        th.doc_fg = "252"
        th.heading_fg = _six("228", "39", "39", "39", "39", "35")
        th.heading_bg = _six("63", "", "", "", "", "")
        th.heading_bold = _sixb(True, True, True, True, True, False)
        th.heading_prefix = _six(" ", "## ", "### ", "#### ", "##### ", "###### ")
        th.heading_suffix = _six(" ", "", "", "", "", "")
        th.link_fg = "30"
        th.link_text_fg = "35"
        th.link_text_bold = True
        th.image_fg = "212"
        th.image_text_fg = "243"
        th.code_fg = "203"
        th.code_bg = "236"
        th.code_prefix = "\u00a0"
        th.code_suffix = "\u00a0"
        th.code_block_fg = "244"
        th.hr_fg = "240"
        th.chroma_text = "#C4C4C4"
        th.chroma_kw = "#00AAFF"
        th.chroma_comment = "#676767"
        th.chroma_string = "#C69669"
        th.chroma_number = "#6EEFC0"
        th.chroma_type = "#6E6ED8"
        th.chroma_func = "#00D787"
        th.chroma_builtin = "#FF8EC7"
        return th^
    if name == "light":
        th.doc_fg = "234"
        th.heading_fg = _six("228", "27", "27", "27", "27", "27")
        th.heading_bg = _six("63", "", "", "", "", "")
        th.heading_bold = _sixb(True, True, True, True, True, False)
        th.heading_prefix = _six(" ", "## ", "### ", "#### ", "##### ", "###### ")
        th.heading_suffix = _six(" ", "", "", "", "", "")
        th.link_fg = "36"
        th.link_text_fg = "29"
        th.link_text_bold = True
        th.image_fg = "205"
        th.image_text_fg = "243"
        th.code_fg = "203"
        th.code_bg = "254"
        th.code_prefix = "\u00a0"
        th.code_suffix = "\u00a0"
        th.code_block_fg = "242"
        th.hr_fg = "249"
        th.chroma_text = "#2A2A2A"
        th.chroma_kw = "#279EFC"
        th.chroma_comment = "#8D8D8D"
        th.chroma_string = "#7E5B38"
        th.chroma_number = "#22CCAE"
        th.chroma_type = "#7049C2"
        th.chroma_func = "#019F57"
        th.chroma_builtin = "#0A1BB1"
        return th^
    if name == "pink":
        th.leading_blank = False
        th.doc_fg = ""
        th.heading_fg = _six("212", "212", "212", "212", "212", "212")
        th.heading_bg = _empty_six()
        th.heading_bold = _sixb(True, True, True, True, True, False)
        th.heading_prefix = _six(
            "", "\u258c ", "\u2503 ", "\u2502 ", "\u2506 ", "\u250a "
        )
        th.heading_suffix = _empty_six()
        th.link_fg = "99"
        th.link_text_bold = True
        th.image_text_fg = ""
        th.image_format = "Image: {text}"
        th.code_fg = "212"
        th.code_bg = "236"
        th.code_prefix = "\u00a0"
        th.code_suffix = "\u00a0"
        th.hr_fg = "212"
        th.hr_text = "\u2500\u2500\u2500\u2500\u2500\u2500"
        return th^
    if name == "dracula":
        th.doc_fg = "#f8f8f2"
        th.heading_fg = _six(
            "#bd93f9", "#bd93f9", "#bd93f9", "#bd93f9", "#bd93f9", "#bd93f9"
        )
        th.heading_bg = _empty_six()
        th.heading_bold = _sixb(True, True, True, True, True, True)
        th.heading_prefix = _num_prefixes()
        th.heading_suffix = _empty_six()
        th.emph_fg = "#f1fa8c"
        th.strong_fg = "#ffb86c"
        th.enum_fg = "#8be9fd"
        th.link_fg = "#8be9fd"
        th.link_text_fg = "#ff79c6"
        th.image_fg = "#8be9fd"
        th.image_text_fg = "#ff79c6"
        th.code_fg = "#50fa7b"
        th.quote_token = "  "
        th.quote_fg = "#f1fa8c"
        th.quote_italic = True
        th.hr_fg = "#6272A4"
        th.chroma_text = "#f8f8f2"
        th.chroma_kw = "#ff79c6"
        th.chroma_comment = "#6272A4"
        th.chroma_string = "#f1fa8c"
        th.chroma_number = "#6EEFC0"
        th.chroma_type = "#8be9fd"
        th.chroma_func = "#50fa7b"
        th.chroma_builtin = "#8be9fd"
        th.code_block_fg = "#ffb86c"
        return th^
    if name == "tokyo-night":
        th.doc_fg = "#a9b1d6"
        th.heading_fg = _six(
            "#bb9af7", "#bb9af7", "#bb9af7", "#bb9af7", "#bb9af7", "#bb9af7"
        )
        th.heading_bg = _empty_six()
        th.heading_bold = _sixb(True, True, True, True, True, True)
        th.heading_prefix = _num_prefixes()
        th.heading_suffix = _empty_six()
        th.enum_fg = "#7aa2f7"
        th.link_fg = "#7aa2f7"
        th.link_text_fg = "#2ac3de"
        th.image_fg = "#7aa2f7"
        th.image_text_fg = "#2ac3de"
        th.code_fg = "#9ece6a"
        th.hr_fg = "#565f89"
        th.chroma_text = "#a9b1d6"
        th.chroma_kw = "#2ac3de"
        th.chroma_comment = "#565f89"
        th.chroma_string = "#e0af68"
        th.chroma_type = "#7aa2f7"
        th.chroma_func = "#9ece6a"
        th.chroma_builtin = "#7aa2f7"
        th.code_block_fg = "#ff9e64"
        return th^
    if name == "ascii" or name == "notty":
        th.plain = True
        th.doc_fg = ""
        th.heading_fg = _empty_six()
        th.heading_bg = _empty_six()
        th.heading_bold = _sixb(False, False, False, False, False, False)
        th.heading_prefix = _num_prefixes()
        th.heading_suffix = _empty_six()
        th.image_format = "Image: {text} ->"
        th.code_prefix = "`"
        th.code_suffix = "`"
        th.quote_token = "| "
        th.list_indent = 4
        th.item_bullet = "- "
        th.task_ticked = "[x] "
        th.table_joiner = " | "
        th.table_sep_joiner = "-|-"
        return th^
    raise Error('glamour: unknown style "' + name + '"')
