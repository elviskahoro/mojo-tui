"""tui.tea.options: program options as data (02-runtime §4.7; task W3.5).

Upstream options are closures `func(*Program) error` applied in order at
the top of `Run()` (tea.go ~L636), later ones overriding earlier ones
(RT-096). Mojo 1.2 cannot store closures in struct fields (W0.2 spike),
so the port keeps `ProgramOptions` as plain data with one mutating setter
per upstream option; a run loop applies the whole struct when it starts.
Sequencing is preserved because the setters mutate one struct in call
order — the direct analogue of upstream's closure chain.

Wiring notes for the owning tasks:

- RT-084: `resolve_input_fd` implements the stdin→/dev/tty fallback and
  must be called at run start; the returned fd is closed when run()
  returns (only when it is not the original stdin).
- RT-086/RT-087: the query and keyboard-enhancement emitters (W3.6/W3.7)
  consult `may_await_replies` / `may_emit_keyboard_enhancements` before
  writing any sequence.
- RT-089: upstream clamps fps in `Run()` (tea.go ~L658), not in the
  option; the port mirrors that with `effective_fps()`.
- RT-090: profile detection is W2.3's `tui.style.profile.detect_profile`;
  `effective_profile` only layers the forced override on top.
- RT-094: contexts are app-owned (thread spawning cannot be generic, W0.2);
  `with_context()` marks the program as context-bound and the concrete
  loop kills the program (err_program_killed("<ctx err>")) when the parent
  cancels — see tests/test_w35_options.mojo.
- RT-095: `initial_window_size` implements "WithWindowSize dims are used
  as-is when output is not a tty" (the rest of initial-size handling —
  querying, COLUMNS/LINES fallback — is W3.4's RT-069/RT-070/RT-073).
"""

from std.collections import List
from std.ffi import external_call, c_int

from tui.term.tty import close_fd, is_terminal

from tui.style.color import Profile

from tui.tea.ffi import getenv
from tui.tea.filters import MsgFilter


comptime DEFAULT_FPS = 60
comptime MAX_FPS = 120


struct ProgramOptions(Copyable, Movable):
    """Every `With*`/`Without*` program option, as data (§4.7)."""

    var output_fd: Int  # RT-083: default stdout (1)
    var input_enabled: Bool  # RT-085: WithInput(nil) disables
    var input_fd: Int  # RT-084: default stdin (0); /dev/tty resolved at run
    var environ: Optional[List[String]]  # RT-088: None = process env
    var fps: Int  # RT-089: raw value; clamp via effective_fps()
    var profile: Optional[Profile]  # RT-090: None = detect
    var renderer_enabled: Bool  # RT-091: WithoutRenderer
    var signal_handler_enabled: Bool  # RT-092: WithoutSignalHandler
    var signals_ignored: Bool  # RT-093: WithoutSignals
    var catch_panics: Bool  # RT-080/RT-076: WithoutCatchPanics
    var window_width: Int  # RT-095: WithWindowSize
    var window_height: Int
    var has_context: Bool  # RT-094: WithContext
    var filter: MsgFilter  # RT-097/RT-098: WithFilter as closed data (#126)

    def __init__(out self):
        self.output_fd = 1
        self.input_enabled = True
        self.input_fd = 0
        self.environ = Optional[List[String]](None)
        self.fps = 0  # unset; effective_fps() -> DEFAULT_FPS
        self.profile = Optional[Profile](None)
        self.renderer_enabled = True
        self.signal_handler_enabled = True
        self.signals_ignored = False
        self.catch_panics = True
        self.window_width = 0
        self.window_height = 0
        self.has_context = False
        self.filter = MsgFilter()

    # ---- setters, one per upstream option, applied in call order (RT-096)

    def with_output(mut self, fd: Int):
        """`WithOutput` (RT-083)."""
        self.output_fd = fd

    def with_input(mut self, fd: Int):
        """`WithInput(reader)` (RT-084/RT-085): an explicit input source
        re-enables input (a later option overrides an earlier
        `with_input_disabled`, per RT-096)."""
        self.input_enabled = True
        self.input_fd = fd

    def with_input_disabled(mut self):
        """`WithInput(nil)` (RT-085): no reader, no raw mode on input, no
        queries."""
        self.input_enabled = False

    def with_environment(mut self, env: List[String]):
        """`WithEnvironment(env)` (RT-088): "K=V" entries replacing the
        process environment for TERM, colour detection, COLUMNS/LINES and
        EnvMsg."""
        self.environ = Optional[List[String]](env.copy())

    def with_fps(mut self, fps: Int):
        """`WithFPS` (RT-089): raw value stored; clamped at run start via
        `effective_fps()` (upstream clamps in Run(), tea.go ~L658)."""
        self.fps = fps

    def with_color_profile(mut self, profile: Profile):
        """`WithColorProfile` (RT-090): force the profile."""
        self.profile = Optional[Profile](profile)

    def without_renderer(mut self):
        """`WithoutRenderer` (RT-091)."""
        self.renderer_enabled = False

    def without_signal_handler(mut self):
        """`WithoutSignalHandler` (RT-092): install no handler at all."""
        self.signal_handler_enabled = False

    def without_signals(mut self):
        """`WithoutSignals` (RT-093): handler installed, signals ignored."""
        self.signals_ignored = True

    def without_catch_panics(mut self):
        """`WithoutCatchPanics` (RT-080)."""
        self.catch_panics = False

    def with_window_size(mut self, width: Int, height: Int):
        """`WithWindowSize` (RT-095)."""
        self.window_width = width
        self.window_height = height

    def with_context(mut self):
        """`WithContext` (RT-094): parent cancellation kills the program
        (the watcher thread is app-owned; see module docstring)."""
        self.has_context = True

    def with_filter(mut self, var filter: MsgFilter):
        """`WithFilter` (RT-097/RT-098): a later call replaces an earlier
        one (RT-096). The filter is data (`MsgFilter`), not a closure."""
        self.filter = filter^

    # ---- run-start resolution helpers

    def effective_fps(self) -> Int:
        """RT-089: `< 1` -> 60, `> 120` -> 120, else unchanged (upstream
        Run() clamping)."""
        if self.fps < 1:
            return DEFAULT_FPS
        if self.fps > MAX_FPS:
            return MAX_FPS
        return self.fps

    def env_get(self, key: String) raises -> Optional[String]:
        """RT-088: look `key` up in the effective environment — the
        replaced environment when `with_environment` was used, else the
        process environment (getenv)."""
        if self.environ is not None:
            var prefix = key + "="
            var plen = prefix.byte_length()
            for entry in self.environ[]:
                if entry.startswith(prefix):
                    return Optional[String](
                        String(entry[byte = plen : entry.byte_length()])
                    )
            return Optional[String](None)
        return getenv(key)

    def effective_profile(self, detected: Profile) -> Profile:
        """RT-090: the forced profile when set, else the detected one
        (detection is W2.3's `detect_profile`, run against the effective
        environment and output tty-ness)."""
        if self.profile is not None:
            return self.profile.value()
        return detected

    def may_await_replies(self) -> Bool:
        """RT-086: with input disabled, no query that expects a reply may
        be emitted (sync-output probes, colour, cursor position, clipboard
        read, terminal version, termcap, program-status support)."""
        return self.input_enabled

    def may_emit_keyboard_enhancements(self) -> Bool:
        """RT-087: with input disabled, the renderer must not emit
        modifyOtherKeys or kitty keyboard push/pop."""
        return self.input_enabled

    def terminal_init_needed(self) -> Bool:
        """RT-091: WithoutRenderer skips terminal init — no raw mode, no
        startup capability query."""
        return self.renderer_enabled


def resolve_input_fd(opts: ProgramOptions, stdin_fd: Int) raises -> Int:
    """RT-084: the run-start input resolution.

    With input disabled there is no input fd at all (the caller must not
    call this). If `stdin_fd` is a terminal it is used directly; otherwise
    the controlling TTY (`/dev/tty`) is opened and returned — the caller
    closes it when run() returns. Mirrors upstream tea.go ~L1088, including
    the error message shape on failure.
    """
    if not opts.input_enabled:
        raise Error("bubbletea: input is disabled (WithInput(nil))")
    if is_terminal(stdin_fd):
        return stdin_fd
    var path = String("/dev/tty")
    var fd = _open_readonly(path)
    if fd < 0:
        raise Error("bubbletea: error opening TTY")
    return fd


def _open_readonly(path: String) -> Int:
    """`open(path, O_RDONLY)`; -1 on failure (RT-084 /dev/tty open)."""
    var path_mut = path
    return Int(external_call["open", c_int](path_mut.as_c_string_span(), c_int(0)))


def close_input_fd(fd: Int, stdin_fd: Int):
    """RT-084: close the resolved input fd when run() returns — but never
    the original stdin, which the caller does not own."""
    if fd != stdin_fd:
        close_fd(fd)


def initial_window_size(
    opts: ProgramOptions, output_is_tty: Bool, queried_width: Int, queried_height: Int
) -> Tuple[Int, Int]:
    """RT-095: the initial window size. A tty output uses the queried
    size; a non-tty output reports the WithWindowSize dims as-is (default
    0x0, matching upstream). The queried-size fallbacks (COLUMNS/LINES,
    80x24) are W3.4 (RT-070)."""
    if output_is_tty:
        return (queried_width, queried_height)
    return (opts.window_width, opts.window_height)
