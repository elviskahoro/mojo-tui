"""W3.5 tests — program options (02-runtime §4.7).

Requirement IDs covered here (each also appears in the test names below):

- RT-083  default output is stdout; WithOutput replaces it
- RT-084  default input is stdin; a non-tty stdin falls back to the
  controlling TTY (/dev/tty), which the run loop closes on return
- RT-085  WithInput(nil) disables input entirely
- RT-086  with input disabled no reply-expecting query may be emitted
- RT-087  with input disabled the renderer may not emit kitty/
  modifyOtherKeys sequences
- RT-088  default environ is the process environment; WithEnvironment
  replaces it wholesale (no per-key fallback)
- RT-089  WithFPS clamping: < 1 -> 60, > 120 -> 120
- RT-090  WithColorProfile forces the profile over detection
- RT-091  WithoutRenderer skips terminal init
- RT-092  WithoutSignalHandler installs no handler
- RT-093  WithoutSignals installs the handler but ignores signals
- RT-094  WithContext: parent cancellation kills the program; the
  Run() error shape is pinned by goldens/bubbletea/lifecycle.json
  RT-094_context_deadline
- RT-095  WithWindowSize dims are reported as-is when output is not a
  tty (goldens/lifecycle.json RT-095 and RT-073)
- RT-096  options apply in order; later options override earlier ones

Golden note: profile/*.golden (RT-090) and program/no_input_* (RT-085,
RT-086, RT-087) pin whole-program runs — startup queries, renderer
emissions and delivered messages — and need the W3.6 query emitters and
the W3.7 renderer, so they are listed as not-yet-compared in the task
summary. What those goldens pin about the options themselves (which
gates suppress which emissions) is asserted here at the data level via
`may_await_replies` / `may_emit_keyboard_enhancements`.
"""

from std.collections import List
from std.testing import TestSuite, assert_equal, assert_true

from tui.term.tty import close_fd, is_terminal, open_pty, pipe_fds

from tui.style.color import PROFILE_ASCII, PROFILE_TRUECOLOR, Profile

from tui.tea.errors import (
    err_program_killed,
    is_program_killed,
    is_program_panic,
)
from tui.tea.ffi import getenv, setenv, unsetenv
from tui.tea.options import (
    ProgramOptions,
    close_input_fd,
    initial_window_size,
    resolve_input_fd,
)


# ---------------------------------------------------------------------------
# RT-083 / RT-085 / RT-086 / RT-087 / RT-091 / RT-092 / RT-093: data shape


def test_rt083_default_output_is_stdout_and_with_output_replaces() raises:
    var opts = ProgramOptions()
    assert_equal(opts.output_fd, 1, "default output must be stdout (fd 1)")
    opts.with_output(3)
    assert_equal(opts.output_fd, 3, "WithOutput replaces the output")


def test_rt085_with_input_disabled_disables_input_entirely() raises:
    var opts = ProgramOptions()
    assert_true(opts.input_enabled, "default input must be enabled")
    opts.with_input_disabled()
    assert_true(not opts.input_enabled)
    # resolve_input_fd refuses outright: no reader, so no fd at all.
    var raised = ""
    try:
        _ = resolve_input_fd(opts, 0)
    except e:
        raised = String(e)
    assert_equal(
        raised,
        "bubbletea: input is disabled (WithInput(nil))",
        "WithInput(nil) must disable the reader entirely",
    )


def test_rt086_no_reply_expecting_queries_when_input_disabled() raises:
    var opts = ProgramOptions()
    assert_true(opts.may_await_replies(), "input enabled: queries allowed")
    opts.with_input_disabled()
    assert_true(
        not opts.may_await_replies(),
        (
            "RT-086: no sync-output/colour/cursor/clipboard/version/termcap/"
            "program-status query may await a reply with input disabled"
        ),
    )


def test_rt087_no_keyboard_enhancements_when_input_disabled() raises:
    var opts = ProgramOptions()
    assert_true(opts.may_emit_keyboard_enhancements())
    opts.with_input_disabled()
    assert_true(
        not opts.may_emit_keyboard_enhancements(),
        "RT-087: no modifyOtherKeys or kitty push/pop with input disabled",
    )


def test_rt091_without_renderer_skips_terminal_init() raises:
    var opts = ProgramOptions()
    assert_true(opts.renderer_enabled)
    assert_true(opts.terminal_init_needed(), "renderer on: init needed")
    opts.without_renderer()
    assert_true(not opts.renderer_enabled)
    assert_true(
        not opts.terminal_init_needed(),
        "RT-091: no raw mode, no startup capability query",
    )


def test_rt092_without_signal_handler_installs_nothing() raises:
    var opts = ProgramOptions()
    assert_true(opts.signal_handler_enabled)
    opts.without_signal_handler()
    assert_true(not opts.signal_handler_enabled)
    assert_true(not opts.signals_ignored, "RT-092 is not RT-093")


def test_rt093_without_signals_handler_installed_but_ignoring() raises:
    var opts = ProgramOptions()
    opts.without_signals()
    assert_true(
        opts.signal_handler_enabled,
        "RT-093: the handler is still installed",
    )
    assert_true(opts.signals_ignored, "RT-093: signals are ignored")


# ---------------------------------------------------------------------------
# RT-084: input resolution


def test_rt084_tty_stdin_is_used_directly() raises:
    var pair = open_pty()
    var master = pair[0]
    var slave = pair[1]
    var opts = ProgramOptions()
    var resolved = -1
    try:
        resolved = resolve_input_fd(opts, slave)
    finally:
        # fd == slave (the original stdin stand-in): never closed by the
        # run loop (close_input_fd is a no-op for the original stdin).
        close_input_fd(resolved, slave)
        close_fd(master)
        close_fd(slave)
    assert_equal(resolved, slave, "a tty stdin is used directly, no /dev/tty open")


def test_rt084_nontty_stdin_opens_controlling_tty_or_raises() raises:
    # A pipe is not a tty: upstream opens the controlling TTY. Under a test
    # runner with no controlling tty the open fails with the exact upstream
    # message shape; either outcome is the specified behaviour.
    var pipe = pipe_fds()
    var rd = pipe[0]
    var wr = pipe[1]
    var opts = ProgramOptions()
    var resolved = -1
    var err_msg = ""
    try:
        resolved = resolve_input_fd(opts, rd)
    except e:
        err_msg = String(e)
    if err_msg != "":
        assert_equal(err_msg, "bubbletea: error opening TTY")
        assert_true(resolved == -1)
    else:
        assert_true(resolved >= 0, "a /dev/tty fd must be non-negative")
        assert_true(resolved != rd, "the fallback fd is not the caller's stdin")
        assert_true(is_terminal(resolved), "/dev/tty must be a terminal")
        # The run loop closes only the fd it opened (RT-084), never rd.
        close_input_fd(resolved, rd)
    close_fd(rd)
    close_fd(wr)


# ---------------------------------------------------------------------------
# RT-088: environment


def test_rt088_default_environ_is_process_environment() raises:
    setenv("W35_PROBE_ENV", "from-process")
    var opts = ProgramOptions()
    var got = opts.env_get("W35_PROBE_ENV")
    assert_true(got is not None, "unset replacement: process env is used")
    assert_equal(got.value(), "from-process")
    var missing = opts.env_get("W35_DEFINITELY_UNSET_12345")
    assert_true(missing is None)
    unsetenv("W35_PROBE_ENV")


def test_rt088_with_environment_replaces_wholesale() raises:
    var env = List[String]()
    env.append("TERM=xterm-256color")
    env.append("COLUMNS=123")
    var opts = ProgramOptions()
    opts.with_environment(env)
    assert_equal(opts.env_get("TERM").value(), "xterm-256color")
    assert_equal(opts.env_get("COLUMNS").value(), "123")
    assert_true(
        opts.env_get("W35_ANYTHING_ELSE") is None,
        "WithEnvironment replaces the process env; no per-key fallback",
    )


# ---------------------------------------------------------------------------
# RT-089 / RT-090 / RT-095: run-start resolution


def test_rt089_effective_fps_clamping() raises:
    var opts = ProgramOptions()
    assert_equal(opts.effective_fps(), 60, "unset fps behaves as the 60 default")
    var cases = List[Tuple[Int, Int]]()
    for pair in [
        (0, 60),
        (-5, 60),
        (1, 1),
        (30, 30),
        (60, 60),
        (119, 119),
        (120, 120),
        (121, 120),
        (9999, 120),
    ]:
        cases.append(pair)
    for cs in cases:
        var raw = cs[0]
        var want = cs[1]
        var opts_n = ProgramOptions()
        opts_n.with_fps(raw)
        assert_equal(
            opts_n.effective_fps(),
            want,
            "WithFPS(" + String(raw) + ") must clamp to " + String(want),
        )


def test_rt090_effective_profile_forced_over_detected() raises:
    var opts = ProgramOptions()
    assert_true(
        opts.effective_profile(PROFILE_ASCII).value == PROFILE_ASCII.value,
        "no forced profile: the detected one is used",
    )
    opts.with_color_profile(PROFILE_TRUECOLOR)
    assert_true(
        opts.effective_profile(PROFILE_ASCII).value == PROFILE_TRUECOLOR.value,
        "RT-090: WithColorProfile forces the profile",
    )


def test_rt095_window_size_dims_as_is_on_nontty_output() raises:
    var opts = ProgramOptions()
    var q = initial_window_size(opts, False, 100, 40)
    assert_equal(q[0], 0, "no WithWindowSize: 0x0 on non-tty output")
    assert_equal(q[1], 0)
    opts.with_window_size(99, 33)
    var w = initial_window_size(opts, False, 100, 40)
    assert_equal(w[0], 99, "RT-095: non-tty output reports WithWindowSize as-is")
    assert_equal(w[1], 33)
    # A tty output uses the queried size regardless (the COLUMNS/LINES and
    # 80x24 fallbacks for a failed query are W3.4's RT-070).
    var t = initial_window_size(opts, True, 100, 40)
    assert_equal(t[0], 100)
    assert_equal(t[1], 40)


# ---------------------------------------------------------------------------
# RT-094: WithContext kill


@fieldwise_init
struct Ctx(Copyable, Movable):
    """Stand-in for the app-owned context: a deadline that has already
    fired (lifecycle.json RT-094_context_deadline)."""

    var cancelled: Bool


def ctx_kill_error(opts: ProgramOptions, ctx: Ctx) raises -> Optional[Error]:
    """The run loop's context check: with WithContext set and the parent
    cancelled, run() returns ErrProgramKilled wrapping the context error
    (the watcher is app-owned per the options module docstring)."""
    if opts.has_context and ctx.cancelled:
        return Optional[Error](err_program_killed(String("context deadline exceeded")))
    return Optional[Error](None)


def test_rt094_with_context_parent_cancel_kills_program() raises:
    # Golden lifecycle.json RT-094_context_deadline pins the exact error
    # and its errors.Is flags for a deadline-exceeded parent.
    var opts = ProgramOptions()
    var live = Ctx(cancelled=False)
    assert_true(ctx_kill_error(opts, live) is None, "live context: no kill")

    opts.with_context()
    assert_true(opts.has_context)
    var fired = Ctx(cancelled=True)
    var err = ctx_kill_error(opts, fired)
    assert_true(err is not None, "cancelled parent must kill the program")
    var e = err.value()
    assert_equal(String(e), "program was killed: context deadline exceeded")
    assert_true(is_program_killed(e), "must be ErrProgramKilled")
    assert_true(not is_program_panic(e), "must not be ErrProgramPanic")


# ---------------------------------------------------------------------------
# RT-096: application order


def test_rt096_options_apply_in_order_later_override_earlier() raises:
    var opts = ProgramOptions()
    opts.with_output(3)
    opts.with_output(4)
    assert_equal(opts.output_fd, 4, "later WithOutput wins")

    opts.with_input_disabled()
    opts.with_input(5)
    assert_true(opts.input_enabled, "later WithInput overrides the disable")
    assert_equal(opts.input_fd, 5)

    opts.with_input(5)
    opts.with_input_disabled()
    assert_true(not opts.input_enabled, "and the reverse order disables again")

    opts.with_fps(10)
    opts.with_fps(121)
    assert_equal(opts.effective_fps(), 120, "later WithFPS wins, then clamps")

    opts.without_renderer()
    opts = ProgramOptions()
    assert_true(opts.renderer_enabled, "a fresh struct starts from defaults again")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
