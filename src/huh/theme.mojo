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

    def __init__(out self):
        self.cursor = Style()
        self.text = Style()
        self.placeholder = Style()
        self.prompt = Style()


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
    var text_input: TextInputStyles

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
        self.text_input = TextInputStyles()


struct Styles(Copyable, Movable):
    var focused: FieldStyles
    var blurred: FieldStyles
    var help: HelpStyles

    def __init__(out self) raises:
        self.focused = FieldStyles()
        self.blurred = FieldStyles()
        self.help = HelpStyles()


def _light_dark(is_dark: Bool, light: String, dark: String) raises -> Style:
    """A foreground style from `lipgloss.LightDark`; an empty colour is no
    colour at all."""
    var c = dark if is_dark else light
    if c == "":
        return Style()
    return Style().foreground(color(c))


def theme_base() raises -> Styles:
    """ThemeBase: a left thick border (hidden when blurred) and the markers."""
    var t = Styles()
    t.focused.base = (
        Style().padding_left(1).border_style(thick_border()).border_left(True)
    )
    t.focused.error_indicator = Style().set_string(" *")
    t.focused.error_message = Style().set_string(" *")
    t.focused.select_selector = Style().set_string("> ")
    t.focused.multi_select_selector = Style().set_string("> ")
    t.focused.selected_prefix = Style().set_string("[•] ")
    t.focused.unselected_prefix = Style().set_string("[ ] ")
    var button = Style().padding_left(2).padding_right(2).margin_right(1)
    t.focused.focused_button = (
        button.copy().foreground(color("0")).background(color("7"))
    )
    t.focused.blurred_button = (
        button.copy().foreground(color("7")).background(color("0"))
    )
    t.focused.text_input.placeholder = Style().foreground(color("8"))
    t.blurred = t.focused.copy()
    t.blurred.base = t.blurred.base.border_style(hidden_border())
    t.blurred.multi_select_selector = Style().set_string("  ")
    return t^


def theme_charm(is_dark: Bool) raises -> Styles:
    """ThemeCharm (huh/theme.go)."""
    var t = theme_base()
    var indigo = "#7571F9" if is_dark else "#5A56E0"
    var green = "#02BF87" if is_dark else "#02BA84"
    var red = "#ED567A" if is_dark else "#FF4672"
    var fuchsia = "#F780E2"
    var normal_fg = "235" if is_dark else "252"
    t.focused.base = t.focused.base.border_foreground(color("238"))
    t.focused.title = Style().foreground(color(indigo)).bold(True)
    t.focused.description = _light_dark(is_dark, "", "243")
    t.focused.error_indicator = t.focused.error_indicator.foreground(color(red))
    t.focused.error_message = t.focused.error_message.foreground(color(red))
    t.focused.select_selector = t.focused.select_selector.foreground(color(fuchsia))
    t.focused.option = Style().foreground(color(normal_fg))
    t.focused.selected_option = Style().foreground(color(green))
    t.focused.unselected_option = Style().foreground(color(normal_fg))
    t.focused.multi_select_selector = t.focused.multi_select_selector.foreground(
        color(fuchsia)
    )
    t.focused.selected_prefix = (
        Style().foreground(color("#02A877" if is_dark else "#02CF92")).set_string("✓ ")
    )
    t.focused.unselected_prefix = _light_dark(is_dark, "", "243").set_string("• ")
    t.focused.focused_button = t.focused.focused_button.foreground(
        color("#FFFDF5")
    ).background(color(fuchsia))
    t.focused.blurred_button = t.focused.blurred_button.foreground(
        color(normal_fg)
    ).background(color("237" if not is_dark else "252"))
    t.focused.note_title = Style().foreground(color(indigo)).bold(True).margin_bottom(1)
    t.focused.next = t.focused.focused_button.copy()
    t.focused.text_input.cursor = Style().foreground(color(green))
    t.focused.text_input.placeholder = Style().foreground(
        color("238" if is_dark else "248")
    )
    t.focused.text_input.prompt = Style().foreground(color(fuchsia))
    t.blurred = t.focused.copy()
    t.blurred.base = t.focused.base.border_style(hidden_border())
    return t^


def _finish_blurred(mut t: Styles) raises:
    """`t.Blurred = t.Focused` with a hidden border."""
    t.blurred = t.focused.copy()
    t.blurred.base = t.focused.base.border_style(hidden_border())


def theme_dracula(is_dark: Bool) raises -> Styles:
    """ThemeDracula (the same palette on light and dark)."""
    var t = theme_base()
    var selection = color("#44475a")
    var foreground = color("#f8f8f2")
    var comment = color("#6272a4")
    var green = color("#50fa7b")
    var purple = color("#bd93f9")
    var red = color("#ff5555")
    var yellow = color("#f1fa8c")
    t.focused.base = t.focused.base.border_foreground(selection)
    t.focused.title = Style().foreground(purple)
    t.focused.note_title = Style().foreground(purple)
    t.focused.description = Style().foreground(comment)
    t.focused.error_indicator = t.focused.error_indicator.foreground(red)
    t.focused.error_message = t.focused.error_message.foreground(red)
    t.focused.select_selector = t.focused.select_selector.foreground(yellow)
    t.focused.option = Style().foreground(foreground)
    t.focused.multi_select_selector = t.focused.multi_select_selector.foreground(yellow)
    t.focused.selected_option = Style().foreground(green)
    t.focused.selected_prefix = t.focused.selected_prefix.foreground(green)
    t.focused.unselected_option = Style().foreground(foreground)
    t.focused.unselected_prefix = t.focused.unselected_prefix.foreground(comment)
    t.focused.focused_button = (
        t.focused.focused_button.foreground(yellow).background(purple).bold(True)
    )
    t.focused.blurred_button = t.focused.blurred_button.foreground(
        foreground
    ).background(color("#282a36"))
    t.focused.next = t.focused.focused_button.copy()
    t.focused.text_input.cursor = Style().foreground(yellow)
    t.focused.text_input.placeholder = t.focused.text_input.placeholder.foreground(
        comment
    )
    t.focused.text_input.prompt = Style().foreground(yellow)
    _finish_blurred(t)
    return t^


def theme_base16(is_dark: Bool) raises -> Styles:
    """ThemeBase16. Upstream's cursor, placeholder and prompt lines discard
    their result (FORM-192), so those keep the base values."""
    var t = theme_base()
    t.focused.base = t.focused.base.border_foreground(color("8"))
    t.focused.title = Style().foreground(color("6"))
    t.focused.note_title = Style().foreground(color("6"))
    t.focused.description = Style().foreground(color("8"))
    t.focused.error_indicator = t.focused.error_indicator.foreground(color("9"))
    t.focused.error_message = t.focused.error_message.foreground(color("9"))
    t.focused.select_selector = t.focused.select_selector.foreground(color("3"))
    t.focused.option = Style().foreground(color("7"))
    t.focused.multi_select_selector = t.focused.multi_select_selector.foreground(
        color("3")
    )
    t.focused.selected_option = Style().foreground(color("2"))
    t.focused.selected_prefix = t.focused.selected_prefix.foreground(color("2"))
    t.focused.unselected_option = Style().foreground(color("7"))
    t.focused.focused_button = t.focused.focused_button.foreground(
        color("7")
    ).background(color("5"))
    t.focused.blurred_button = t.focused.blurred_button.foreground(
        color("7")
    ).background(color("0"))
    t.focused.next = t.focused.focused_button.copy()
    _finish_blurred(t)
    t.blurred.note_title = t.blurred.note_title.foreground(color("8"))
    t.blurred.title = t.blurred.note_title.copy().foreground(color("8"))
    t.blurred.text_input.prompt = t.blurred.text_input.prompt.foreground(color("8"))
    t.blurred.text_input.text = t.blurred.text_input.text.foreground(color("7"))
    return t^


def theme_catppuccin(is_dark: Bool) raises -> Styles:
    """ThemeCatppuccin (Mocha when dark, Latte when light)."""
    var t = theme_base()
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
    t.focused.base = t.focused.base.border_foreground(subtext1)
    t.focused.title = Style().foreground(mauve)
    t.focused.note_title = Style().foreground(mauve)
    t.focused.description = Style().foreground(subtext0)
    t.focused.error_indicator = t.focused.error_indicator.foreground(red)
    t.focused.error_message = t.focused.error_message.foreground(red)
    t.focused.select_selector = t.focused.select_selector.foreground(pink)
    t.focused.option = Style().foreground(text)
    t.focused.multi_select_selector = t.focused.multi_select_selector.foreground(pink)
    t.focused.selected_option = Style().foreground(green)
    t.focused.selected_prefix = t.focused.selected_prefix.foreground(green)
    t.focused.unselected_prefix = t.focused.unselected_prefix.foreground(text)
    t.focused.unselected_option = Style().foreground(text)
    t.focused.focused_button = t.focused.focused_button.foreground(base).background(
        pink
    )
    t.focused.blurred_button = t.focused.blurred_button.foreground(text).background(
        base
    )
    t.focused.next = t.focused.focused_button.copy()
    t.focused.text_input.cursor = Style().foreground(cursor)
    t.focused.text_input.placeholder = t.focused.text_input.placeholder.foreground(
        overlay0
    )
    t.focused.text_input.prompt = Style().foreground(pink)
    _finish_blurred(t)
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
