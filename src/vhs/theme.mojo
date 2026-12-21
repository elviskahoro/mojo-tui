"""tui.vhs.theme: terminal themes (VHS-010).

The default palette is upstream vhs's DefaultTheme (style.go values).
Named themes are a subset of upstream's 348-entry themes.json; unknown
names fall back to the default (upstream errors, but a recording that
falls back beats none — the CLI warns).
"""


struct VhsTheme(Copyable, Movable):
    var name: String
    var background: String
    var foreground: String
    var cursor: String
    var palette: List[String]  # 16 entries, ANSI 0-15

    def __init__(
        out self,
        name: String,
        background: String,
        foreground: String,
        cursor: String,
        var palette: List[String],
    ):
        self.name = name.copy()
        self.background = background.copy()
        self.foreground = foreground.copy()
        self.cursor = cursor.copy()
        self.palette = palette^

    def color(self, code: Int) -> String:
        """Map an emulator colour code to a hex string."""
        if code < 0:
            return self.foreground.copy()
        if code < 16:
            return self.palette[code].copy()
        if code < 1000:
            return _palette256_hex(code)
        var rgb = code - 2000
        return (
            "#" + _hex2((rgb >> 16) & 255) + _hex2((rgb >> 8) & 255) + _hex2(rgb & 255)
        )


def _hex2(b: Int) -> String:
    var digits = String("0123456789ABCDEF")
    var h = String(digits[byte = ((b >> 4) & 15) : ((b >> 4) & 15) + 1])
    var l = String(digits[byte = (b & 15) : (b & 15) + 1])
    return h + l


def _palette256_hex(n: Int) -> String:
    if n < 16:
        return String()
    if n >= 232:
        var v = 8 + (n - 232) * 10
        return "#" + _hex2(v) + _hex2(v) + _hex2(v)
    var m = n - 16
    var levels = List[Int]()
    levels.append(0)
    levels.append(95)
    levels.append(135)
    levels.append(175)
    levels.append(215)
    levels.append(255)
    return (
        "#"
        + _hex2(levels[m // 36])
        + _hex2(levels[(m // 6) % 6])
        + _hex2(levels[m % 6])
    )


def _pal(items: List[String]) -> List[String]:
    return items.copy()


def default_theme() -> VhsTheme:
    """VHS-010: upstream DefaultTheme palette (style.go)."""
    var p = List[String]()
    for c in [
        "#282a2e",
        "#D74E6F",
        "#31BB71",
        "#D3E561",
        "#8056FF",
        "#ED61D7",
        "#04D7D7",
        "#bfbfbf",
        "#4d4d4d",
        "#FE5F86",
        "#00D787",
        "#EBFF71",
        "#9B79FF",
        "#FF7AEA",
        "#00FEFE",
        "#e6e6e6",
    ]:
        p.append(String(c))
    return VhsTheme("default", "#171717", "#dddddd", "#dddddd", p^)


def theme_for(name: String) -> VhsTheme:
    """VHS-011: named themes (subset of upstream themes.json)."""
    var n = name.lower()
    if n == "dracula":
        var p = List[String]()
        for c in [
            "#000000",
            "#ff5555",
            "#50fa7b",
            "#f1fa8c",
            "#bd93f9",
            "#ff79c6",
            "#8be9fd",
            "#bbbbbb",
            "#555555",
            "#ff5555",
            "#50fa7b",
            "#f1fa8c",
            "#bd93f9",
            "#ff79c6",
            "#8be9fd",
            "#ffffff",
        ]:
            p.append(String(c))
        return VhsTheme("Dracula", "#1e1f29", "#f8f8f2", "#bbbbbb", p^)
    if n == "github dark":
        var p2 = List[String]()
        for c in [
            "#000000",
            "#f78166",
            "#56d364",
            "#e3b341",
            "#6ca4f8",
            "#db61a2",
            "#2b7489",
            "#ffffff",
            "#4d4d4d",
            "#f78166",
            "#56d364",
            "#e3b341",
            "#6ca4f8",
            "#db61a2",
            "#2b7489",
            "#ffffff",
        ]:
            p2.append(String(c))
        return VhsTheme("GitHub Dark", "#101216", "#8b949e", "#c9d1d9", p2^)
    return default_theme()


def is_known_theme(name: String) -> Bool:
    var n = name.lower()
    return n == "default" or n == "dracula" or n == "github dark"
