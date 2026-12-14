"""tui.huh.spinner: the loading spinner (huh/spinner; FORM-223..233).

A themed wrapper around `tui.bubbles.spinner`: twelve frame sets, a title,
and the default theme (pink frame, `#00020A` or `#FFFDF5` title for a light
or dark background). `view` draws the current frame followed directly by the
title; the accessible run prints a static line instead of animating.
"""

from tui.bubbles.spinner import (
    NextTick,
    Spinner as FrameSpinner,
    SpinnerDef,
    TickMsg,
    dot,
    ellipsis,
    globe,
    hamburger,
    jump,
    line,
    meter,
    mini_dot,
    monkey,
    moon,
    points,
    pulse,
)
from tui.style import Style
from tui.style.color import color

comptime SPINNER_LINE = 0
comptime SPINNER_DOTS = 1
comptime SPINNER_MINI_DOT = 2
comptime SPINNER_JUMP = 3
comptime SPINNER_POINTS = 4
comptime SPINNER_PULSE = 5
comptime SPINNER_GLOBE = 6
comptime SPINNER_MOON = 7
comptime SPINNER_MONKEY = 8
comptime SPINNER_METER = 9
comptime SPINNER_HAMBURGER = 10
comptime SPINNER_ELLIPSIS = 11

comptime DEFAULT_TITLE = "Loading..."


def spinner_def(kind: Int) -> SpinnerDef:
    """FORM-224: the frames of each type, identical to the Bubbles spinner."""
    if kind == SPINNER_LINE:
        return line()
    if kind == SPINNER_MINI_DOT:
        return mini_dot()
    if kind == SPINNER_JUMP:
        return jump()
    if kind == SPINNER_POINTS:
        return points()
    if kind == SPINNER_PULSE:
        return pulse()
    if kind == SPINNER_GLOBE:
        return globe()
    if kind == SPINNER_MOON:
        return moon()
    if kind == SPINNER_MONKEY:
        return monkey()
    if kind == SPINNER_METER:
        return meter()
    if kind == SPINNER_HAMBURGER:
        return hamburger()
    if kind == SPINNER_ELLIPSIS:
        return ellipsis()
    return dot()


struct SpinnerInit(Copyable, Movable):
    """FORM-228: what `init` does, as data (a Cmd batch cannot be compared)."""

    var requests_background_color: Bool
    var starts_ticking: Bool
    var runs_action: Bool  # the action Cmd yields `done{err}`; else nothing

    def __init__(out self, runs_action: Bool):
        self.requests_background_color = True
        self.starts_ticking = True
        self.runs_action = runs_action


struct HuhSpinner(Copyable, Movable):
    """FORM-223: defaults are Dots, `Loading...` and the default theme."""

    var frames: FrameSpinner
    var title: String
    var dark: Bool
    var output_fd: Int  # FORM-235: stdout by default
    var input_fd: Int  # FORM-235: stdin by default

    def __init__(out self) raises:
        self.frames = FrameSpinner(dot(), Style().foreground(color("#F780E2")))
        self.title = DEFAULT_TITLE
        self.dark = False
        self.output_fd = 1
        self.input_fd = 0

    def init_plan(self, has_action: Bool) -> SpinnerInit:
        """FORM-228: `init` requests the background colour, starts ticking
        and runs the action (yielding `done{err}`); without an action that
        Cmd yields nothing."""
        return SpinnerInit(has_action)

    def with_output(mut self, fd: Int):
        """FORM-235: the output stream, for both accessible and TUI mode."""
        self.output_fd = fd

    def with_input(mut self, fd: Int):
        """FORM-235: the input stream, for both accessible and TUI mode."""
        self.input_fd = fd

    def accessible_blocks(
        self, has_context: Bool, context_error: String, has_action: Bool
    ) -> Bool:
        """FORM-234: an accessible run with a context but no action blocks
        until the context is cancelled (`context_error` is its current
        state; empty means still live)."""
        return has_context and not has_action and context_error == ""

    def finish_blocked(
        self, mut out: String, cancel_error: String
    ) raises -> String:
        """FORM-234: the context was cancelled while the accessible run was
        blocked: the static line was written and the cancellation is
        returned."""
        out += self.accessible_output()
        return cancel_error

    def set_type(mut self, kind: Int) raises:
        self.frames = FrameSpinner(
            spinner_def(kind), Style().foreground(color("#F780E2"))
        )

    def set_title(mut self, title: String):
        self.title = title

    def set_dark_background(mut self, dark: Bool):
        """A BackgroundColorMsg picks the title colour (FORM-225)."""
        self.dark = dark

    def tick(mut self) -> Optional[NextTick]:
        """Advance one frame, like the program's spinner tick (FORM-224)."""
        return self.frames.update_tick(self.frames.tick())

    def _title_style(self) raises -> Style:
        return Style().foreground(color("#FFFDF5" if self.dark else "#00020A"))

    def view(self) raises -> String:
        """FORM-227: the frame, then the styled title with no separator
        (the frame text carries its own trailing space)."""
        var out = self.frames.view()
        if self.title != "":
            out += self._title_style().render(self.title)
        return out^

    def accessible_output(self) raises -> String:
        """FORM-232: hide the cursor, the title without its `...`, an
        unstyled `...` (the frame style is only applied by `view`), then
        show the cursor again. Without terminal files the background is
        assumed dark."""
        var title = self.title
        if self.title.endswith("..."):
            var trimmed = String(self.title[byte = 0 : self.title.byte_length() - 3])
            title = trimmed
        var styled = Style().foreground(color("#FFFDF5")).render(title)
        return "\x1b[?25l" + styled + "..." + "\x1b[?25h"

    def run_accessible(
        self,
        mut out: String,
        has_context: Bool,
        context_error: String,
        has_action: Bool,
        action_error: String,
    ) raises -> String:
        """FORM-229..231: `Run` in accessible mode. With neither a context
        nor an action nothing happens; a context that is already cancelled
        returns its error before anything is written; otherwise the static
        line is written and the action's error (if any) is returned. The
        action itself runs in the caller; this decides the outcome."""
        if not has_context and not has_action:
            return String()
        if context_error != "":
            return context_error
        out += self.accessible_output()
        if has_action:
            return action_error
        return String()
