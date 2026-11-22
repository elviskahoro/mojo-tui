"""GENERATED FILE — do not edit by hand.

Goldens for the W3.1 tests (task W3.1, 02-runtime 4.1/4.2),
converted from the bubbletea goldens checked in under
tests/goldens/bubbletea/ (see tests/goldens/README.md for
provenance). Regenerate with
    python3 tools/goldens/gen_w31_data.py

Rows consumed: lifecycle/lifecycle.json (RT-001, RT-007 (both
windows), RT-012, RT-013, RT-016, RT-017 (Send/Quit half),
RT-018, RT-019, RT-021/RT-026, RT-022 (both), RT-023, RT-024,
RT-025 (both), RT-027, RT-033) and unit/env_msg.json (RT-015,
whole file). The lifecycle rows for RT-038..RT-041/RT-046 (W3.2),
RT-050's Println half (W3.7), RT-069..RT-095 (W3.4/W3.5) and
RT-106 (W3.4) belong to later tasks and are not converted.
"""

from std.collections import List


@fieldwise_init
struct RunOutcomeError(Copyable, Movable):
    """One lifecycle.json errInfo row."""

    var error: Optional[String]
    var is_killed: Bool
    var is_interrupted: Bool
    var is_panic: Bool
    var is_context_canceled: Bool


@fieldwise_init
struct EnvLookup(Copyable, Movable):
    """One unit/env_msg.json lookup row."""

    var key: String
    var getenv: String
    var lookup_value: String
    var lookup_found: Bool


def _strs(*xs: String) -> List[String]:
    var out = List[String](capacity=len(xs))
    for s in xs:
        out.append(String(s))
    return out^


def w31_nil_model() -> RunOutcomeError:
    """Golden nil_model."""
    var e = Optional[String]("bubbletea: InitialModel cannot be nil")
    return RunOutcomeError(e, False, False, False, False)


def w31_kill_before_run() -> RunOutcomeError:
    """Golden kill_before_run."""
    var e = Optional[String]("program was killed")
    return RunOutcomeError(e, True, False, False, False)


def w31_kill_during_run() -> RunOutcomeError:
    """Golden kill_during_run."""
    var e = Optional[String]("program was killed")
    return RunOutcomeError(e, True, False, False, False)


def w31_quit_cmd() -> RunOutcomeError:
    """Golden quit_cmd."""
    # error: null (run returned no error)
    var e = Optional[String](None)
    return RunOutcomeError(e, False, False, False, False)


def w31_interrupt_cmd() -> RunOutcomeError:
    """Golden interrupt_cmd."""
    var e = Optional[String]("program was killed: program was interrupted")
    return RunOutcomeError(e, True, True, False, False)


def w31_context_cancel() -> RunOutcomeError:
    """Golden context_cancel."""
    var e = Optional[String]("program was killed: context canceled")
    return RunOutcomeError(e, True, False, False, True)


def w31_context_cancel_cause() -> RunOutcomeError:
    """Golden context_cancel_cause."""
    # is_custom_cause: false (golden); the port models no cause.
    var e = Optional[String]("program was killed: context canceled")
    return RunOutcomeError(e, True, False, False, True)


def w31_context_implode() -> RunOutcomeError:
    """Golden context_implode."""
    var e = Optional[String]("program was killed: context canceled")
    return RunOutcomeError(e, True, False, False, True)


def w31_read_error() -> RunOutcomeError:
    """Golden read_error."""
    var e = Optional[String]("program was killed: read boom")
    return RunOutcomeError(e, True, False, False, False)


def w31_wait_kill_false() -> RunOutcomeError:
    """Golden wait_kill_false."""
    # error: null (run returned no error)
    var e = Optional[String](None)
    return RunOutcomeError(e, False, False, False, False)


def w31_wait_kill_true() -> RunOutcomeError:
    """Golden wait_kill_true."""
    var e = Optional[String]("program was killed")
    return RunOutcomeError(e, True, False, False, False)


def w31_run_twice_tags() -> List[String]:
    """Golden RT-012_run_twice update_tags (both errors null)."""
    return _strs("done", "done")


def w31_startup_msgs_0_0() -> List[String]:
    """Golden RT-007_startup_msgs_window_0x0 msgs_sorted."""
    return _strs(
        "ColorProfileMsg ANSI",
        'EnvMsg ["TERM=dumb" "COLUMNS=132" "LINES=50"] TERM="dumb"',
        "WindowSizeMsg 0x0",
    )


def w31_startup_msgs_100_40() -> List[String]:
    """Golden RT-007_startup_msgs_window_100x40 msgs_sorted."""
    return _strs(
        "ColorProfileMsg ANSI",
        'EnvMsg ["TERM=dumb" "COLUMNS=132" "LINES=50"] TERM="dumb"',
        "WindowSizeMsg 100x40",
    )


def w31_send_before_run_tags() -> List[String]:
    """Golden RT-016_send_before_run update_tags."""
    return _strs("before-run", "done")


def w31_send_after_exit_tags() -> List[String]:
    """Golden RT-017_RT-050 update_tags: [] — nothing delivered."""
    return _strs()


def w31_quit_before_run_tags() -> List[String]:
    """Golden RT-018_quit_before_run_preserves_messages update_tags."""
    return _strs("first", "second", "done")


def w31_env_msg_environ() -> List[String]:
    """Golden unit/env_msg.json environ."""
    return _strs(
        "TERM=xterm-256color",
        "EMPTY=",
        "DUP=first",
        "DUP=second",
        "EQ=a=b",
        "NOEQUALS",
        "lower=1",
    )


def w31_env_msg_lookups() -> List[EnvLookup]:
    """Golden unit/env_msg.json lookups (whole table)."""
    var out = List[EnvLookup](capacity=9)
    out.append(
        EnvLookup(
            key="TERM",
            getenv="xterm-256color",
            lookup_value="xterm-256color",
            lookup_found=True,
        )
    )
    out.append(
        EnvLookup(
            key="EMPTY",
            getenv="",
            lookup_value="",
            lookup_found=True,
        )
    )
    out.append(
        EnvLookup(
            key="DUP",
            getenv="second",
            lookup_value="second",
            lookup_found=True,
        )
    )
    out.append(
        EnvLookup(
            key="EQ",
            getenv="a=b",
            lookup_value="a=b",
            lookup_found=True,
        )
    )
    out.append(
        EnvLookup(
            key="NOEQUALS",
            getenv="",
            lookup_value="",
            lookup_found=False,
        )
    )
    out.append(
        EnvLookup(
            key="MISSING",
            getenv="",
            lookup_value="",
            lookup_found=False,
        )
    )
    out.append(
        EnvLookup(
            key="lower",
            getenv="1",
            lookup_value="1",
            lookup_found=True,
        )
    )
    out.append(
        EnvLookup(
            key="LOWER",
            getenv="",
            lookup_value="",
            lookup_found=False,
        )
    )
    out.append(
        EnvLookup(
            key="",
            getenv="",
            lookup_value="",
            lookup_found=False,
        )
    )
    return out^


def w31_is_custom_cause() -> Bool:
    """Golden RT-025_context_cancel_cause is_custom_cause: false."""
    return False
