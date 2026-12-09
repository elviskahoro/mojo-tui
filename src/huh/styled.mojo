"""tui.huh.styled: field views drawn with theme styles (huh field_*.go View).

The plain renderer in `screen.mojo` is what the form uses today; these views
build the same text from `tui.style` styles so the colours of the theme goldens
can be reproduced. Stripping the colours gives the plain output.
"""

from tui.bubbles.textinput import TextInput
from tui.huh.theme import FieldStyles
from tui.style import Style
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


def select_view(
    styles: FieldStyles,
    title: String,
    description: String,
    keys: List[String],
    selected: Int,
    width: Int,
) raises -> String:
    """Select.View (single-line options): title, description, then one row
    per option with the selector on the selected one."""
    var parts = List[String]()
    if title != "":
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
