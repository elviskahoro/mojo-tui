"""tui.huh.theme: the theme styles (huh/theme.go).

`Styles` mirrors huh's: `focused` and `blurred` field styles plus the help
styles. Only the Charm theme (light and dark) is ported so far; styles that
the styled views do not use yet are left out and added with their field.
"""

from tui.bubbles.help import Styles as HelpStyles
from tui.style import Style, color
from tui.style.borders import hidden_border, thick_border


struct TextInputStyles(Copyable, Movable):
    var cursor: Style
    var text: Style
    var placeholder: Style
    var prompt: Style

    @no_inline
    def __init__(out self):
        self.cursor = Style()
        self.text = Style()
        self.placeholder = Style()
        self.prompt = Style()

    @no_inline
    def __deinit__(deinit self):
        pass

    @no_inline
    def __moveinit__(out self, deinit take: Self):
        self.cursor = take.cursor^
        self.text = take.text^
        self.placeholder = take.placeholder^
        self.prompt = take.prompt^

    @no_inline
    def __copyinit__(out self, existing: Self):
        self.cursor = existing.cursor.copy()
        self.text = existing.text.copy()
        self.placeholder = existing.placeholder.copy()
        self.prompt = existing.prompt.copy()


struct FieldStyles(Copyable, Movable):
    var base: Style
    var title: Style
    var description: Style
    var error_indicator: Style
    var error_message: Style
    var select_selector: Style
    var option: Style
    var selected_option: Style
    var unselected_option: Style
    var multi_select_selector: Style
    var selected_prefix: Style
    var unselected_prefix: Style
    var focused_button: Style
    var blurred_button: Style
    var note_title: Style
    var next: Style
    var directory: Style
    var file: Style
    var text_input: TextInputStyles

    @no_inline
    def __init__(out self):
        self.base = Style()
        self.title = Style()
        self.description = Style()
        self.error_indicator = Style()
        self.error_message = Style()
        self.select_selector = Style()
        self.option = Style()
        self.selected_option = Style()
        self.unselected_option = Style()
        self.multi_select_selector = Style()
        self.selected_prefix = Style()
        self.unselected_prefix = Style()
        self.focused_button = Style()
        self.blurred_button = Style()
        self.note_title = Style()
        self.next = Style()
        self.directory = Style()
        self.file = Style()
        self.text_input = TextInputStyles()

    @no_inline
    def __deinit__(deinit self):
        pass

    @no_inline
    def __moveinit__(out self, deinit take: Self):
        self.base = take.base^
        self.title = take.title^
        self.description = take.description^
        self.error_indicator = take.error_indicator^
        self.error_message = take.error_message^
        self.select_selector = take.select_selector^
        self.option = take.option^
        self.selected_option = take.selected_option^
        self.unselected_option = take.unselected_option^
        self.multi_select_selector = take.multi_select_selector^
        self.selected_prefix = take.selected_prefix^
        self.unselected_prefix = take.unselected_prefix^
        self.focused_button = take.focused_button^
        self.blurred_button = take.blurred_button^
        self.note_title = take.note_title^
        self.next = take.next^
        self.directory = take.directory^
        self.file = take.file^
        self.text_input = take.text_input^

    @no_inline
    def __copyinit__(out self, existing: Self):
        self.base = existing.base.copy()
        self.title = existing.title.copy()
        self.description = existing.description.copy()
        self.error_indicator = existing.error_indicator.copy()
        self.error_message = existing.error_message.copy()
        self.select_selector = existing.select_selector.copy()
        self.option = existing.option.copy()
        self.selected_option = existing.selected_option.copy()
        self.unselected_option = existing.unselected_option.copy()
        self.multi_select_selector = existing.multi_select_selector.copy()
        self.selected_prefix = existing.selected_prefix.copy()
        self.unselected_prefix = existing.unselected_prefix.copy()
        self.focused_button = existing.focused_button.copy()
        self.blurred_button = existing.blurred_button.copy()
        self.note_title = existing.note_title.copy()
        self.next = existing.next.copy()
        self.directory = existing.directory.copy()
        self.file = existing.file.copy()
        self.text_input = existing.text_input.copy()


struct Styles(Copyable, Movable):
    var focused: FieldStyles
    var blurred: FieldStyles
    var help: HelpStyles

    @no_inline
    def __init__(out self) raises:
        self.focused = FieldStyles()
        self.blurred = FieldStyles()
        self.help = HelpStyles()

    @no_inline
    def __deinit__(deinit self):
        pass

    @no_inline
    def __moveinit__(out self, deinit take: Self):
        self.focused = take.focused^
        self.blurred = take.blurred^
        self.help = take.help^

    @no_inline
    def __copyinit__(out self, existing: Self):
        self.focused = existing.focused.copy()
        self.blurred = existing.blurred.copy()
        self.help = existing.help.copy()


def _light_dark(is_dark: Bool, light: String, dark: String) raises -> Style:
    """A foreground style from `lipgloss.LightDark`; an empty colour is no
    colour at all."""
    var c = dark if is_dark else light
    if c == "":
        return Style()
    return Style().foreground(color(c))


@no_inline
def theme_base() raises -> Styles:
    """ThemeBase: a left thick border (hidden when blurred) and the markers."""
    var f = FieldStyles()
    var ti = TextInputStyles()
    f.base = Style().padding_left(1).border_style(thick_border()).border_left(True)
    f.error_indicator = Style().set_string(" *")
    f.error_message = Style().set_string(" *")
    f.select_selector = Style().set_string("> ")
    f.multi_select_selector = Style().set_string("> ")
    f.selected_prefix = Style().set_string("[•] ")
    f.unselected_prefix = Style().set_string("[ ] ")
    var button = Style().padding_left(2).padding_right(2).margin_right(1)
    f.focused_button = button.copy().foreground(color("0")).background(color("7"))
    f.blurred_button = button.copy().foreground(color("7")).background(color("0"))
    ti.placeholder = Style().foreground(color("8"))
    f.text_input = ti.copy()
    var b = f.copy()
    b.base = f.base.border_style(hidden_border())
    b.multi_select_selector = Style().set_string("  ")
    var t = Styles()
    t.focused = f^
    t.blurred = b^
    return t^


@no_inline
def theme_charm(is_dark: Bool) raises -> Styles:
    """ThemeCharm (huh/theme.go)."""
    var t = theme_base()
    var f = t.focused.copy()
    var ti = f.text_input.copy()
    var indigo = "#7571F9" if is_dark else "#5A56E0"
    var green = "#02BF87" if is_dark else "#02BA84"
    var red = "#ED567A" if is_dark else "#FF4672"
    var fuchsia = "#F780E2"
    var normal_fg = "235" if is_dark else "252"
    f.base = f.base.border_foreground(color("238"))
    f.title = Style().foreground(color(indigo)).bold(True)
    f.description = _light_dark(is_dark, "", "243")
    f.error_indicator = f.error_indicator.foreground(color(red))
    f.error_message = f.error_message.foreground(color(red))
    f.select_selector = f.select_selector.foreground(color(fuchsia))
    f.option = Style().foreground(color(normal_fg))
    f.selected_option = Style().foreground(color(green))
    f.directory = Style().foreground(color(indigo))
    f.unselected_option = Style().foreground(color(normal_fg))
    f.multi_select_selector = f.multi_select_selector.foreground(color(fuchsia))
    f.selected_prefix = (
        Style().foreground(color("#02A877" if is_dark else "#02CF92")).set_string("✓ ")
    )
    f.unselected_prefix = _light_dark(is_dark, "", "243").set_string("• ")
    f.focused_button = f.focused_button.foreground(color("#FFFDF5")).background(
        color(fuchsia)
    )
    f.blurred_button = f.blurred_button.foreground(color(normal_fg)).background(
        color("237" if not is_dark else "252")
    )
    f.note_title = Style().foreground(color(indigo)).bold(True).margin_bottom(1)
    f.next = f.focused_button.copy()
    ti.cursor = Style().foreground(color(green))
    ti.placeholder = Style().foreground(color("238" if is_dark else "248"))
    ti.prompt = Style().foreground(color(fuchsia))
    f.text_input = ti.copy()
    var b = f.copy()
    b.base = f.base.border_style(hidden_border())
    t.focused = f^
    t.blurred = b^
    return t^


@no_inline
def theme_dracula(is_dark: Bool) raises -> Styles:
    """ThemeDracula (the same palette on light and dark)."""
    var t = theme_base()
    var f = t.focused.copy()
    var ti = f.text_input.copy()
    var selection = color("#44475a")
    var foreground = color("#f8f8f2")
    var comment = color("#6272a4")
    var green = color("#50fa7b")
    var purple = color("#bd93f9")
    var red = color("#ff5555")
    var yellow = color("#f1fa8c")
    f.base = f.base.border_foreground(selection)
    f.title = Style().foreground(purple)
    f.note_title = Style().foreground(purple)
    f.description = Style().foreground(comment)
    f.error_indicator = f.error_indicator.foreground(red)
    f.error_message = f.error_message.foreground(red)
    f.select_selector = f.select_selector.foreground(yellow)
    f.option = Style().foreground(foreground)
    f.multi_select_selector = f.multi_select_selector.foreground(yellow)
    f.directory = Style().foreground(color("#bd93f9"))
    f.file = Style().foreground(foreground)
    f.selected_option = Style().foreground(green)
    f.selected_prefix = f.selected_prefix.foreground(green)
    f.unselected_option = Style().foreground(foreground)
    f.unselected_prefix = f.unselected_prefix.foreground(comment)
    f.focused_button = f.focused_button.foreground(yellow).background(purple).bold(True)
    f.blurred_button = f.blurred_button.foreground(foreground).background(
        color("#282a36")
    )
    f.next = f.focused_button.copy()
    ti.cursor = Style().foreground(yellow)
    ti.placeholder = ti.placeholder.foreground(comment)
    ti.prompt = Style().foreground(yellow)
    f.text_input = ti.copy()
    var b = f.copy()
    b.base = f.base.border_style(hidden_border())
    t.focused = f^
    t.blurred = b^
    return t^


@no_inline
def theme_base16(is_dark: Bool) raises -> Styles:
    """ThemeBase16. Upstream's cursor, placeholder and prompt lines discard
    their result (FORM-192), so those keep the base values."""
    var t = theme_base()
    var f = t.focused.copy()
    var ti = f.text_input.copy()
    f.base = f.base.border_foreground(color("8"))
    f.title = Style().foreground(color("6"))
    f.note_title = Style().foreground(color("6"))
    f.description = Style().foreground(color("8"))
    f.error_indicator = f.error_indicator.foreground(color("9"))
    f.error_message = f.error_message.foreground(color("9"))
    f.select_selector = f.select_selector.foreground(color("3"))
    f.option = Style().foreground(color("7"))
    f.multi_select_selector = f.multi_select_selector.foreground(color("3"))
    f.directory = Style().foreground(color("6"))
    f.selected_option = Style().foreground(color("2"))
    f.selected_prefix = f.selected_prefix.foreground(color("2"))
    f.unselected_option = Style().foreground(color("7"))
    f.focused_button = f.focused_button.foreground(color("7")).background(color("5"))
    f.blurred_button = f.blurred_button.foreground(color("7")).background(color("0"))
    f.next = f.focused_button.copy()
    f.text_input = ti.copy()
    var b = f.copy()
    b.base = f.base.border_style(hidden_border())
    var bti = b.text_input.copy()
    b.note_title = b.note_title.foreground(color("8"))
    b.title = b.note_title.copy().foreground(color("8"))
    bti.prompt = bti.prompt.foreground(color("8"))
    bti.text = bti.text.foreground(color("7"))
    b.text_input = bti^
    t.focused = f^
    t.blurred = b^
    return t^


@no_inline
def theme_catppuccin(is_dark: Bool) raises -> Styles:
    """ThemeCatppuccin (Mocha when dark, Latte when light)."""
    var t = theme_base()
    var f = t.focused.copy()
    var ti = f.text_input.copy()
    var base = color("#1e1e2e" if is_dark else "#eff1f5")
    var text = color("#cdd6f4" if is_dark else "#4c4f69")
    var subtext1 = color("#bac2de" if is_dark else "#5c5f77")
    var subtext0 = color("#a6adc8" if is_dark else "#6c6f85")
    var overlay1 = color("#7f849c" if is_dark else "#8c8fa1")
    var overlay0 = color("#6c7086" if is_dark else "#9ca0b0")
    var green = color("#a6e3a1" if is_dark else "#40a02b")
    var red = color("#f38ba8" if is_dark else "#d20f39")
    var pink = color("#f5c2e7" if is_dark else "#ea76cb")
    var mauve = color("#cba6f7" if is_dark else "#8839ef")
    var cursor = color("#f5e0dc" if is_dark else "#dc8a78")
    f.base = f.base.border_foreground(subtext1)
    f.title = Style().foreground(mauve)
    f.note_title = Style().foreground(mauve)
    f.description = Style().foreground(subtext0)
    f.error_indicator = f.error_indicator.foreground(red)
    f.error_message = f.error_message.foreground(red)
    f.select_selector = f.select_selector.foreground(pink)
    f.option = Style().foreground(text)
    f.multi_select_selector = f.multi_select_selector.foreground(pink)
    f.directory = Style().foreground(mauve)
    f.selected_option = Style().foreground(green)
    f.selected_prefix = f.selected_prefix.foreground(green)
    f.unselected_prefix = f.unselected_prefix.foreground(text)
    f.unselected_option = Style().foreground(text)
    f.focused_button = f.focused_button.foreground(base).background(pink)
    f.blurred_button = f.blurred_button.foreground(text).background(base)
    f.next = f.focused_button.copy()
    ti.cursor = Style().foreground(cursor)
    ti.placeholder = ti.placeholder.foreground(overlay0)
    ti.prompt = Style().foreground(pink)
    f.text_input = ti.copy()
    var b = f.copy()
    b.base = f.base.border_style(hidden_border())
    t.focused = f^
    t.blurred = b^
    # The goldens colour the help with the Latte values on dark too.
    subtext0 = color("#6c6f85")
    overlay1 = color("#8c8fa1")
    t.help.ellipsis = t.help.ellipsis.foreground(subtext0)
    t.help.short_key = t.help.short_key.foreground(subtext0)
    t.help.short_desc = t.help.short_desc.foreground(overlay1)
    t.help.short_separator = t.help.short_separator.foreground(subtext0)
    t.help.full_key = t.help.full_key.foreground(subtext0)
    t.help.full_desc = t.help.full_desc.foreground(overlay1)
    t.help.full_separator = t.help.full_separator.foreground(subtext0)
    return t^


@no_inline
def theme_named(name: String, is_dark: Bool) raises -> Styles:
    if name == "base":
        return theme_base()
    if name == "dracula":
        return theme_dracula(is_dark)
    if name == "base16":
        return theme_base16(is_dark)
    if name == "catppuccin":
        return theme_catppuccin(is_dark)
    return theme_charm(is_dark)
