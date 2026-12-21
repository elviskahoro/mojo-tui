"""tui.freeze.theme: chroma-style token colours (FRZ-010..012).

The `charm` theme is upstream freeze's own style (style.go verbatim
values). A few well-known chroma themes map to token colours; unknown
names fall back to `charm`, as upstream does when a style is missing.
Token kinds are the glamour lexer's LK_* constants.
"""

from tui.glamour.lexer import (
    LK_BUILTIN,
    LK_COMMENT,
    LK_FUNC,
    LK_KEYWORD,
    LK_NUMBER,
    LK_PLAIN,
    LK_STRING,
    LK_TYPE,
)


struct FreezeTheme(Copyable, Movable):
    var name: String
    var text: String
    var comment: String
    var keyword: String
    var type_: String
    var func_: String
    var builtin: String
    var string: String
    var number: String
    var line_numbers: String

    def __init__(
        out self,
        name: String,
        text: String,
        comment: String,
        keyword: String,
        type_: String,
        func_: String,
        builtin: String,
        string_: String,
        number: String,
        line_numbers: String,
    ):
        self.name = name.copy()
        self.text = text.copy()
        self.comment = comment.copy()
        self.keyword = keyword.copy()
        self.type_ = type_.copy()
        self.func_ = func_.copy()
        self.builtin = builtin.copy()
        self.string = string_.copy()
        self.number = number.copy()
        self.line_numbers = line_numbers.copy()

    def color_for(self, kind: Int) -> String:
        if kind == LK_KEYWORD:
            return self.keyword.copy()
        if kind == LK_COMMENT:
            return self.comment.copy()
        if kind == LK_STRING:
            return self.string.copy()
        if kind == LK_NUMBER:
            return self.number.copy()
        if kind == LK_TYPE:
            return self.type_.copy()
        if kind == LK_FUNC:
            return self.func_.copy()
        if kind == LK_BUILTIN:
            return self.builtin.copy()
        return self.text.copy()


def charm_theme() -> FreezeTheme:
    """FRZ-010: upstream freeze's registered `charm` chroma style."""
    return FreezeTheme(
        "charm",
        "#C4C4C4",  # Text/Name
        "#676767",  # Comment
        "#00AAFF",  # Keyword
        "#635ADF",  # KeywordType
        "#00DC7F",  # NameFunction
        "#FF7CDB",  # NameBuiltin
        "#E38356",  # LiteralString
        "#6EEFC0",  # LiteralNumber
        "#777777",  # GenericSubheading (line-number gutter proxy)
    )


def theme_for(name: String) raises -> FreezeTheme:
    """FRZ-011: resolve a theme name; unknown names fall back to charm
    (upstream: missing chroma style -> charmStyle)."""
    var n = name.lower()
    if n == "dracula":
        return FreezeTheme(
            "dracula",
            "#F8F8F2",
            "#6272A4",
            "#FF79C6",
            "#8BE9FD",
            "#50FA7B",
            "#FFB86C",
            "#F1FA8C",
            "#BD93F9",
            "#6272A4",
        )
    if n == "tokyo-night" or n == "tokyonight":
        return FreezeTheme(
            "tokyo-night",
            "#C0CAF5",
            "#565F89",
            "#BB9AF7",
            "#7AA2F7",
            "#7DCFFF",
            "#FF9E64",
            "#9ECE6A",
            "#FF9E64",
            "#565F89",
        )
    if n == "monokai":
        return FreezeTheme(
            "monokai",
            "#F8F8F2",
            "#75715E",
            "#F92672",
            "#66D9EF",
            "#A6E22E",
            "#66D9EF",
            "#E6DB74",
            "#AE81FF",
            "#75715E",
        )
    if n == "github" or n == "github-light":
        return FreezeTheme(
            "github",
            "#24292E",
            "#6A737D",
            "#D73A49",
            "#005CC5",
            "#6F42C1",
            "#005CC5",
            "#032F62",
            "#005CC5",
            "#6A737D",
        )
    if n == "solarized-dark":
        return FreezeTheme(
            "solarized-dark",
            "#839496",
            "#586E75",
            "#859900",
            "#B58900",
            "#268BD2",
            "#2AA198",
            "#2AA198",
            "#D33682",
            "#586E75",
        )
    return charm_theme()
