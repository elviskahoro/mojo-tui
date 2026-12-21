"""tui.huh.styled: field views drawn with theme styles (huh field_*.go View).

The plain renderer in `screen.mojo` is what the form uses today; these views
build the same text from `tui.style` styles so the colours of the theme goldens
can be reproduced. Stripping the colours gives the plain output.
"""

from tui.bubbles.textarea import TextArea
from tui.bubbles.textinput import TextInput
from tui.huh.filepicker import FilePickerState
from tui.huh.theme import FieldStyles
from tui.style import Style
from tui.style.layout import join_horizontal
from tui.style.style import CENTER, LEFT
from tui.term.cellwidth import cell_width


def input_view(
    styles: FieldStyles,
    title: String,
    description: String,
    mut ti: TextInput,
    width: Int,
) raises -> String:
    """Input.View: title, description, then the text input, wrapped in the
    field's base style at the given width."""
    ti.focused_style.prompt = styles.text_input.prompt.copy()
    ti.focused_style.text = styles.text_input.text.copy()
    ti.focused_style.placeholder = styles.text_input.placeholder.copy()
    ti.set_cursor_style(styles.text_input.cursor.copy())
    if width > 0:
        # FORM-088: the field width less the frame, the prompt and one cell.
        var inner = (
            width - styles.base.get_horizontal_frame_size() - cell_width(ti.prompt) - 1
        )
        ti.set_width(inner if inner > 0 else 0)
    var sb = String()
    if title != "":
        sb += styles.title.render(title) + "\n"
    if description != "":
        sb += styles.description.render(description) + "\n"
    sb += ti.view()
    return styles.base.copy().width(width).render(sb)


def filter_row(
    styles: FieldStyles, text: String, focused: Bool, width: Int
) raises -> String:
    """FORM-126: the Select/MultiSelect filter drawn by a bubbles TextInput
    with the `/` prompt and the theme's TextInput styles (prompt, text,
    placeholder, cursor colour)."""
    var ti = TextInput()
    ti.prompt = "/"
    ti.set_value(text)
    ti.focused_style.prompt = styles.text_input.prompt.copy()
    ti.focused_style.text = styles.text_input.text.copy()
    ti.focused_style.placeholder = styles.text_input.placeholder.copy()
    ti.set_cursor_style(styles.text_input.cursor.copy())
    if focused:
        _ = ti.focus()
    if width > 0:
        var inner = (
            width - styles.base.get_horizontal_frame_size() - cell_width(ti.prompt) - 1
        )
        ti.set_width(inner if inner > 0 else 0)
    return ti.view()


def select_view(
    styles: FieldStyles,
    title: String,
    description: String,
    keys: List[String],
    selected: Int,
    width: Int,
    filtering: Bool = False,
    filter_text: String = "",
) raises -> String:
    """Select.View (single-line options): title, description, then one row
    per option with the selector on the selected one. FORM-126: while
    filtering (or with a filter set) the filter input replaces the title."""
    var parts = List[String]()
    if filtering or filter_text != "":
        parts.append(filter_row(styles, filter_text, filtering, width))
    elif title != "":
        parts.append(styles.title.render(title))
    if description != "":
        parts.append(styles.description.render(description))
    var cursor = styles.select_selector.render()
    var rows = String()
    for i in range(len(keys)):
        if i > 0:
            rows += "\n"
        if i == selected:
            rows += cursor + styles.selected_option.render(keys[i])
        else:
            rows += "  " + styles.unselected_option.render(keys[i])
    parts.append(rows)
    var body = String()
    for i in range(len(parts)):
        if i > 0:
            body += "\n"
        body += parts[i]
    return styles.base.copy().width(width).render(body)


def multiselect_view(
    styles: FieldStyles,
    title: String,
    description: String,
    keys: List[String],
    cursor: Int,
    on: List[Bool],
    width: Int,
    filtering: Bool = False,
    filter_text: String = "",
) raises -> String:
    """MultiSelect.View (single-line options): the selector on the cursor
    row, the checked or unchecked prefix, then the option. FORM-126: the
    filter input replaces the title while filtering (a titled field only)."""
    var body = String()
    if filtering and title != "":
        body += filter_row(styles, filter_text, True, width) + "\n"
    elif title != "":
        body += styles.title.render(title) + "\n"
    if description != "":
        body += styles.description.render(description) + "\n"
    var selector = styles.multi_select_selector.render()
    for i in range(len(keys)):
        if i > 0:
            body += "\n"
        body += selector if i == cursor else "  "
        if on[i]:
            body += styles.selected_prefix.render()
            body += styles.selected_option.render(keys[i])
        else:
            body += styles.unselected_prefix.render()
            body += styles.unselected_option.render(keys[i])
    return styles.base.copy().width(width).render(body)


def confirm_view(
    styles: FieldStyles,
    title: String,
    description: String,
    affirmative: String,
    negative: String,
    value: Bool,
    width: Int,
) raises -> String:
    """Confirm.View: title, a blank row, then the two buttons side by side
    (the focused one carries the accent background)."""
    var sb = String()
    var wrote_header = False
    if title != "":
        sb += styles.title.render(title)
        wrote_header = True
    if description != "":
        sb += "\n" + styles.description.render(description)
        wrote_header = True
    if wrote_header:
        sb += "\n\n"
    var yes: String
    var no = String()
    if negative != "":
        if value:
            yes = styles.focused_button.render(affirmative)
            no = styles.blurred_button.render(negative)
        else:
            yes = styles.blurred_button.render(affirmative)
            no = styles.focused_button.render(negative)
    else:
        yes = styles.focused_button.render(affirmative)
    var row = join_horizontal(LEFT, yes, no)
    var prompt_w = _widest_line(sb)
    var row_w = _widest_line(row)
    var render_w = row_w if row_w > prompt_w else prompt_w
    sb += Style().width(render_w).align(CENTER).render(row)
    return styles.base.copy().width(width).render(sb)


def _widest_line(text: String) -> Int:
    from tui.style import width as text_width

    return text_width(text)


def markup_render(input: String) -> String:
    """Note.render (FORM-160/161): `*bold*`, `_italic_` and a backtick code
    span become SGR sequences, a backslash escapes the next character, and
    the text ends with a reset. The closing backtick closes the span (D6:
    upstream copies it literally and never ends the span)."""
    var out = String()
    var italic = False
    var bold = False
    var code = False
    var escape = False
    for cp in input.codepoint_slices():
        var ch = String(cp)
        if escape:
            out += ch
            escape = False
            continue
        if code and ch != "`":
            out += ch
            continue
        if ch == "\\":
            escape = True
        elif ch == "_":
            out += "\x1b[23m" if italic else "\x1b[3m"
            italic = not italic
        elif ch == "*":
            out += "\x1b[22m" if bold else "\x1b[1m"
            bold = not bold
        elif ch == "`":
            if not code:
                out += "\x1b[0;37;40m "
                code = True
            else:
                out += " \x1b[0m"
                code = False
                if bold:
                    out += "\x1b[1m"
                if italic:
                    out += "\x1b[3m"
        else:
            out += ch
    out += "\x1b[0m"
    return out^


def note_view(
    styles: FieldStyles,
    title: String,
    description: String,
    next_label: String,
    show_next: Bool,
    width: Int,
) raises -> String:
    """Note.View: the title (with its bottom margin), the description
    (rendered text ends with a reset, like the upstream markup renderer),
    and the optional Next button."""
    var sb = String()
    if title != "":
        sb += styles.note_title.render(title)
    if description != "":
        sb += "\n" + markup_render(description) + "\n"
    if show_next:
        sb += "\n" + styles.next.render(next_label)
    return styles.base.copy().width(width).render(sb)


def text_view(
    styles: FieldStyles,
    title: String,
    description: String,
    mut ta: TextArea,
) raises -> String:
    """Text.View: title, description and the textarea drawn with the
    theme's text input styles. The cursor colour comes from the *background*
    of the cursor style (Input uses the foreground; upstream inconsistency,
    FORM-101)."""
    ta.styles.placeholder = styles.text_input.placeholder.copy()
    ta.styles.text = styles.text_input.text.copy()
    ta.styles.prompt = styles.text_input.prompt.copy()
    ta.styles.cursor_line = styles.text_input.text.copy()
    var cursor_bg = styles.text_input.cursor.get_background()
    ta.set_cursor_style(Style().foreground(cursor_bg))
    ta.blurred_styles.placeholder = ta.styles.placeholder.copy()
    ta.blurred_styles.text = ta.styles.text.copy()
    ta.blurred_styles.prompt = ta.styles.prompt.copy()
    ta.blurred_styles.cursor_line = ta.styles.cursor_line.copy()
    var parts = String()
    if title != "":
        parts += styles.title.render(title)
    if description != "":
        if parts != "":
            parts += "\n"
        parts += styles.description.render(description)
    if parts != "":
        parts += "\n"
    parts += ta.view_styled()
    return styles.base.copy().render(parts)


def compose_group(
    header: String,
    fields: List[String],
    focus: Int,
    footer: String,
    width: Int,
    height: Int,
    min_rows: Int = 0,
) -> String:
    """Group.View: the header, the field blocks separated by one blank row
    (the viewport follows the focused field when the content is taller than
    the window), then a blank row and the footer."""
    var rows = List[String]()
    var focus_start = 0
    var blank = String()
    for _ in range(width):
        blank += " "
    for i in range(len(fields)):
        if i > 0:
            rows.append(blank)
        if i == focus:
            focus_start = len(rows)
        for ln in fields[i].split("\n"):
            rows.append(String(ln))
    while len(rows) < min_rows:
        rows.append(blank)
    if height > 0:
        var header_rows = 0
        if header != "":
            header_rows = len(header.split("\n"))
        var vh = height - header_rows - (1 if footer != "" else 0)
        if vh > 0 and len(rows) > vh:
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
    return out^


def file_view(
    styles: FieldStyles,
    title: String,
    description: String,
    fp: FilePickerState,
    selected: String,
    min_rows: Int,
    width: Int,
) raises -> String:
    """FilePicker.View: title, description (until the picker was used), then
    the open list or the chosen file / `No file selected.`."""
    var lines = List[String]()
    if title != "":
        lines.append(styles.title.render(title))
    if description != "" and not fp.touched:
        lines.append(styles.description.render(description))
    if fp.picking:
        lines.extend(fp.rows_styled())
        while len(lines) < min_rows:
            lines.append("")
    elif selected != "":
        lines.append(styles.selected_option.render(selected))
    else:
        lines.append(styles.text_input.placeholder.render("No file selected."))
    return styles.base.copy().width(width).render(String("\n").join(lines))
