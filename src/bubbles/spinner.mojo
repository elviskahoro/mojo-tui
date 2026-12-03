"""tui.bubbles.spinner: animated spinner model (spec 03 CMP-SPN).

Upstream: charm.land/bubbles/v2 spinner/spinner.go, read for behaviour only.

The model is runtime-agnostic: `update_tick` consumes a tick and returns the
next tick to schedule (the glue wraps it in a `Cmd.tick`), `tick()` builds the
tick that starts the spinner. Frame intervals use Go's integer nanosecond
division (1s/12 = 83,333,333 ns).
"""

from std.collections import List, Optional

from tui.bubbles.ids import next_component_id
from tui.style import Style
from tui.tea.ffi import now_ns

comptime _SECOND_NS = 1_000_000_000


struct SpinnerDef(Copyable, Movable):
    """A frame list plus its interval (Go `spinner.Spinner`)."""

    var frames: List[String]
    var fps_ns: Int

    def __init__(out self, frames: List[String], fps_ns: Int):
        self.frames = frames.copy()
        self.fps_ns = fps_ns


def _mk(frames: List[String], divisor: Int) -> SpinnerDef:
    return SpinnerDef(frames, _SECOND_NS // divisor)


def _l(*xs: String) -> List[String]:
    var out = List[String]()
    for x in xs:
        out.append(x)
    return out^


def line() -> SpinnerDef:
    return _mk(_l("|", "/", "-", "\\"), 10)


def dot() -> SpinnerDef:
    return _mk(_l("⣾ ", "⣽ ", "⣻ ", "⢿ ", "⡿ ", "⣟ ", "⣯ ", "⣷ "), 10)


def mini_dot() -> SpinnerDef:
    return _mk(_l("⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏"), 12)


def jump() -> SpinnerDef:
    return _mk(_l("⢄", "⢂", "⢁", "⡁", "⡈", "⡐", "⡠"), 10)


def pulse() -> SpinnerDef:
    return _mk(_l("█", "▓", "▒", "░"), 8)


def points() -> SpinnerDef:
    return _mk(_l("∙∙∙", "●∙∙", "∙●∙", "∙∙●"), 7)


def globe() -> SpinnerDef:
    return _mk(_l("🌍", "🌎", "🌏"), 4)


def moon() -> SpinnerDef:
    return _mk(_l("🌑", "🌒", "🌓", "🌔", "🌕", "🌖", "🌗", "🌘"), 8)


def monkey() -> SpinnerDef:
    return _mk(_l("🙈", "🙉", "🙊"), 3)


def meter() -> SpinnerDef:
    return _mk(_l("▱▱▱", "▰▱▱", "▰▰▱", "▰▰▰", "▰▰▱", "▰▱▱", "▱▱▱"), 7)


def hamburger() -> SpinnerDef:
    return _mk(_l("☱", "☲", "☴", "☲"), 3)


def ellipsis() -> SpinnerDef:
    return _mk(_l("", ".", "..", "..."), 3)


struct TickMsg(Copyable, Movable):
    """Go `spinner.TickMsg{Time, ID, tag}`. `id == 0` is a global tick that
    every spinner accepts; `tag == 0` skips the staleness check."""

    var time_ns: Int
    var id: Int
    var tag: Int

    def __init__(out self, time_ns: Int, id: Int, tag: Int):
        self.time_ns = time_ns
        self.id = id
        self.tag = tag


struct NextTick(Copyable, Movable):
    """The tick `update_tick` asks the runtime to schedule."""

    var delay_ns: Int
    var id: Int
    var tag: Int

    def __init__(out self, delay_ns: Int, id: Int, tag: Int):
        self.delay_ns = delay_ns
        self.id = id
        self.tag = tag


struct Spinner(Copyable, Movable):
    var spinner: SpinnerDef
    var style: Style
    var _frame: Int
    var _id: Int
    var _tag: Int

    def __init__(out self):
        """Defaults per CMP-SPN-002: Line, zero style, frame 0, tag 0, fresh id."""
        self.spinner = line()
        self.style = Style()
        self._frame = 0
        self._id = next_component_id()
        self._tag = 0

    def __init__(out self, var spinner: SpinnerDef, var style: Style):
        """`WithSpinner` + `WithStyle`."""
        self.spinner = spinner^
        self.style = style^
        self._frame = 0
        self._id = next_component_id()
        self._tag = 0

    def id(self) -> Int:
        return self._id

    def frame(self) -> Int:
        return self._frame

    def tag(self) -> Int:
        return self._tag

    def tick(self) -> TickMsg:
        """The tick that starts the spinner (CMP-SPN-005)."""
        return TickMsg(now_ns(), self._id, self._tag)

    def update_tick(mut self, msg: TickMsg) -> Optional[NextTick]:
        """CMP-SPN-003/004/006: ignore foreign/stale ticks, else advance,
        wrap, bump the tag and schedule the next tick."""
        if msg.id > 0 and msg.id != self._id:
            return None
        if msg.tag > 0 and msg.tag != self._tag:
            return None
        self._frame += 1
        if self._frame >= len(self.spinner.frames):
            self._frame = 0
        self._tag += 1
        return NextTick(self.spinner.fps_ns, self._id, self._tag)

    def view(self) -> String:
        """CMP-SPN-007."""
        if self._frame >= len(self.spinner.frames):
            return "(error)"
        var f = self.spinner.frames[self._frame]
        return self.style.render(f)
