"""tui.bubbles.cursor: blinking text cursor model (spec 03 CMP-CUR).

Upstream: charm.land/bubbles/v2 cursor/cursor.go, read for behaviour only.
Like the spinner, the model is runtime-agnostic: commands are returned as
`BlinkCmd` values (delay, id, tag) for the glue to schedule, and
`update_blink` consumes the delivered message.
"""

from std.collections import Optional

from tui.bubbles.ids import next_component_id
from tui.style import Style

comptime DEFAULT_BLINK_SPEED_NS = 530_000_000

comptime BLINK = 0
comptime STATIC = 1
comptime HIDE = 2


def mode_string(mode: Int) -> String:
    """CMP-CUR-002."""
    if mode == BLINK:
        return "blink"
    if mode == STATIC:
        return "static"
    if mode == HIDE:
        return "hidden"
    return ""


@fieldwise_init
struct BlinkCmd(Copyable, Movable):
    """The blink message to deliver after `delay_ns` (CMP-CUR-005)."""

    var delay_ns: Int
    var id: Int
    var tag: Int


@fieldwise_init
struct InitialBlinkMsg(Copyable, Movable):
    """The package-level initial-blink message (cursor.Blink, CMP-CUR-006)."""

    pass


def initial_blink_msg() -> InitialBlinkMsg:
    """cursor.Blink(): hand the result to a cursor's `update_initial_blink`."""
    return InitialBlinkMsg()


struct Cursor(Copyable, Movable):
    var style: Style
    var text_style: Style
    var blink_speed_ns: Int
    var is_blinked: Bool
    var _id: Int
    var _focus: Bool
    var _blink_tag: Int
    var _mode: Int
    var _char: String

    def __init__(out self):
        """CMP-CUR-001."""
        self.style = Style()
        self.text_style = Style()
        self.blink_speed_ns = DEFAULT_BLINK_SPEED_NS
        self.is_blinked = True
        self._id = next_component_id()
        self._focus = False
        self._blink_tag = 0
        self._mode = BLINK
        self._char = String()

    def id(self) -> Int:
        return self._id

    def mode(self) -> Int:
        return self._mode

    def focused(self) -> Bool:
        return self._focus

    def set_char(mut self, s: String):
        """CMP-CUR-010."""
        self._char = s

    def set_mode(mut self, mode: Int) -> Optional[BlinkCmd]:
        """CMP-CUR-003: out of range is ignored; only blink mode returns the
        initial blink command."""
        if mode < BLINK or mode > HIDE:
            return None
        self._mode = mode
        self.is_blinked = mode == HIDE or not self._focus
        if mode == BLINK:
            return Optional[BlinkCmd](BlinkCmd(0, self._id, self._blink_tag))
        return None

    def focus(mut self) -> Optional[BlinkCmd]:
        """CMP-CUR-004."""
        self._focus = True
        self.is_blinked = self._mode == HIDE
        if self._mode == BLINK:
            return self.blink()
        return None

    def blur(mut self):
        self._focus = False
        self.is_blinked = True

    def blink(mut self) -> Optional[BlinkCmd]:
        """CMP-CUR-005: bumps the tag so earlier commands go stale."""
        if self._mode != BLINK:
            return None
        self._blink_tag += 1
        return Optional[BlinkCmd](
            BlinkCmd(self.blink_speed_ns, self._id, self._blink_tag)
        )

    def update_initial_blink(mut self) -> Optional[BlinkCmd]:
        """CMP-CUR-006: the package-level initial-blink message."""
        if self._mode == BLINK and self._focus:
            return self.blink()
        return None

    def update_blink(mut self, id: Int, tag: Int) -> Optional[BlinkCmd]:
        """CMP-CUR-008: ignored unless blink mode, focused, and (id, tag)
        match; otherwise toggles and schedules the next blink."""
        if self._mode != BLINK or not self._focus:
            return None
        if id != self._id or tag != self._blink_tag:
            return None
        self.is_blinked = not self.is_blinked
        return self.blink()

    def view(self) raises -> String:
        """CMP-CUR-009."""
        if self.is_blinked:
            return self.text_style.copy().inline(True).render(self._char)
        return self.style.copy().inline(True).reverse(True).render(self._char)
