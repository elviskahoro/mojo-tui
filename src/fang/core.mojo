"""tui.fang.core: fang's small pure pieces (CLI-020..025, CLI-100..103, usage
error sniffing). Colors are `#rrggbb` or `ansi16:N`; "" means unset.
"""

comptime SLOTS = [
    "base",
    "title",
    "description",
    "codeblock",
    "program",
    "dimmed_argument",
    "comment",
    "flag",
    "flag_default",
    "command",
    "quoted_string",
    "argument",
    "help",
    "dash",
    "error_header_fg",
    "error_header_bg",
    "error_details",
]


struct ColorScheme(Copyable, Movable):
    """The 17 slots of CLI-100 (ErrorHeader split into fg/bg)."""

    var names: List[String]
    var colors: List[String]

    def __init__(out self):
        self.names = List[String]()
        self.colors = List[String]()

    def set(mut self, slot: String, color: String):
        self.names.append(slot)
        self.colors.append(color)

    def get(self, slot: String) -> String:
        for i in range(len(self.names)):
            if self.names[i] == slot:
                return self.colors[i]
        return String()


def default_color_scheme(is_dark: Bool) -> ColorScheme:
    """CLI-102: Charm's default scheme (light, dark)."""
    var s = ColorScheme()
    s.set("base", "#dfdbdd" if is_dark else "#3a3943")
    s.set("title", "#6b50ff")
    s.set("description", "#dfdbdd" if is_dark else "#3a3943")
    s.set("codeblock", "#2f2e36" if is_dark else "#f1efef")
    s.set("program", "#7272ff" if is_dark else "#00a4ff")
    s.set("dimmed_argument", "#605f6b" if is_dark else "#858392")
    s.set("comment", "#747282" if is_dark else "#858392")
    s.set("flag", "#12c78f" if is_dark else "#0cb37f")
    s.set("flag_default", "#858392" if is_dark else "#bfbcc8")
    s.set("command", "#ff79d0" if is_dark else "#ff4fbf")
    s.set("quoted_string", "#ff7f90" if is_dark else "#ff577d")
    s.set("argument", "#dfdbdd" if is_dark else "#3a3943")
    s.set("help", "")
    s.set("dash", "")
    s.set("error_header_fg", "#fffaf1")
    s.set("error_header_bg", "#ff388b")
    s.set("error_details", "")
    return s^


def ansi_color_scheme(is_dark: Bool) -> ColorScheme:
    """CLI-103: the 16-colour scheme."""
    var base = "ansi16:7" if is_dark else "ansi16:0"
    var s = ColorScheme()
    s.set("base", base)
    s.set("title", "ansi16:4")
    s.set("description", base)
    s.set("codeblock", "")
    s.set("program", "")
    s.set("dimmed_argument", "")
    s.set("comment", "ansi16:8" if is_dark else "ansi16:15")
    s.set("flag", "ansi16:5")
    s.set("flag_default", "ansi16:13")
    s.set("command", "ansi16:6")
    s.set("quoted_string", "ansi16:2")
    s.set("argument", base)
    s.set("help", base)
    s.set("dash", base)
    s.set("error_header_fg", "ansi16:0")
    s.set("error_header_bg", "ansi16:1")
    s.set("error_details", "ansi16:1")
    return s^


def is_usage_error(message: String) -> Bool:
    """Usage errors are recognised by cobra's/pflag's message prefixes."""
    return (
        message.startswith("flag needs an argument:")
        or message.startswith("unknown flag:")
        or message.startswith("unknown shorthand flag:")
        or message.startswith("unknown command")
        or message.startswith("invalid argument")
    )


def resolve_version(
    version: String, commit: String, build_version: String, build_commit: String
) -> String:
    """CLI-022..025: the string `--version` prints after `<name> version `.

    `build_version` empty means no build info (compile-time defines)."""
    var v = version
    var c = commit
    if v == "":
        if build_version != "":
            v = build_version
            c = build_commit
        else:
            v = "unknown (built from source)"
    if c.count_codepoints() >= 7:
        var short = String()
        var n = 0
        for cp in c.codepoint_slices():
            if n >= 7:
                break
            short += cp
            n += 1
        v += " (" + short + ")"
    return v
