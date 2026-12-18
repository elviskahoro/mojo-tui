"""tui.bubbles.progress: progress bar model (spec 03 CMP-PRG).

Upstream: charm.land/bubbles/v2 progress/progress.go, read for behaviour only.

Rendering (CMP-PRG-010..018) takes the percent as an argument; animation
(CMP-PRG-006..009) is a spring stepped by `update_frame`, which returns
whether the glue should schedule another frame (after `FRAME_NS`). Colour
functions (CMP-PRG-014) are data (`ColorFunc` threshold ladders), since Mojo
cannot store a function in a struct (docs/learnings.md). The tick command is
data too: `FrameCmd` (CMP-PRG-006/007).
"""

from std.collections import List, Optional
from std.math import floor

from tui.bubbles.ids import next_component_id
from tui.harmonica.spring import Spring, fps
from tui.style import Style, blend_1d, color, width
from tui.style.color import Color

comptime FPS = 60
comptime FRAME_NS = 1_000_000_000 // 60
comptime DEFAULT_WIDTH = 40
comptime DEFAULT_FREQUENCY = 18.0
comptime DEFAULT_DAMPING = 1.0
comptime HALF_BLOCK = "▌"
comptime FULL_BLOCK = "█"
comptime EMPTY_BLOCK = "░"


def format_percent(fmt: String, value: Float64) -> String:
    """The `%d`-free subset of Go `Sprintf` the percent format needs: `%%`
    and `%[-0 +][width][.prec]f` with one float argument (CMP-PRG-011)."""
    var out = String()
    var n = fmt.byte_length()
    var i = 0
    while i < n:
        var c = Int(fmt.unsafe_ptr()[unsafe_offset=i])
        if c != 0x25:
            out += chr(c) if c < 0x80 else String(fmt[byte = i : i + 1])
            i += 1
            continue
        i += 1
        if i < n and Int(fmt.unsafe_ptr()[unsafe_offset=i]) == 0x25:
            out += "%"
            i += 1
            continue
        var left = False
        var zero = False
        var plus = False
        while i < n:
            var f = Int(fmt.unsafe_ptr()[unsafe_offset=i])
            if f == 0x2D:
                left = True
            elif f == 0x30:
                zero = True
            elif f == 0x2B:
                plus = True
            elif f == 0x20:
                pass
            else:
                break
            i += 1
        var w = 0
        while i < n:
            var d = Int(fmt.unsafe_ptr()[unsafe_offset=i])
            if d < 0x30 or d > 0x39:
                break
            w = w * 10 + d - 0x30
            i += 1
        var prec = 6
        if i < n and Int(fmt.unsafe_ptr()[unsafe_offset=i]) == 0x2E:
            i += 1
            prec = 0
            while i < n:
                var d = Int(fmt.unsafe_ptr()[unsafe_offset=i])
                if d < 0x30 or d > 0x39:
                    break
                prec = prec * 10 + d - 0x30
                i += 1
        i += 1  # the verb ('f')
        var neg = value < 0
        var x = -value if neg else value
        var scale = 1
        for _ in range(prec):
            scale *= 10
        var r = Int(floor(x * Float64(scale) + 0.5))
        var body = String(r // scale)
        if prec > 0:
            var frac = String(r % scale)
            while frac.byte_length() < prec:
                frac = "0" + frac.copy()
            body += "." + frac
        if neg:
            body = "-" + body.copy()
        elif plus:
            body = "+" + body.copy()
        while body.byte_length() < w:
            if left:
                body += " "
            elif zero:
                body = "0" + body.copy()
            else:
                body = " " + body.copy()
        out += body
    return out


comptime CF_NONE = 0
comptime CF_THRESHOLDS = 1


struct ColorFunc(Copyable, Movable):
    """CMP-PRG-014 as data (docs/decisions/w0-3-stored-callbacks.md): a
    threshold ladder over either the current cell fraction or the total
    fraction. `colors` has one more entry than `bounds`: the first colour
    whose bound is `>=` the value wins, the last colour is the fallback."""

    var kind: Int
    var on_total: Bool
    var bounds: List[Float64]
    var colors: List[Color]

    def __init__(out self):
        self.kind = CF_NONE
        self.on_total = False
        self.bounds = List[Float64]()
        self.colors = List[Color]()

    def is_set(self) -> Bool:
        return self.kind != CF_NONE

    def at(self, total: Float64, current: Float64) -> Color:
        var v = total if self.on_total else current
        for i in range(len(self.bounds)):
            if v <= self.bounds[i]:
                return self.colors[i]
        return self.colors[len(self.colors) - 1]


@fieldwise_init
struct FrameCmd(Copyable, Movable):
    """The frame command as data: deliver (id, tag) after `delay_ns`."""

    var id: Int
    var tag: Int
    var delay_ns: Int


struct Progress(Movable):
    """State of one progress bar (CMP-PRG-003)."""

    var width: Int
    var full: String
    var full_color: Color
    var empty: String
    var empty_color: Color
    var show_percentage: Bool
    var percent_format: String
    var percentage_style: Style
    var blend: List[Color]
    var scale_blend: Bool
    var color_func: ColorFunc
    var spring: Spring
    var _id: Int
    var _tag: Int
    var _percent_shown: Float64
    var _target: Float64
    var _velocity: Float64

    def __init__(out self) raises:
        self.width = DEFAULT_WIDTH
        self.full = HALF_BLOCK
        self.full_color = color("#7571F9")
        self.empty = EMPTY_BLOCK
        self.empty_color = color("#606060")
        self.show_percentage = True
        self.percent_format = " %3.0f%%"
        self.percentage_style = Style()
        self.blend = List[Color]()
        self.scale_blend = False
        self.color_func = ColorFunc()
        self.spring = Spring(fps(FPS), DEFAULT_FREQUENCY, DEFAULT_DAMPING)
        self._id = next_component_id()
        self._tag = 0
        self._percent_shown = 0.0
        self._target = 0.0
        self._velocity = 0.0

    # -- options (CMP-PRG-003 .. CMP-PRG-005) --------------------------------

    def with_fill_characters(mut self, full: String, empty: String):
        self.full = full
        self.empty = empty

    def without_percentage(mut self):
        self.show_percentage = False

    def with_scaled(mut self, enabled: Bool):
        self.scale_blend = enabled

    def with_default_blend(mut self) raises:
        self.with_colors(color("#5A56E0"), color("#EE6FF8"))

    def with_color_func(mut self, var f: ColorFunc):
        """CMP-PRG-005: sets the function and clears the blend."""
        self.color_func = f^
        self.blend = List[Color]()

    def with_colors(mut self, *colors: Color) raises:
        """0 colours: solid default; 1: solid; 2+: blend (CMP-PRG-004). A
        previously set colour function is cleared only by 0 or 1 colours."""
        if len(colors) <= 1:
            self.color_func = ColorFunc()
        if len(colors) == 0:
            self.full_color = color("#7571F9")
            self.blend = List[Color]()
        elif len(colors) == 1:
            self.full_color = colors[0]
            self.blend = List[Color]()
        else:
            var b = List[Color]()
            for c in colors:
                b.append(c)
            self.blend = b^

    def with_spring_options(mut self, frequency: Float64, damping: Float64):
        self.spring = Spring(fps(FPS), frequency, damping)

    def set_width(mut self, w: Int):
        self.width = w

    # -- animation (CMP-PRG-006 .. CMP-PRG-008) -------------------------------

    def id(self) -> Int:
        return self._id

    def tag(self) -> Int:
        return self._tag

    def percent(self) -> Float64:
        return self._target

    def set_percent(mut self, p: Float64) -> Int:
        """Clamp the target, bump the tag; the glue schedules a frame after
        `FRAME_NS` carrying (id, tag). Returns the new tag."""
        self._target = _clamp01(p)
        self._tag += 1
        return self._tag

    def incr_percent(mut self, v: Float64) -> Int:
        return self.set_percent(self.percent() + v)

    def decr_percent(mut self, v: Float64) -> Int:
        return self.set_percent(self.percent() - v)

    def is_animating(self) -> Bool:
        """CMP-PRG-008; velocity is compared signed on purpose."""
        var dist = self._percent_shown - self._target
        if dist < 0:
            dist = -dist
        return not (dist < 0.001 and self._velocity < 0.01)

    def frame_cmd(self) -> FrameCmd:
        """CMP-PRG-006: the frame to schedule for the current tag."""
        return FrameCmd(self._id, self._tag, FRAME_NS)

    def update_frame(mut self, id: Int, tag: Int) -> Bool:
        """CMP-PRG-007: True when another frame must be scheduled."""
        if id != self._id or tag != self._tag:
            return False
        if not self.is_animating():
            return False
        var step = self.spring.update(self._percent_shown, self._velocity, self._target)
        self._percent_shown = step[0]
        self._velocity = step[1]
        return True

    # -- view (CMP-PRG-010 .. CMP-PRG-018) ------------------------------------

    def view(self) raises -> String:
        return self.view_as(self._percent_shown)

    def view_as(self, percent: Float64) raises -> String:
        var ptext = self._percentage_view(percent)
        var tw = self.width - width(ptext)
        if tw < 0:
            tw = 0
        return self._bar_view(percent, tw) + ptext

    def _percentage_view(self, percent: Float64) raises -> String:
        if not self.show_percentage:
            return String()
        var text = format_percent(self.percent_format, _clamp01(percent) * 100.0)
        return self.percentage_style.copy().inline(True).render(text)

    def _bar_view(self, percent: Float64, tw: Int) raises -> String:
        var fw = Int(_round_away(Float64(tw) * percent))
        if fw > tw:
            fw = tw
        if fw < 0:
            fw = 0
        var out = String()
        if self.color_func.is_set():
            var half = self.full == HALF_BLOCK
            var style = Style()
            var half_perc = 0.5 / Float64(tw)
            for i in range(fw):
                var current = Float64(i) / Float64(tw)
                style = style.foreground(self.color_func.at(percent, current))
                if half:
                    var nxt = current + half_perc
                    if nxt > 1.0:
                        nxt = 1.0
                    style = style.background(self.color_func.at(percent, nxt))
                out += style.copy().render(self.full)
        elif len(self.blend) >= 2:
            var half = self.full == HALF_BLOCK
            var m = 2 if half else 1
            var n = fw if self.scale_blend else tw
            var stops = List[Optional[Color]]()
            for c in self.blend:
                stops.append(Optional[Color](c))
            var blended = blend_1d(n * m, stops)
            if blended:
                var bl = blended.take()
                for i in range(fw):
                    if half:
                        out += (
                            Style()
                            .foreground(bl[i * 2])
                            .background(bl[i * 2 + 1])
                            .render(self.full)
                        )
                    else:
                        out += Style().foreground(bl[i]).render(self.full)
        elif fw > 0:
            out += Style().foreground(self.full_color).render(_repeat(self.full, fw))
        else:
            # Upstream renders the empty repeat through the style too.
            out += Style().foreground(self.full_color).render("")
        out += Style().foreground(self.empty_color).render(_repeat(self.empty, tw - fw))
        return out


def _clamp01(p: Float64) -> Float64:
    if p < 0.0:
        return 0.0
    if p > 1.0:
        return 1.0
    return p


def _round_away(x: Float64) -> Float64:
    """Go `math.Round`: half away from zero."""
    if x < 0:
        return -floor(-x + 0.5)
    return floor(x + 0.5)


def _repeat(s: String, n: Int) -> String:
    var out = String()
    for _ in range(n):
        out += s
    return out
