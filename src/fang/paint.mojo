"""tui.fang.paint: colouring for the help and error pages (CLI-009, CLI-154,
CLI-148, CLI-106).

A `Painter` wraps the `Styles` built from the colour scheme. A default
(off) painter returns every string unchanged, so the plain renderers stay
byte-identical. The page layout is computed by the plain renderers; the
painter only wraps visible text in SGR, so stripping the escapes from a
painted page gives the plain page (plus the codeblock padding rows that
CLI-148 adds when colour is on).

Styles are built lazily: `make_painter` is called only when a page is
actually rendered with a colour-capable profile (CLI-009).

Command-row keys follow upstream `styleUsage(sc, Program, false)`
(`style_command_key`).
"""

from tui.fang.core import ColorScheme
from tui.fang.theme import Styles, make_styles
from tui.style import Style


struct Painter(Copyable, Movable):
    var enabled: Bool
    var codeblock_bg: Bool
    var title_style: Style
    var text: Style
    var flag_desc_st: Style
    var flag_default_st: Style
    var program_flag_st: Style
    var program_command_st: Style
    var program_dimmed_st: Style
    var error_header_st: Style
    var cb_text: Style
    var cb_comment_st: Style
    var cb_name_st: Style
    var cb_command_st: Style
    var cb_flag_st: Style
    var cb_argument_st: Style
    var cb_dimmed_st: Style
    var cb_quoted_st: Style

    def __init__(out self):
        self.enabled = False
        self.codeblock_bg = False
        self.title_style = Style()
        self.text = Style()
        self.flag_desc_st = Style()
        self.flag_default_st = Style()
        self.program_flag_st = Style()
        self.program_command_st = Style()
        self.program_dimmed_st = Style()
        self.error_header_st = Style()
        self.cb_text = Style()
        self.cb_comment_st = Style()
        self.cb_name_st = Style()
        self.cb_command_st = Style()
        self.cb_flag_st = Style()
        self.cb_argument_st = Style()
        self.cb_dimmed_st = Style()
        self.cb_quoted_st = Style()

    def __init__(out self, styles: Styles, codeblock_bg: Bool):
        self.enabled = True
        self.codeblock_bg = codeblock_bg
        # Bare fg/bold title: margins and padding are layout, which the
        # plain renderer already produced.
        self.title_style = (
            styles.title.unset_padding().unset_margins().unset_transform()
        )
        self.text = styles.text.copy()
        self.flag_desc_st = styles.flag_description.copy()
        self.flag_default_st = styles.flag_default.copy()
        self.program_flag_st = styles.program_flag.copy()
        self.program_command_st = styles.program_command.copy()
        self.program_dimmed_st = styles.program_dimmed_argument.copy()
        self.error_header_st = styles.error_header.unset_margins()
        self.cb_text = styles.codeblock_text.copy()
        self.cb_comment_st = styles.codeblock_comment.copy()
        self.cb_name_st = styles.codeblock_program_name.copy()
        self.cb_command_st = styles.codeblock_program_command.copy()
        self.cb_flag_st = styles.codeblock_program_flag.copy()
        self.cb_argument_st = styles.codeblock_program_argument.copy()
        self.cb_dimmed_st = styles.codeblock_program_dimmed_argument.copy()
        self.cb_quoted_st = styles.codeblock_program_quoted_string.copy()

    def on(self) -> Bool:
        return self.enabled

    def use_codeblock_padding(self) -> Bool:
        """CLI-148: vertical codeblock padding only with colour and a
        codeblock background."""
        return self.enabled and self.codeblock_bg

    def _paint(self, st: Style, s: String) -> String:
        if not self.enabled or s == "":
            return s
        var t = s
        return st.render(t)

    def text_(self, s: String) -> String:
        return self._paint(self.text, s)

    def title(self, s: String) -> String:
        return self._paint(self.title_style, s)

    def flag_desc(self, s: String) -> String:
        return self._paint(self.flag_desc_st, s)

    def flag_default(self, s: String) -> String:
        return self._paint(self.flag_default_st, s)

    def program_flag(self, s: String) -> String:
        return self._paint(self.program_flag_st, s)

    def program_command(self, s: String) -> String:
        return self._paint(self.program_command_st, s)

    def program_dimmed(self, s: String) -> String:
        return self._paint(self.program_dimmed_st, s)

    def error_header(self) -> String:
        """The ` ERROR ` badge (padding 1 each side, no margins)."""
        if not self.enabled:
            return " ERROR "
        return self.error_header_st.render()

    def cb(self, s: String) -> String:
        return self._paint(self.cb_text, s)

    def cb_comment(self, s: String) -> String:
        return self._paint(self.cb_comment_st, s)

    def cb_name(self, s: String) -> String:
        return self._paint(self.cb_name_st, s)

    def cb_command(self, s: String) -> String:
        return self._paint(self.cb_command_st, s)

    def cb_flag(self, s: String) -> String:
        return self._paint(self.cb_flag_st, s)

    def cb_argument(self, s: String) -> String:
        return self._paint(self.cb_argument_st, s)

    def cb_dimmed(self, s: String) -> String:
        return self._paint(self.cb_dimmed_st, s)

    def cb_quoted(self, s: String) -> String:
        return self._paint(self.cb_quoted_st, s)


def make_painter(scheme: ColorScheme, width: Int) raises -> Painter:
    """CLI-009: build the styles now (at help/error time)."""
    var has_bg = scheme.get("codeblock") != ""
    var st = make_styles(scheme, width)
    return Painter(st, has_bg)


# -- usage and example highlighting --------------------------------------------


def _fields(line: String) -> List[String]:
    var out = List[String]()
    for w in line.split(" "):
        if w.byte_length() > 0:
            out.append(String(w))
    return out^


def style_usage_line(line: String, first: Bool, p: Painter) -> String:
    """CLI-144, as upstream `styleUsage` (complete form): the program name in
    the Name style, the path words after it one Command run that carries its
    leading space, then each following token with its own leading space
    inside the span: bracketed tokens DimmedArgument, others Command.
    `first` is false for wrapped continuations (all tokens dimmed)."""
    if not p.on():
        return line
    var toks = _fields(line)
    var out = String()
    if not first:
        for i in range(len(toks)):
            if i > 0:
                out += p.cb(" ")
            out += p.cb_dimmed(toks[i])
        return out^
    var i = 0
    if i < len(toks) and not toks[i].startswith("["):
        out += p.cb_name(toks[i])
        i += 1
    var path = String()
    while i < len(toks) and not toks[i].startswith("["):
        path += " " + toks[i]
        i += 1
    if path != "":
        out += p.cb_command(path)
    while i < len(toks):
        if toks[i].startswith("["):
            out += p.cb_dimmed(" " + toks[i])
        else:
            out += p.cb_command(" " + toks[i])
        i += 1
    return out^


def _is_dimmed_token(t: String) -> Bool:
    return t == "\\" or t == "|" or t == "||" or t == "-" or t == "&" or t == "&&"


def _is_redirect(t: String) -> Bool:
    return (
        t.startswith(">>")
        or t.startswith("2>>")
        or t.startswith("&>")
        or t.startswith("2>")
        or t.startswith("1>")
        or t.startswith(">")
        or t.startswith("<")
    )


def _is_quote_char(c: String) -> Bool:
    return c == '"' or c == "'"


def _first_char(s: String) -> String:
    for cp in s.codepoint_slices():
        return String(cp)
    return String()


def _last_char(s: String) -> String:
    var last = String()
    for cp in s.codepoint_slices():
        last = String(cp)
    return last^


def style_example_line(
    line: String,
    root_names: List[String],
    command_paths: List[String],
    p: Painter,
) -> String:
    """CLI-154: highlight one example line. Leading spaces (the CLI-153
    continuation indent) stay as codeblock padding."""
    if not p.on():
        return line
    var lead = 0
    for cp in line.codepoint_slices():
        if cp == " ":
            lead += 1
        else:
            break
    var body = String(line[byte=lead:])
    var out = p.cb(String(" ") * lead)
    if body.startswith("# "):
        return out + p.cb_comment(body)
    var program_seen = False
    var clean = List[String]()
    var in_quote = False
    var quote_text = String()
    var quote_char = String()
    var redirect_target = False
    var first_tok = True
    for t in _fields(body):
        var piece = String()
        if in_quote:
            quote_text += " " + t
            if _last_char(t) == quote_char:
                piece = p.cb_quoted(quote_text)
                in_quote = False
            else:
                continue
        elif _is_dimmed_token(t):
            piece = p.cb_dimmed(t)
        elif _is_redirect(t):
            piece = p.cb_dimmed(t)
            redirect_target = True
        elif redirect_target:
            piece = p.cb_dimmed(t)
            redirect_target = False
        elif _is_quote_char(_first_char(t)):
            var q = _first_char(t)
            if t.byte_length() > 1 and _last_char(t) == q:
                piece = p.cb_quoted(t)
            else:
                in_quote = True
                quote_text = t
                quote_char = q
                continue
        elif t.startswith("-"):
            if "=" in t:
                var kv = t.split("=", maxsplit=1)
                piece = p.cb_flag(String(kv[0]) + "=") + p.cb_argument(String(kv[1]))
            else:
                piece = p.cb_flag(t)
        elif not program_seen and "=" in t:
            var kv = t.split("=", maxsplit=1)
            var v = String(kv[1])
            var vs = p.cb_argument(v)
            if _is_quote_char(_first_char(v)):
                vs = p.cb_quoted(v)
            piece = p.cb_flag(String(kv[0]) + "=") + vs
        elif not program_seen:
            var is_root = False
            for r in root_names:
                if r == t:
                    is_root = True
            if is_root:
                program_seen = True
                piece = p.cb_name(t)
            else:
                piece = p.cb_argument(t)
        else:
            clean.append(t)
            var cand = String(" ").join(clean)
            var is_cmd = False
            for c in command_paths:
                if c == cand:
                    is_cmd = True
            if is_cmd:
                piece = p.cb_command(t)
            else:
                _ = clean.pop()
                piece = p.cb_argument(t)
        if not first_tok:
            out += p.cb(" ")
        first_tok = False
        out += piece
    if in_quote:
        if not first_tok:
            out += p.cb(" ")
        out += p.cb_quoted(quote_text)
    return out^


def style_command_key(key: String, p: Painter) -> String:
    """COMMANDS row key, as upstream `styleUsage(sc, styles.Program, false)`:
    the path words (before the first bracketed token) are one Command run
    without a leading space; each later token carries its leading space
    inside its span, bracketed ones DimmedArgument and others Command. The
    Program styles have no codeblock background."""
    if not p.on():
        return key
    var toks = _fields(key)
    var out = String()
    var i = 0
    var path = String()
    while i < len(toks) and not toks[i].startswith("["):
        if path != "":
            path += " "
        path += toks[i]
        i += 1
    out += p.program_command(path)
    while i < len(toks):
        if toks[i].startswith("["):
            out += p.program_dimmed(" " + toks[i])
        else:
            out += p.program_command(" " + toks[i])
        i += 1
    return out^
