"""tui.huh.markup: Note description markup (FORM-160/161).

`_italic_`, `*bold*`, `` `code` `` and backslash escapes. FORM-161 (decision D6): a
closing backtick ends the code span (upstream never closes it). Output always
ends with SGR 0.
"""


def render_markup(input: String) -> String:
    var out = String()
    var italic = False
    var bold = False
    var code = False
    var escape = False
    for cp in input.codepoint_slices():
        if escape:
            out += cp
            escape = False
            continue
        if code and not (cp == "`"):
            out += cp
            continue
        if cp == "\\":
            escape = True
        elif cp == "_":
            if not italic:
                out += "\033[3m"
                italic = True
            else:
                out += "\033[23m"
                italic = False
        elif cp == "*":
            if not bold:
                out += "\033[1m"
                bold = True
            else:
                out += "\033[22m"
                bold = False
        elif cp == "`":
            if not code:
                out += "\033[0;37;40m "
                code = True
            else:
                out += " \033[0m"
                code = False
                if bold:
                    out += "\033[1m"
                if italic:
                    out += "\033[3m"
        else:
            out += cp
    out += "\033[0m"
    return out
