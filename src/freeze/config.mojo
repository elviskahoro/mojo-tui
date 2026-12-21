"""tui.freeze.config: freeze configuration (FRZ-001..004).

Defaults mirror upstream `configurations/base.json`; `default` and
`full` template configs are reduced to their deltas in `template_config`.
PNG/WebP output is out of scope for this port (D18: SVG first).
"""


def _floats(*vals: Float64) -> List[Float64]:
    var out = List[Float64]()
    for v in vals:
        out.append(Float64(v))
    return out^


comptime SIDE_TOP = 0
comptime SIDE_RIGHT = 1
comptime SIDE_BOTTOM = 2
comptime SIDE_LEFT = 3


def expand_padding(p: List[Float64]) -> List[Float64]:
    """FRZ-001: `expandPadding` — 1 value replicates, 2 values are
    vertical/horizontal, 4 values are top/right/bottom/left, anything
    else (including 3) zeroes."""
    var out = _floats(0.0, 0.0, 0.0, 0.0)
    if len(p) == 1:
        for i in range(4):
            out[i] = p[0]
    elif len(p) == 2:
        out[SIDE_TOP] = p[0]
        out[SIDE_BOTTOM] = p[0]
        out[SIDE_RIGHT] = p[1]
        out[SIDE_LEFT] = p[1]
    elif len(p) == 4:
        for i in range(4):
            out[i] = p[i]
    return out^


def _clamp(n: Int, low: Int, high: Int) -> Int:
    return min(max(n, low), high)


def cut_lines(text: String, window: List[Int]) -> String:
    """FRZ-002: `cut` — select a 0-based [start, end] inclusive window
    (the CLI converts the user's 1-based --lines first); a negative
    single value counts back from the end."""
    if len(window) == 0:
        return text.copy()
    if len(window) == 1 and window[0] == 0:
        return text.copy()
    if len(window) == 2 and window[0] == 0 and window[1] == -1:
        return text.copy()
    var lines = text.split("\n")
    var start = 0
    var end = len(lines)
    if len(window) == 1:
        if window[0] > 0:
            start = window[0]
        else:
            start = len(lines) + window[0]
    elif len(window) >= 2:
        start = window[0]
        end = window[1]
    start = _clamp(start, 0, len(lines))
    end = _clamp(end + 1, start, len(lines))
    if start == end and start < len(lines):
        return String(lines[start])
    var kept = List[String]()
    for i in range(start, end):
        kept.append(String(lines[i]))
    return "\n".join(kept)


def wrap_lines(text: String, width: Int) -> String:
    """FRZ-003: hard-wrap each line at `width` columns (replacing
    cellbuf.Wrap for plain text; ANSI input is stripped before this)."""
    if width <= 0:
        return text.copy()
    var out = List[String]()
    for ln in text.split("\n"):
        var line = String(ln)
        var chunk = String()
        var n = 0
        for cp in line.codepoint_slices():
            if n >= width:
                out.append(chunk)
                chunk = String()
                n = 0
            chunk += String(cp)
            n += 1
        out.append(chunk)
    return "\n".join(out)


struct FreezeConfig(Copyable, Movable):
    """FRZ-004: the screenshot configuration, defaults from base.json."""

    var background: String
    var margin: List[Float64]  # expanded TRBL after expand_padding
    var padding: List[Float64]  # expanded TRBL after expand_padding
    var window: Bool
    var width: Float64  # 0 = auto
    var height: Float64  # 0 = auto
    var theme: String
    var font_family: String
    var font_size: Float64
    var line_height: Float64
    var border_radius: Float64
    var border_width: Float64
    var border_color: String
    var shadow_blur: Float64
    var shadow_x: Float64
    var shadow_y: Float64
    var show_line_numbers: Bool
    var wrap: Int

    def __init__(out self):
        """`configurations/base.json` values."""
        self.background = "#171717"
        self.margin = expand_padding(_floats(0.0))
        self.padding = expand_padding(_floats(20.0, 40.0, 20.0, 20.0))
        self.window = False
        self.width = 0.0
        self.height = 0.0
        self.theme = "charm"
        self.font_family = "JetBrains Mono"
        self.font_size = 14.0
        self.line_height = 1.2
        self.border_radius = 0.0
        self.border_width = 0.0
        self.border_color = "#515151"
        self.shadow_blur = 0.0
        self.shadow_x = 0.0
        self.shadow_y = 0.0
        self.show_line_numbers = False
        self.wrap = 0


def template_config(name: String) -> Optional[FreezeConfig]:
    """FRZ-005: built-in `--config` templates. `base` is the defaults;
    `default`/`full` upstream templates overlay window controls (and,
    for full, padding/border/shadow/font deltas). Unknown names return
    None so the CLI can fall back to a user config file path."""
    if name == "base":
        return Optional[FreezeConfig](FreezeConfig())
    if name == "default":
        var c = FreezeConfig()
        c.window = True
        return Optional[FreezeConfig](c^)
    if name == "full":
        # configurations/full.json verbatim (over base values).
        var c = FreezeConfig()
        c.window = True
        c.border_radius = 8.0
        c.border_width = 1.0
        c.shadow_blur = 24.0
        c.shadow_y = 12.0
        c.margin = expand_padding(_floats(50.0, 60.0, 70.0, 60.0))
        return Optional[FreezeConfig](c^)
    return Optional[FreezeConfig](None)
