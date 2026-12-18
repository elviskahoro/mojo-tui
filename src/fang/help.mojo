"""tui.fang.help: the plain-profile help page (CLI-140..170 subset).

Data-driven: the caller (the cobra adapter, later) fills a `HelpModel`.
Implemented: description, USAGE codeblock, COMMANDS (default group and
user groups), FLAGS with shared column width, default suffix rules.
Not yet: EXAMPLES, custom sections, multi-line descriptions, colour.
"""

from tui.fang.paint import (
    Painter,
    style_command_key,
    style_usage_line,
    style_example_line,
)
from tui.fang.errors import _wrap_line, title_first_word
from tui.term.cellwidth import cell_width


def _cp_int(cp: StringSlice[...]) -> Int:
    """First codepoint of `cp` as an Int (non-raising `ord`)."""
    for c in String(cp).codepoints():
        return Int(c)
    return 0


struct CmdRow(Copyable, Movable):
    var group_id: String
    var key: String
    var short: String

    def __init__(out self, group_id: String, key: String, short: String):
        self.group_id = group_id
        self.key = key
        self.short = short


struct FlagRow(Copyable, Movable):
    var name: String
    var shorthand: String
    var usage: String
    var def_value: String

    def __init__(
        out self,
        name: String,
        shorthand: String,
        usage: String,
        def_value: String = "",
    ):
        self.name = name
        self.shorthand = shorthand
        self.usage = usage
        self.def_value = def_value


struct HelpSection(Copyable, Movable):
    """CLI-168: a custom section: title, name/description items, text."""

    var title: String
    var item_names: List[String]
    var item_descs: List[String]
    var text: String

    def __init__(out self, title: String, text: String = ""):
        self.title = title
        self.item_names = List[String]()
        self.item_descs = List[String]()
        self.text = text


struct HelpModel(Copyable, Movable):
    var description: String
    var use: String  # full path + use args, e.g. "simple [args]"
    var has_available_subs: Bool
    var has_flags: Bool
    var commands: List[CmdRow]
    var group_ids: List[String]
    var group_titles: List[String]
    var flags: List[FlagRow]
    var examples: String
    var sections: List[HelpSection]
    # CLI-154: the root name and aliases, and every command path under the
    # root ("sub1", "sub1 sub2", with alias variants), for example
    # highlighting.
    var root_names: List[String]
    var command_paths: List[String]

    def __init__(out self, use: String):
        self.description = String()
        self.use = use
        self.has_available_subs = False
        self.has_flags = False
        self.commands = List[CmdRow]()
        self.group_ids = List[String]()
        self.group_titles = List[String]()
        self.flags = List[FlagRow]()
        self.examples = String()
        self.sections = List[HelpSection]()
        self.root_names = List[String]()
        self.command_paths = List[String]()


def usage_line(use: String, has_subs: Bool, has_flags: Bool) -> String:
    """CLI-144/145: normalise the use string into the usage line."""
    var had_command = False
    var had_args = False
    var had_flags = False
    var words = List[String]()
    var others = List[String]()
    var bracket = String()
    for w in use.split(" "):
        var word = String(w)
        if word == "":
            continue
        if word == "[command]":
            had_command = True
        elif word == "[args]":
            had_args = True
        elif word == "[flags]" or word == "[--flags]":
            had_flags = True
        elif word.startswith("["):
            others.append(word)
        elif len(others) > 0:
            others.append(word)
        else:
            words.append(word)
    var out = String(" ").join(words)
    if had_command or has_subs:
        out += " [command]"
    if had_args:
        out += " [args]"
    if len(others) > 0:
        out += " " + String(" ").join(others)
    if had_flags or has_flags:
        out += " [--flags]"
    return out


def _spaces(n: Int) -> String:
    return String(" ") * (n if n > 0 else 0)


def _title(name: String, p: Painter) -> String:
    var t = name.upper()
    var n = cell_width(t) + 4
    return _spaces(n) + "\n  " + p.title(t) + "  \n" + _spaces(n) + "\n"


def _flag_desc(f: FlagRow) -> String:
    var desc = title_first_word(f.usage)  # only the first word of line 0
    return desc + _flag_suffix(f)


def _flag_suffix(f: FlagRow) -> String:
    """CLI-162: ` (<default>)` unless the default is empty/false/0/[]."""
    var d = f.def_value
    if d != "" and d != "false" and d != "0" and d != "[]":
        return " (" + d + ")"
    return String()


def _flag_key(f: FlagRow) -> String:
    if f.shorthand != "":
        return "-" + f.shorthand + " --" + f.name
    return "--" + f.name


def _row(
    key: String,
    desc: String,
    space: Int,
    p: Painter,
    key_kind: Int,
    suffix: String,
) -> String:
    """`key_kind`: 0 plain key, 1 flag style, 2 command style (painted
    only when the painter is on). `desc` is painted as FlagDescription and
    the optional default `suffix` (after the last line) as FlagDefault."""
    var pkey = key
    if key_kind == 1:
        pkey = p.program_flag(key)
    elif key_kind == 2:
        pkey = style_command_key(key, p)
    if not ("\n" in desc):
        return (
            "    "
            + pkey
            + _spaces(space - cell_width(key))
            + p.flag_desc(desc)
            + p.flag_default(suffix)
            + "\n"
        )
    # CLI-166: multi-line blocks are right-padded to the widest line and
    # continuation lines are indented to the description column.
    var lines = desc.split("\n")
    var widest = 0
    for k in range(len(lines)):
        var w = cell_width(String(lines[k]))
        if k == len(lines) - 1:
            w += cell_width(suffix)
        widest = max(widest, w)
    var out = String()
    for i in range(len(lines)):
        var l = String(lines[i])
        var last = i == len(lines) - 1
        var tail = suffix if last else String()
        var body = p.flag_desc(l) + p.flag_default(tail)
        var pad = _spaces(widest - cell_width(l) - cell_width(tail))
        if i == 0:
            out += "    " + pkey + _spaces(space - cell_width(key)) + body + pad + "\n"
        else:
            out += _spaces(4 + space) + body + pad + "\n"
    return out


def _trim(s: String) -> String:
    return String(s.strip())


def _fields_join(line: String) -> String:
    """CLI-155: strings.Fields + single-space join (runs of whitespace
    between tokens collapse; leading/trailing whitespace is dropped)."""
    var out = String()
    var in_word = False
    var pending = False
    for cp in line.codepoint_slices():
        var c = _cp_int(cp)
        if c == 32 or c == 9 or c == 10 or c == 13 or c == 11 or c == 12:
            if in_word:
                pending = True
            continue
        if pending:
            out += " "
            pending = False
        in_word = True
        out += cp
    return out


def example_lines(example: String) -> List[String]:
    """CLI-152/153: trimmed lines, empty first/last dropped, the line after a
    trailing `\\` or `|` indented by two spaces."""
    var raw = List[String]()
    for l in example.split("\n"):
        raw.append(_trim(String(l)))
    if len(raw) > 0 and raw[0] == "":
        var rest = List[String]()
        for i in range(1, len(raw)):
            rest.append(raw[i])
        raw = rest^
    if len(raw) > 0 and raw[len(raw) - 1] == "":
        _ = raw.pop()
    var out = List[String]()
    var prev = String()
    for i in range(len(raw)):
        # CLI-155: comment lines keep their text; others collapse spaces.
        if not raw[i].startswith("# "):
            raw[i] = _fields_join(raw[i])
        var l = raw[i]
        if (
            i > 0
            and prev.byte_length() > 1
            and (prev.endswith("\\") or prev.endswith("|"))
        ):
            l = "  " + l.copy()
        out.append(l)
        prev = raw[i]
    return out^


def _fit_text(s: String, width: Int) -> String:
    """Truncate to `width` cells with `…` as the tail (CLI-151); the result
    is not padded."""
    var w = cell_width(s)
    if w <= width:
        return s
    var out = String()
    var used = 0
    for cp in s.codepoint_slices():
        var cw = cell_width(String(cp))
        if used + cw > width - 1:
            break
        out += cp
        used += cw
    return out + "…"


def _fit(s: String, width: Int) -> String:
    """`_fit_text` padded on the right to `width` cells."""
    var t = _fit_text(s, width)
    return t + _spaces(width - cell_width(t))


def _block_line(content: String, cw: Int) -> String:
    return "    " + _fit(content, cw) + "  \n"


def _block_row(styled: String, plain_width: Int, cw: Int, p: Painter) -> String:
    """A painted codeblock line: margin 2, then the background-covered
    padding 2 + content + right pad + padding 2."""
    return (
        "  " + p.cb("  ") + styled + p.cb(_spaces(cw - plain_width)) + p.cb("  ") + "\n"
    )


def _block_blank(cw: Int, p: Painter) -> String:
    """CLI-148: the vertical padding row of a coloured codeblock."""
    return "  " + p.cb(_spaces(cw + 4)) + "\n"


def render_help(m: HelpModel, width: Int) -> String:
    """The plain page."""
    return render_help_with(m, width, Painter())


def render_help_with(m: HelpModel, width: Int, p: Painter) -> String:
    """The page, painted when `p` is on (CLI-009/CLI-148/CLI-154)."""
    var out = String()
    if m.description != "":
        out += "\n"
        for raw in m.description.replace("\t", "    ").split("\n"):
            # CLI-142: wrapped to the page width minus the 2-cell margin.
            var pieces = List[String]()
            if width > 2:
                pieces = _wrap_line(String(raw), width - 2)
            else:
                pieces.append(String(raw))
            for piece in pieces:
                var ln = "  " + piece
                out += "  " + p.text_(piece) + _spaces(width - cell_width(ln)) + "\n"
    # USAGE (+ EXAMPLES): one shared block width (CLI-147/150)
    var usage = usage_line(m.use, m.has_available_subs, m.has_flags)
    var ex = example_lines(m.examples) if m.examples != "" else List[String]()
    var max_w = cell_width(usage)
    for l in ex:
        max_w = max(max_w, cell_width(l))
    var cw = min(width - 8, max_w)
    out += _title("usage", p)
    # CLI-147: the usage wraps (spaces and after hyphens) to the block width;
    # example lines are truncated instead.
    var pad_rows = p.use_codeblock_padding()
    if pad_rows:
        out += _block_blank(cw, p)
    var first_line = True
    for ul in _wrap_line(usage, cw):
        if p.on():
            out += _block_row(
                style_usage_line(ul, first_line, p), cell_width(ul), cw, p
            )
        else:
            out += _block_line(ul, cw)
        first_line = False
    if pad_rows:
        out += _block_blank(cw, p)
    if len(ex) > 0:
        out += _title("examples", p)
        if pad_rows:
            out += _block_blank(cw, p)
        for l in ex:
            if p.on():
                var t = _fit_text(l, cw)
                out += _block_row(
                    style_example_line(t, m.root_names, m.command_paths, p),
                    cell_width(t),
                    cw,
                    p,
                )
            else:
                out += _block_line(l, cw)
        if pad_rows:
            out += _block_blank(cw, p)
    # shared column width (CLI-165)
    var space = 10
    for c in m.commands:
        space = max(space, cell_width(c.key) + 2)
    for f in m.flags:
        space = max(space, cell_width(_flag_key(f)) + 2)
    for sec in m.sections:
        for nm in sec.item_names:
            space = max(space, cell_width(nm) + 2)
    # COMMANDS: default group then user groups
    var ids = List[String]()
    var titles = List[String]()
    ids.append("")
    titles.append("commands")
    for i in range(len(m.group_ids)):
        ids.append(m.group_ids[i])
        titles.append(m.group_titles[i])
    for g in range(len(ids)):
        var rows = String()
        var any = False
        for c in m.commands:
            if c.group_id == ids[g]:
                any = True
                rows += _row(c.key, title_first_word(c.short), space, p, 2, "")
        if any:
            out += _title(titles[g], p) + rows
    if len(m.flags) > 0:
        out += _title("flags", p)
        for f in m.flags:
            out += _row(
                _flag_key(f),
                title_first_word(f.usage),
                space,
                p,
                1,
                _flag_suffix(f),
            )
    for sec in m.sections:
        if len(sec.item_names) == 0 and sec.text == "":
            continue
        out += _title(sec.title, p)
        for i in range(len(sec.item_names)):
            out += _row(sec.item_names[i], sec.item_descs[i], space, p, 1, "")
        if sec.text != "":
            var ln = "    " + sec.text
            out += "    " + p.text_(sec.text) + _spaces(width - cell_width(ln)) + "\n"
    out += "\n"
    return out
