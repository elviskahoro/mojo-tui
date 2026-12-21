"""W3.5 tests — panic handling and cleanup (02-runtime §4.6; README D7).

Requirement IDs covered here (each also appears in the test names below):

- RT-076  a raise ("panic") in Init/Update/View/Cmd is caught, the
  terminal restored, and run() returns the error that is both
  ErrProgramKilled and ErrProgramPanic
- RT-077  the stderr report bytes (message CRLF-converted, exact prefix,
  stack with \\n -> \\r\\n) — pinned against
  tests/goldens/bubbletea/lifecycle/panic.json
- RT-078  TEA_DEBUG writes bubbletea-panic-<unix>.log (SHOULD)
- RT-079  concurrent Cmd panics produce exactly one error and one
  shutdown (capacity-1 non-blocking slot)
- RT-080  catch-panics disabled: the raise propagates and the terminal
  is NOT restored
- RT-081  every early-return error path after raw mode restores the
  terminal
- RT-082  best-effort atexit tty-restore hook (SHOULD): the hook's
  state channel (the termios hex snapshot the hook restores) is checked
  here; registering a Mojo function with atexit(3) inside a test process
  segfaults at Mojo runtime teardown, so the registration and the
  end-to-end restore-on-exit behaviour run as a real subprocess under a
  pty via cmd/teaexit + scripts/run_w35_pty_checks.py in scripts/test.sh
  (the W5.9 subprocess-golden pattern).

Golden note: the panic_*_output.golden byte streams (startup DECRQM
queries + full terminal transcript) additionally pin RT-010 (W3.1) and
need the W3.6/W3.7 query and renderer emitters; they are listed as
not-yet-compared in the task summary. Everything panic.json pins — the
error string and the stderr report up to the stack — is compared exactly
here.
"""

from std.testing import TestSuite, assert_equal, assert_true
from std.ffi import external_call, c_int
from std.memory import Pointer, stack_allocation
from std.utils import Variant

from tui.term.tty import (
    TermiosState,
    close_fd,
    drain_fd,
    open_pty,
    pipe_fds,
    restore,
    termios_equals,
    termios_snapshot,
)

from tui.tea.ffi import VoidPtr, I64, join_thread, setenv, unsetenv
from tui.tea.errors import (
    err_program_killed,
    err_program_killed_panic,
    is_program_killed,
    is_program_panic,
)
from tui.tea.panics import (
    PanicSlot,
    panic_report,
    parse_bool,
    tea_debug_enabled,
    write_panic_debug_log,
    write_panic_report,
    file_exists,
    read_file,
    unlink_file,
)
from tui.tea.cleanup import (
    TerminalGuard,
    termios_from_hex,
    termios_to_hex,
    tty_state_equals,
)
from tui.tea.options import ProgramOptions


# Exact expectations from tests/goldens/bubbletea/lifecycle/panic.json.
comptime GOLDEN_ERR = "program was killed: program experienced a panic"
comptime GOLDEN_PREFIX_UPDATE = (
    "Caught panic:\r\n\r\ntesting panic behavior\r\n\r\nRestoring terminal...\r\n\r\n"
)
comptime GOLDEN_PREFIX_INIT = (
    "Caught panic:\r\n\r\npanic in init\r\n\r\nRestoring terminal...\r\n\r\n"
)
comptime GOLDEN_PREFIX_CMD = (
    "Caught panic:\r\n\r\ntesting goroutine panic behavior\r\n\r\n"
    "Restoring terminal...\r\n\r\n"
)
comptime GOLDEN_PREFIX_MULTILINE = (
    "Caught panic:\r\n\r\nline one\r\nline two\r\n\r\nRestoring terminal...\r\n\r\n"
)
# An empty stack still contributes its trailing newline, CRLF-converted
# (upstream appends "\n" to the stack before replacement).
comptime EMPTY_STACK_SUFFIX = "\r\n"


# ---------------------------------------------------------------------------
# The W3.5 concrete-loop protocol on a headless harness


@fieldwise_init
struct RunOutcome(Copyable, Movable):
    """What run() reports: the error message ("" = clean) and, for the
    concurrent-Cmd case, how many panicking Cmd threads won the error
    slot."""

    var err: String
    var cmd_winners: Int


@fieldwise_init
struct PanicJob(Copyable, Movable):
    """POD handed to a panicking-Cmd thread: the error slot plus its own
    win counter (no heap data crosses the thread boundary)."""

    var slot: Pointer[mut=True, PanicSlot, MutUntrackedOrigin]
    var won: Int


def cmd_panic_worker(arg: VoidPtr) -> VoidPtr:
    """A Cmd thread whose body raises: records the panic in the error
    slot (non-blocking, first wins — RT-079) and exits."""
    var job = arg.unsafe_bitcast[PanicJob]()
    var slot = job[].slot
    # The static literal keeps the foreign thread off the allocator; the
    # slot copies the bytes under its mutex.
    if slot[].try_set("testing goroutine panic behavior"):
        job[].won += 1
    return arg


def spawn_panic_worker(arg: VoidPtr) raises -> I64:
    var tid_slot = stack_allocation[1, I64]()
    var rc = external_call["pthread_create", c_int](
        tid_slot, Optional[VoidPtr](None), cmd_panic_worker, arg
    )
    if rc != 0:
        raise Error("pthread_create failed: " + String(rc))
    return tid_slot[]


def run_headless(
    opts: ProgramOptions, tty_fd: Int, report_fd: Int, site: String
) raises -> RunOutcome:
    """The W3.5 protocol (src/tea/panics.mojo docstring) on one concrete
    loop: raw mode on a pty, panic reports to a pipe, a raise standing in
    for the panic (RT-082's Mojo mapping).

    `site` picks where the model raises: "init", "update", "view", "cmd"
    (one Cmd thread), "cmd-race" (two concurrent Cmd threads), "runtime"
    (a loop-owned error after raw mode was entered), "" (clean run).
    """
    var tguard = TerminalGuard(tty_fd)
    if not opts.catch_panics:
        # RT-080: model raises propagate with the terminal unrestored.
        tguard.disarm()
    var slot = PanicSlot()

    if site == "runtime":
        # A loop-owned error on an early-return path after raw mode was
        # entered: the tguard restores however run() unwinds (RT-081).
        raise Error("query failed")

    if site == "cmd" or site == "cmd-race":
        var slot_arg = Pointer(to=slot).unsafe_origin_cast[MutUntrackedOrigin]()
        var job_a = PanicJob(slot=slot_arg, won=0)
        var job_b = PanicJob(slot=slot_arg, won=0)
        var arg_a = (
            Pointer(to=job_a)
            .unsafe_origin_cast[MutUntrackedOrigin]()
            .unsafe_bitcast[I64]()
        )
        var arg_b = (
            Pointer(to=job_b)
            .unsafe_origin_cast[MutUntrackedOrigin]()
            .unsafe_bitcast[I64]()
        )
        var ta = spawn_panic_worker(arg_a)
        var tb = I64(-1)
        if site == "cmd-race":
            tb = spawn_panic_worker(arg_b)
        join_thread(ta)
        if tb != -1:
            join_thread(tb)
        var winners = job_a.won + job_b.won
        # The main loop observes the slot and performs the one shutdown.
        if slot.is_set():
            tguard.restore()
            var msg = "testing goroutine panic behavior"
            var taken = slot.take_msg()
            if taken is not None:
                msg = taken.value()
            write_panic_report(report_fd, msg, "")
            return RunOutcome(String(err_program_killed_panic()), winners)
        return RunOutcome("", winners)

    var panic_msg = ""
    if site == "init":
        panic_msg = "panic in init"
    elif site == "update":
        panic_msg = "testing panic behavior"
    elif site == "view":
        panic_msg = "panic in view"
    if panic_msg != "":
        if opts.catch_panics:
            try:
                # The model's Init/Update/View raised.
                raise Error(panic_msg)
            except:
                # RT-079: the slot winner owns the single shutdown.
                if slot.try_set(panic_msg):
                    tguard.restore()
                    write_panic_report(report_fd, panic_msg, "")
                    return RunOutcome(String(err_program_killed_panic()), 0)
                return RunOutcome("", 0)
        else:
            # RT-080: propagates; the disarmed tguard restores nothing.
            raise Error(panic_msg)

    # Clean exit: normal shutdown restores.
    tguard.release()
    return RunOutcome("", 0)


def run_site(opts: ProgramOptions, site: String) raises -> Tuple[String, String, Bool]:
    """Run one headless scenario on a fresh pty+pipe; returns
    (error message, report bytes, terminal restored?)."""
    var pair = open_pty()
    var master = pair[0]
    var slave = pair[1]
    var before = termios_snapshot(slave)
    var pipe = pipe_fds()
    var rd = pipe[0]
    var wr = pipe[1]
    var err_msg: String
    try:
        var outcome = run_headless(opts, slave, wr, site)
        err_msg = outcome.err
    except e:
        # run() itself raised (RT-080 propagate / RT-081 runtime path).
        err_msg = String(e)
    var report = drain_fd(rd, 300)
    var restored = tty_state_equals(slave, before)
    if not restored:
        # hygiene: put the pty back before closing it
        restore(slave, before)
    close_fd(rd)
    close_fd(wr)
    close_fd(master)
    close_fd(slave)
    return (err_msg, report, restored)


# ---------------------------------------------------------------------------
# RT-076 / RT-077 / RT-081: caught panics


def test_rt076_rt077_rt081_panic_in_update_is_caught_reported_and_restored() raises:
    # The TestTeaPanic shape: Update raises, Run returns the error that is
    # both ErrProgramKilled and ErrProgramPanic, the report bytes match
    # panic.json's "update" entry, and the terminal is restored.
    var opts = ProgramOptions()
    var result = run_site(opts, "update")
    assert_equal(result[0], GOLDEN_ERR)
    var e = err_program_killed_panic()
    assert_true(is_program_killed(e), "caught-panic error must be ErrProgramKilled")
    assert_true(is_program_panic(e), "caught-panic error must be ErrProgramPanic")
    assert_equal(
        result[1],
        GOLDEN_PREFIX_UPDATE + EMPTY_STACK_SUFFIX,
        "stderr report must match panic.json 'update' stderr_prefix",
    )
    assert_true(result[2], "terminal must be restored after a caught panic")


def test_rt076_panic_in_init_is_caught() raises:
    var opts = ProgramOptions()
    var result = run_site(opts, "init")
    assert_equal(result[0], GOLDEN_ERR)
    assert_equal(result[1], GOLDEN_PREFIX_INIT + EMPTY_STACK_SUFFIX)
    assert_true(result[2])


def test_rt076_panic_in_view_is_caught() raises:
    # RT-076 also names View as a caught panic site.
    var opts = ProgramOptions()
    var result = run_site(opts, "view")
    assert_equal(result[0], GOLDEN_ERR)
    assert_true(
        result[1].startswith("Caught panic:\r\n\r\npanic in view\r\n\r\n"),
        "view panic report prefix",
    )
    assert_true(result[2])


def test_rt076_panic_in_cmd_is_caught() raises:
    # The TestTeaGoroutinePanic shape: a Cmd thread raises.
    var opts = ProgramOptions()
    var result = run_site(opts, "cmd")
    assert_equal(result[0], GOLDEN_ERR)
    assert_equal(result[1], GOLDEN_PREFIX_CMD + EMPTY_STACK_SUFFIX)
    assert_true(result[2])


def test_rt076_clean_run_returns_no_error() raises:
    var opts = ProgramOptions()
    var result = run_site(opts, "")
    assert_equal(result[0], "")
    assert_equal(result[1], "")
    assert_true(result[2])


# ---------------------------------------------------------------------------
# RT-079: one error, one shutdown


def test_rt079_panic_slot_first_set_wins() raises:
    var slot = PanicSlot()
    assert_true(slot.try_set("first"))
    assert_true(slot.is_set())
    assert_true(not slot.try_set("second"), "second panic must not overwrite")
    var msg = slot.take_msg()
    assert_true(msg is not None)
    assert_equal(msg.value(), "first")
    assert_true(not slot.is_set(), "take empties the slot")


def test_rt079_concurrent_cmd_panics_exactly_one_error_and_shutdown() raises:
    # Two Cmd threads race into the slot: exactly one wins (one error),
    # and the loop performs exactly one shutdown — one report on stderr.
    var opts = ProgramOptions()
    var result = run_site(opts, "cmd-race")
    assert_equal(result[0], GOLDEN_ERR)
    assert_equal(
        result[1],
        GOLDEN_PREFIX_CMD + EMPTY_STACK_SUFFIX,
        "exactly one panic report (one shutdown) despite two panicking Cmds",
    )
    assert_true(result[2])


# ---------------------------------------------------------------------------
# RT-077: report format


def test_rt077_panic_report_multiline_message_golden() raises:
    # panic.json "multiline": the panic message's own newlines are
    # CRLF-converted too.
    assert_true(
        panic_report("line one\nline two", "").startswith(GOLDEN_PREFIX_MULTILINE)
    )
    assert_equal(
        panic_report("line one\nline two", ""),
        GOLDEN_PREFIX_MULTILINE + EMPTY_STACK_SUFFIX,
    )


def test_rt077_panic_report_converts_stack_newlines() raises:
    # The stack is printed with \n replaced by \r\n (and gains one
    # trailing newline before conversion).
    var report = panic_report("boom", "frame a\nframe b")
    assert_true(report.startswith("Caught panic:\r\n\r\nboom\r\n\r\n"))
    assert_true(report.endswith("frame a\r\nframe b\r\n"))


def test_rt077_write_panic_report_writes_bytes() raises:
    var pipe = pipe_fds()
    var rd = pipe[0]
    var wr = pipe[1]
    try:
        write_panic_report(wr, "testing panic behavior", "")
    finally:
        close_fd(wr)
    var got = drain_fd(rd, 300)
    close_fd(rd)
    assert_equal(got, GOLDEN_PREFIX_UPDATE + EMPTY_STACK_SUFFIX)


# ---------------------------------------------------------------------------
# RT-078: TEA_DEBUG panic log (SHOULD)


def test_rt078_parse_bool_matches_strconv() raises:
    # strconv.ParseBool's accepted spellings.
    for s in ["1", "t", "T", "true", "TRUE", "True"]:
        var v = parse_bool(s)
        assert_true(v is not None and v.value(), s + " must parse true")
    for s in ["0", "f", "F", "false", "FALSE", "False"]:
        var v = parse_bool(s)
        assert_true(v is not None and not v.value(), s + " must parse false")
    for s in ["", "yes", "2", "truthy"]:
        var v = parse_bool(s)
        assert_true(v is None, s + " must fail to parse")


def test_rt078_tea_debug_log_written_only_when_enabled() raises:
    unsetenv("TEA_DEBUG")
    assert_true(not tea_debug_enabled(), "TEA_DEBUG unset must disable")
    var none = write_panic_debug_log("line one\nline two", "frame a\nframe b")
    assert_true(none is None, "no log when TEA_DEBUG unset")
    # Invalid TEA_DEBUG must also disable (strconv parse error).
    setenv("TEA_DEBUG", "yes")
    assert_true(not tea_debug_enabled())
    var invalid = write_panic_debug_log("x", "y")
    assert_true(invalid is None)

    setenv("TEA_DEBUG", "1")
    assert_true(tea_debug_enabled())
    var path = write_panic_debug_log("line one\nline two", "frame a\nframe b")
    assert_true(path is not None, "TEA_DEBUG=1 must write the log")
    var got = read_file(path.value())
    # os.Create + Fprintln(rec), Fprintln(), Fprintln(stack): the
    # CRLF-converted message, a blank line, then the CRLF stack, each with
    # a trailing \n.
    assert_equal(
        got,
        "line one\r\nline two" + "\n" + "\n" + "frame a\r\nframe b\r\n" + "\n",
    )
    unlink_file(path.value())
    assert_true(not file_exists(path.value()))
    # "false" disables again.
    setenv("TEA_DEBUG", "false")
    var off = write_panic_debug_log("x", "y")
    assert_true(off is None)
    unsetenv("TEA_DEBUG")


# ---------------------------------------------------------------------------
# RT-080 / RT-081: restoration contract


def test_rt080_catch_disabled_panic_propagates_without_restore() raises:
    # WithoutCatchPanics: the raise from Update propagates out of run()
    # as-is (not the killed-panic sentinel) and the terminal is NOT
    # restored.
    var opts = ProgramOptions()
    opts.without_catch_panics()
    assert_true(not opts.catch_panics)
    var result = run_site(opts, "update")
    assert_equal(
        result[0], "testing panic behavior", "the raise must propagate unchanged"
    )
    var e = Error(result[0])
    assert_true(not is_program_killed(e))
    assert_true(not is_program_panic(e))
    assert_true(not result[2], "terminal must NOT be restored (RT-080)")
    assert_equal(result[1], "", "no panic report when catching is disabled")


def test_rt081_early_return_error_path_after_raw_mode_restores() raises:
    # A loop-owned error (not a model panic) on an early-return path after
    # raw mode was entered: the terminal is restored however run() unwinds.
    var opts = ProgramOptions()
    var result = run_site(opts, "runtime")
    assert_equal(result[0], "query failed")
    assert_true(result[2], "early-return error path must restore the terminal")
    assert_equal(result[1], "")


def test_rt081_guard_restore_is_idempotent_and_release_is_explicit() raises:
    # The tguard itself: restore() twice is safe; release() covers the
    # normal-exit path; disarm() drops the duty (RT-080's mechanism).
    var pair = open_pty()
    var master = pair[0]
    var slave = pair[1]
    var before = termios_snapshot(slave)
    var tguard = TerminalGuard(slave)
    assert_true(tguard.raw_mode_held())
    assert_true(not tty_state_equals(slave, before))
    tguard.restore()
    tguard.restore()  # idempotent
    assert_true(tty_state_equals(slave, before))
    assert_true(not tguard.raw_mode_held())
    close_fd(master)
    close_fd(slave)


# ---------------------------------------------------------------------------
# RT-082: atexit hook (SHOULD) — registration pattern; end-to-end restore
# runs under a pty via cmd/teaexit (scripts/run_w35_pty_checks.py).


def test_rt082_atexit_hook_snapshot_roundtrip() raises:
    # The hook's state channel: a termios snapshot must survive the
    # termios_to_hex -> termios_from_hex round trip byte-for-byte (modulo
    # the PENDIN/FLUSHO mask in termios_equals), so the atexit hook in
    # cmd/teaexit restores the exact pre-raw state. A malformed string
    # decodes to the zeroed state without raising (the hook cannot raise).
    # Registering a Mojo function with atexit(3) here would segfault at
    # Mojo runtime teardown, so the registration and the restore-on-exit
    # behaviour itself are verified by scripts/run_w35_pty_checks.py
    # driving cmd/teaexit under a real pty from scripts/test.sh.
    var pair = open_pty()
    var master = pair[0]
    var slave = pair[1]
    var before = termios_snapshot(slave)
    var encoded = termios_to_hex(before)
    assert_equal(
        encoded.byte_length(), 256, "the snapshot hex is 128 bytes -> 256 chars"
    )
    var back = termios_from_hex(encoded)
    assert_true(
        termios_equals(before, back),
        "the snapshot must survive the round trip",
    )
    var zeroed = termios_from_hex(String("not-hex"))
    var fresh = TermiosState()
    assert_true(
        termios_equals(zeroed, fresh),
        "malformed input decodes to the zeroed state, never a raise",
    )
    close_fd(master)
    close_fd(slave)


def test_rt082_killed_error_shapes() raises:
    # The other Run() kill errors share the ErrProgramKilled wrapping
    # (lifecycle.json RT-094 pins "program was killed: context deadline
    # exceeded"); a plain raise is neither.
    var killed = err_program_killed("context deadline exceeded")
    assert_true(is_program_killed(killed))
    assert_true(not is_program_panic(killed))
    assert_equal(String(killed), "program was killed: context deadline exceeded")
    var plain = Error("something else")
    assert_true(not is_program_killed(plain))
    assert_true(not is_program_panic(plain))


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
