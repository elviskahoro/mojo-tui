"""tui.fang.theme: colour-scheme resolution and the style set (CLI-101, 104,
105, 107). `Styles` is built from a `ColorScheme` on demand (`make_styles`).
"""

from tui.fang.core import ColorScheme, ansi_color_scheme, default_color_scheme
from tui.style import (
    Style,
    Transform,
    TRANSFORM_TITLE_FIRST_WORD,
    TRANSFORM_UPPER,
)
from tui.style.color import Color, color

comptime SCHEME_DEFAULT = 0
comptime SCHEME_ANSI = 1
comptime SCHEME_FIXED = 2


def resolve_is_dark(stdout_is_tty: Bool, detected_dark: Bool) -> Bool:
    """CLI-101: `is_dark` is false unless stdout is a TTY, in which case the
    background detection result decides."""
    if not stdout_is_tty:
        return False
    return detected_dark


def default_theme(is_dark: Bool) -> ColorScheme:
    """CLI-107: `default_theme(is_dark)` equals `default_color_scheme`."""
    return default_color_scheme(is_dark)


struct Theme(Copyable, Movable):
    """The colour-scheme function fang resolves at help/error time.

    Function values cannot be stored, so it is data: Charm's default scheme,
    the ANSI scheme, or a fixed scheme. A fixed scheme ignores `is_dark`
    (CLI-107: deprecated `with_theme(ColorScheme)`)."""

    var kind: Int
    var fixed: ColorScheme

    def __init__(out self):
        self.kind = SCHEME_DEFAULT
        self.fixed = ColorScheme()

    @staticmethod
    def ansi() -> Theme:
        var t = Theme()
        t.kind = SCHEME_ANSI
        return t^

    @staticmethod
    def with_theme(scheme: ColorScheme) -> Theme:
        var t = Theme()
        t.kind = SCHEME_FIXED
        t.fixed = scheme.copy()
        return t^

    def resolve(self, is_dark: Bool) -> ColorScheme:
        if self.kind == SCHEME_ANSI:
            return ansi_color_scheme(is_dark)
        if self.kind == SCHEME_FIXED:
            return self.fixed.copy()
        return default_color_scheme(is_dark)


def scheme_color(value: String) raises -> Optional[Color]:
    """`#rrggbb` / `ansi16:N`; "" (unset) is no colour at all (CLI-104)."""
    if value == "":
        return Optional[Color]()
    if value.startswith("ansi16:"):
        var n = Int(String(value[byte = 7 : value.byte_length()]))
        return Optional[Color](Color.basic(UInt8(n)))
    return Optional[Color](color(value))


def _fg(value: String) raises -> Style:
    var s = Style()
    var c = scheme_color(value)
    if c:
        s = s.foreground(c)
    return s^


def _bg(value: String) raises -> Style:
    var s = Style()
    var c = scheme_color(value)
    if c:
        s = s.background(c)
    return s^


def _bg_fg(bg: String, fg: String) raises -> Style:
    var s = _bg(bg)
    var c = scheme_color(fg)
    if c:
        s = s.foreground(c)
    return s^


struct Styles(Copyable, Movable):
    var text: Style
    var title: Style
    var flag_description: Style
    var flag_default: Style
    var codeblock_base: Style
    var codeblock_text: Style
    var codeblock_comment: Style
    var codeblock_program_name: Style
    var codeblock_program_command: Style
    var codeblock_program_flag: Style
    var codeblock_program_argument: Style
    var codeblock_program_dimmed_argument: Style
    var codeblock_program_quoted_string: Style
    var program_name: Style
    var program_command: Style
    var program_flag: Style
    var program_argument: Style
    var program_dimmed_argument: Style
    var program_quoted_string: Style
    var span: Style
    var error_text: Style
    var error_header: Style

    def __init__(out self, s: ColorScheme, width: Int) raises:
        var title_first = Transform(TRANSFORM_TITLE_FIRST_WORD)
        self.text = _fg(s.get("base"))
        self.title = (
            _fg(s.get("title"))
            .bold(True)
            .transform(Transform(TRANSFORM_UPPER))
            .padding(1, 0)
            .margin(0, 2)
        )
        self.flag_description = _fg(s.get("description")).transform(title_first)
        self.flag_default = _fg(s.get("flag_default"))
        var cb = s.get("codeblock")
        self.codeblock_base = (
            _bg_fg(cb, s.get("base")).margin_left(2).padding(1, 2)
        )
        self.codeblock_text = _bg(cb)
        self.codeblock_comment = _bg_fg(cb, s.get("comment"))
        self.codeblock_program_name = _bg_fg(cb, s.get("program"))
        self.codeblock_program_command = _bg_fg(cb, s.get("command"))
        self.codeblock_program_flag = _bg_fg(cb, s.get("flag"))
        self.codeblock_program_argument = _bg_fg(cb, s.get("argument"))
        self.codeblock_program_dimmed_argument = _bg_fg(
            cb, s.get("dimmed_argument")
        )
        self.codeblock_program_quoted_string = _bg_fg(
            cb, s.get("quoted_string")
        )
        self.program_name = _fg(s.get("program"))
        self.program_command = _fg(s.get("command"))
        self.program_flag = _fg(s.get("flag"))
        self.program_argument = _fg(s.get("argument"))
        self.program_dimmed_argument = _fg(s.get("dimmed_argument"))
        self.program_quoted_string = _fg(s.get("quoted_string"))
        self.span = _bg(cb)
        self.error_text = (
            Style().margin_left(2).width(width - 4).transform(title_first)
        )
        self.error_header = (
            _bg_fg(s.get("error_header_bg"), s.get("error_header_fg"))
            .bold(True)
            .padding(0, 1)
            .margin(1)
            .margin_left(2)
            .set_string("ERROR")
        )


def make_styles(s: ColorScheme, width: Int) raises -> Styles:
    """CLI-105: build the style set from a colour scheme at the given width."""
    return Styles(s, width)
