"""tui.tea.error: run errors and the run result (02-runtime §2, §4.1/§4.2).

Go reports `Run` failures with sentinel errors combined by wrapping
(`ErrProgramKilled`, `ErrInterrupted`, `ErrProgramPanic`) and tests use
`errors.Is`. The port mirrors that with one `RunError` value carrying the
individual flags plus the exact upstream message string (the
lifecycle.json golden pins the strings byte for byte):

- plain kill (RT-021/RT-026):        "program was killed"
- interrupt (RT-024):                "program was killed: program was interrupted"
- external cancel (RT-025):          "program was killed: context canceled"
- input read error (RT-033):         "program was killed: <read error>"
- nil initial model (RT-001):        "bubbletea: InitialModel cannot be nil"

RT-025 decision (docs/spec-corrections.md): the golden pins that the token's
custom *cause* is NOT wrapped (`is_custom_cause` false, message still
"context canceled"), so `CancelToken` carries no cause at all — a spec
error, follow the golden.

RT-011: `RunResult` carries the final model on every exit path (Go returns
`(model, err)` together), so `run` never raises the model away. The model is
`Optional` because RT-001's nil-model path has nothing to return.
"""

from std.collections import List


@fieldwise_init
struct RunError(Copyable, Movable):
    """A program-run failure: `errors.Is` flags plus the pinned message."""

    var killed: Bool
    var interrupted: Bool
    var panic: Bool
    var context_canceled: Bool
    var message: String

    def is_killed(self) -> Bool:
        return self.killed

    def is_interrupted(self) -> Bool:
        return self.interrupted

    def is_panic(self) -> Bool:
        return self.panic

    def is_context_canceled(self) -> Bool:
        return self.context_canceled

    def to_string(self) -> String:
        return self.message.copy()


def run_error_killed() -> RunError:
    """ErrProgramKilled plain (RT-021, RT-026)."""

    return RunError(
        killed=True,
        interrupted=False,
        panic=False,
        context_canceled=False,
        message="program was killed",
    )


def run_error_interrupted() -> RunError:
    """ErrProgramKilled wrapping ErrInterrupted (RT-024)."""

    return RunError(
        killed=True,
        interrupted=True,
        panic=False,
        context_canceled=False,
        message="program was killed: program was interrupted",
    )


def run_error_context_canceled() -> RunError:
    """ErrProgramKilled wrapping context.Canceled (RT-025).

    The external token's cause is deliberately not wrapped — see the module
    docstring and docs/spec-corrections.md (golden
    lifecycle/lifecycle.json `RT-025_context_cancel_cause`:
    `is_custom_cause` false)."""

    return RunError(
        killed=True,
        interrupted=False,
        panic=False,
        context_canceled=True,
        message="program was killed: context canceled",
    )


def run_error_read_error(read_error: String) -> RunError:
    """ErrProgramKilled wrapping a read-loop error (RT-033)."""

    return RunError(
        killed=True,
        interrupted=False,
        panic=False,
        context_canceled=False,
        message="program was killed: " + read_error,
    )


def run_error_nil_model() -> RunError:
    """RT-001: the golden pins upstream's exact string, `bubbletea:` prefix
    and all (lifecycle/lifecycle.json `RT-001_nil_model`)."""

    return RunError(
        killed=False,
        interrupted=False,
        panic=False,
        context_canceled=False,
        message="bubbletea: InitialModel cannot be nil",
    )


@fieldwise_init
struct RunResult[M: Movable & Deinitable](Movable):
    """What `Program.run` returns (RT-011): the final model — present on
    every path except the nil-model error — plus the optional run error."""

    var model: Optional[Self.M]
    var run_error: Optional[RunError]

    def ok(self) -> Bool:
        return self.run_error is None

    def err(self) -> Optional[RunError]:
        if self.run_error is None:
            return Optional[RunError](None)
        return self.run_error.copy()
