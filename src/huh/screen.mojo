"""tui.huh.screen: plain (stripped) rendering of a group of fields (FORM-050,
053, 055, 114, 150 subset).

Each field contributes lines; focused fields get the `┃ ` bar, blurred ones
two spaces; lines pad to the form width, fields are separated by a blank
row, and the help footer follows one empty line. Colour is not rendered.
"""

from tui.term.cellwidth import cell_width

comptime ALIGN_LEFT = 0
comptime ALIGN_CENTER = 1
comptime ALIGN_RIGHT = 2


def _spaces(n: Int) -> String:
    return String(" ") * (n if n > 0 else 0)


struct ViewField(Copyable, Movable):
    var lines: List[String]
    var focused: Bool

    def __init__(out self, var lines: List[String], focused: Bool):
        self.lines = lines^
        self.focused = focused


def confirm_lines(
    title: String,
    description: String,
    value: Bool,
    affirmative: String = "Yes",
    negative: String = "No",
    align: Int = ALIGN_CENTER,
) -> List[String]:
    """FORM-150: title, description, blank, then the button row. Buttons are
    `  label  ` plus a one-cell right margin; the row aligns within the widest
    of the header lines and itself (the active choice looks the same when
    stripped)."""
    var out = List[String]()
    var header_w = 0
    if title != "":
        out.append(title)
        header_w = max(header_w, cell_width(title))
    if description != "":
        out.append(description)
        header_w = max(header_w, cell_width(description))
    var row = "  " + affirmative + "   "
    if negative != "":
        row += "  " + negative + "   "
    var bw = cell_width(row)
    var rw = max(header_w, bw)
    var pad = 0
    if align == ALIGN_CENTER:
        pad = (rw - bw) // 2
    elif align == ALIGN_RIGHT:
        pad = rw - bw
    if title != "" or description != "":
        out.append("")
    out.append(_spaces(pad) + row)
    return out^


def input_lines(
    title: String,
    description: String,
    prompt: String,
    text: String,
    inline: Bool = False,
) -> List[String]:
    """Title, description, then the prompt line (inline: one row)."""
    var out = List[String]()
    if inline:
        out.append(title + description + prompt + text)
        return out^
    if title != "":
        out.append(title)
    if description != "":
        out.append(description)
    out.append(prompt + text)
    return out^


def group_rows(fields: List[ViewField], width: Int) -> List[String]:
    """Field rows of one group at `width` (bar prefix, padding, separators)."""
    var rows = List[String]()
    for i in range(len(fields)):
        if i > 0:
            rows.append(_spaces(width))
        var bar = "┃ " if fields[i].focused else "  "
        for ln in fields[i].lines:
            rows.append(bar + ln + _spaces(width - 2 - cell_width(ln)))
    return rows^


def render_screen(
    fields: List[ViewField],
    footer: String,
    width: Int = 80,
    header: String = "",
    height: Int = 0,
    min_rows: Int = 0,
) -> String:
    """Group header (unpadded lines), fields, and the footer after one empty
    line; an empty footer ends the output at the last field row."""
    var rows = List[String]()
    var focus_start = 0
    for i in range(len(fields)):
        if i > 0:
            rows.append(_spaces(width))
        if fields[i].focused:
            focus_start = len(rows)
        var bar = "┃ " if fields[i].focused else "  "
        for ln in fields[i].lines:
            rows.append(bar + ln + _spaces(width - 2 - cell_width(ln)))
    while len(rows) < min_rows:
        rows.append(_spaces(width))
    if height > 0:
        # FORM-054: the viewport scrolls so the focused field starts in view
        # (clamped to the last full window).
        var header_rows = 0
        if header != "":
            header_rows = len(header.split("\n"))
        var vh = height - header_rows - (1 if footer != "" else 0)
        if vh <= 0:
            rows = List[String]()  # no room for the fields (height 1)
        elif len(rows) > vh:
            var off = min(focus_start, len(rows) - vh)
            var win = List[String]()
            for i in range(off, off + vh):
                win.append(rows[i])
            rows = win^
    var out = header
    if header != "":
        out += "\n"
    out += String("\n").join(rows)
    if footer != "":
        out += "\n\n" + footer
    elif out.endswith(" "):
        # FORM-055: the last cell is not written (avoids a terminal scroll).
        var trimmed = String(out[byte = 0 : out.byte_length() - 1])
        out = trimmed^
    return out^


def _option_rows(
    keys: List[String],
    filtered: List[Int],
    cursor: Int,
    offset: Int,
    height: Int,
    selected: List[Bool],
    multi: Bool,
    on_prefix: String = "✓ ",
    off_prefix: String = "• ",
    cursor_text: String = "> ",
    cursor_prefix: String = "",
) -> List[String]:
    """FORM-114/115: cursor `> ` or spaces, then (multi) the `✓ `/`• ` prefix
    and the key; the list pads with blank rows to the total option count.
    FORM-248: a non-empty `cursor_prefix` replaces the on/off prefix on
    the cursor row."""
    # Every option renders one or more lines; continuation lines of a
    # multi-line key are indented under the first (FORM-114/220). The
    # viewport (`offset`, `height`) counts lines.
    var all = List[String]()
    for i in range(len(filtered)):
        var lead = cursor_text if i == cursor else "  "
        var pad = _spaces(cell_width(cursor_text))
        if multi:
            var prefix = on_prefix if selected[filtered[i]] else off_prefix
            if i == cursor and cursor_prefix.byte_length() > 0:
                prefix = cursor_prefix
            lead += prefix
            pad += _spaces(cell_width(prefix))
        var first = True
        for part in keys[filtered[i]].split("\n"):
            all.append((lead if first else pad) + String(part))
            first = False
    var out = List[String]()
    var end = len(all) if height <= 0 else min(len(all), offset + height)
    for i in range(offset, end):
        out.append(all[i])
    var total = len(keys) if height <= 0 else height
    while len(out) < total:
        out.append("")
    return out^


def select_lines(
    title: String,
    description: String,
    keys: List[String],
    filtered: List[Int],
    cursor: Int,
    filtering: Bool,
    filter_text: String,
    offset: Int = 0,
    height: Int = 0,
    inline: Bool = False,
    blurred: Bool = False,
    cursor_text: String = "> ",
) -> List[String]:
    """FORM-246: `cursor_text` replaces the default `> ` cursor prefix."""
    var out = List[String]()
    if filtering:
        out.append("/" + filter_text)
    elif filter_text != "" and not inline:
        out.append("/" + filter_text)  # FORM-113: a set filter shows as text
    elif title != "":
        out.append(title)
    if description != "":
        out.append(description)
    if inline:
        # FORM-119: `← option →` on one row; `No matches` when empty.
        var label = String("No matches")
        if len(filtered) > 0:
            label = keys[filtered[cursor]]
        # FORM-120: a blurred inline Select shows just the chosen label.
        out.append(label if blurred else "← " + label + " →")
        return out^
    var none = List[Bool]()
    # An explicit field height leaves the rows below the title/description
    # to the options, padded with blanks.
    var h = height
    if h > 0:
        h = max(1, height - len(out))
    var rows = _option_rows(
        keys, filtered, cursor, offset, h, none, False, "✓ ", "• ", cursor_text
    )
    if filtering or filter_text != "":
        # FORM-115: the viewport keeps its height while filtering.
        while len(rows) < len(keys):
            rows.append("")
    out.extend(rows^)
    return out^


def multiselect_lines(
    title: String,
    description: String,
    keys: List[String],
    filtered: List[Int],
    cursor: Int,
    selected: List[Bool],
    filtering: Bool,
    filter_text: String,
    offset: Int = 0,
    height: Int = 0,
    on_prefix: String = "✓ ",
    off_prefix: String = "• ",
    cursor_text: String = "> ",
    cursor_prefix: String = "",
) -> List[String]:
    var out = List[String]()
    if filtering and title != "":  # FORM-141: untitled hides the filter row
        out.append("/" + filter_text)
    elif title != "":
        out.append(title)
    if description != "":
        out.append(description)
    # FORM-143: with no explicit height the viewport is the options view
    # height minus the title and description rows (unlike Select).
    var h = height
    if h <= 0:
        h = max(1, len(keys) - len(out))
    out.extend(
        _option_rows(
            keys,
            filtered,
            cursor,
            offset,
            h,
            selected,
            True,
            on_prefix,
            off_prefix,
            cursor_text,
            cursor_prefix,
        )
    )
    return out^


def note_lines(
    title: String,
    description: String,
    next_label: String = "",
    height: Int = 0,
) -> List[String]:
    """Note body: the title carries a one-row bottom margin, the description
    is wrapped in newlines, the Next button is a padded label; `height` pads
    with blank rows."""
    var s = String()
    if title != "":
        s += title + "\n"
    if description != "":
        s += "\n" + description + "\n"
    if next_label != "":
        s += "\n  " + next_label
    var out = List[String]()
    for l in s.split("\n"):
        out.append(String(l))
    if title == "" and description == "" and next_label == "":
        out = List[String]()
    while height > 0 and len(out) < height:
        out.append("")
    return out^


def error_footer(message: String) -> String:
    """FORM-052: errors replace the help line (` * message`)."""
    return " * " + message


def _soft_wrap(line: String, width: Int) -> List[String]:
    """Greedy word wrap; each word keeps its trailing spaces."""
    var rows = List[String]()
    var cur = String()
    var cw = 0
    var tok = String()
    var tw: Int
    var in_space = False
    var toks = List[String]()
    for cp in line.codepoint_slices():
        var sp = cp == " "
        if tok != "" and in_space and not sp:
            toks.append(tok)
            tok = String()
        tok += cp
        in_space = sp
    if tok != "":
        toks.append(tok)
    for t in toks:
        tw = cell_width(t)
        if cw > 0 and cw + tw > width:
            rows.append(cur)
            cur = String()
            cw = 0
        cur += t
        cw += tw
    rows.append(cur)
    return rows^


def text_lines(
    title: String,
    description: String,
    value: String,
    placeholder: String = "",
    rows: Int = 6,
    wrap_width: Int = 0,
    line_numbers: Bool = False,
) -> List[String]:
    """Text field: title, description, then a `rows`-high textarea showing
    the value's lines (or the placeholder when empty), blank-padded.
    FORM-093/099: `line_numbers` prefixes `%3d `; lines soft-wrap at
    `wrap_width` cells (word wrap keeping trailing spaces)."""
    var out = List[String]()
    if title != "":
        out.append(title)
    if description != "":
        out.append(description)
    var shown = value if value != "" else placeholder
    var n = 0
    if shown != "":
        var ln = 0
        var room = wrap_width - (4 if line_numbers else 0)
        for l in shown.split("\n"):
            ln += 1
            var segs = List[String]()
            if room > 0:
                segs = _soft_wrap(String(l), room)
            else:
                segs.append(String(l))
            for k in range(len(segs)):
                if n < rows:
                    var pre = String()
                    if line_numbers:
                        pre = "    "
                        if k == 0:
                            var num = String(ln)
                            pre = _spaces(3 - num.byte_length()) + num + " "
                    out.append(pre + segs[k])
                    n += 1
    while n < rows:
        out.append("")
        n += 1
    return out^


def filepicker_lines(title: String, description: String, value: String) -> List[String]:
    """Not picking: title, description, then the chosen path or the
    `No file selected.` placeholder."""
    var out = List[String]()
    if title != "":
        out.append(title)
    if description != "":
        out.append(description)
    out.append(value if value != "" else "No file selected.")
    return out^


def _is_break(cp: String) -> Bool:
    return cp == "," or cp == "." or cp == "-" or cp == ";" or cp == " "


def wrap_bp(text: String, width: Int) -> String:
    """FORM-058: greedy word wrap at the breakpoints `,.-; ` (the break stays
    with the preceding chunk; a space at a line end is dropped). Returns the
    lines joined with newlines."""
    if width <= 0:
        return text
    var out = List[String]()
    for raw in text.split("\n"):
        var chunks = List[String]()
        var cur = String()
        for cp in String(raw).codepoint_slices():
            cur += cp
            if _is_break(String(cp)):
                chunks.append(cur)
                cur = String()
        if cur != "":
            chunks.append(cur)
        var line = String()
        for c in chunks:
            var candidate = line + c
            var cw = cell_width(String(candidate.rstrip(" ")))
            if cw <= width:
                line = candidate
                continue
            if line != "":
                out.append(String(line.rstrip(" ")))
            var rest = String(c)
            while cell_width(String(rest.rstrip(" "))) > width:
                var head = String()
                var hw = 0
                var tail = String()
                var done = False
                for cp in rest.codepoint_slices():
                    var w1 = cell_width(String(cp))
                    if not done and hw + w1 <= width:
                        head += cp
                        hw += w1
                    else:
                        done = True
                        tail += cp
                if head == "":
                    break
                out.append(head)
                rest = tail
            line = rest
        out.append(String(line.rstrip(" ")))
    return String("\n").join(out)


def wrap_spaces(text: String, width: Int) -> List[String]:
    """Word wrap at space runs (leading spaces kept on the first line, a
    run that ends a line dropped); overlong words are split by cells."""
    var out = List[String]()
    if width <= 0:
        out.append(text)
        return out^
    # tokens: alternating space runs and words
    var toks = List[String]()
    var cur = String()
    var in_space = False
    var started = False
    for cp in text.codepoint_slices():
        var sp = cp == " "
        if started and sp != in_space:
            toks.append(cur)
            cur = String()
        cur += cp
        in_space = sp
        started = True
    if cur != "":
        toks.append(cur)
    var line = String()
    var lw = 0
    for t in toks:
        var tw = cell_width(String(t))
        var is_space = t.startswith(" ")
        if lw + tw <= width:
            line += t
            lw += tw
            continue
        if is_space:
            # the run does not fit: end the line here, drop the run
            out.append(String(line.rstrip(" ")))
            line = String()
            lw = 0
            continue
        if line != "":
            out.append(String(line.rstrip(" ")))
        var rest = String(t)
        while cell_width(rest) > width:
            var head = String()
            var hw = 0
            var tail = String()
            var done = False
            for cp in rest.codepoint_slices():
                var w1 = cell_width(String(cp))
                if not done and hw + w1 <= width:
                    head += cp
                    hw += w1
                else:
                    done = True
                    tail += cp
            if head == "":
                break
            out.append(head)
            rest = tail
        line = rest
        lw = cell_width(rest)
    if line != "" or len(out) == 0:
        out.append(String(line.rstrip(" ")))
    return out^
