"""tui.tea.errors: the Run() error sentinels (02-runtime §4.6; task W3.5).

Upstream (bubbletea v2 @ 6b30ecf) returns sentinel-wrapped errors from
`Program.Run`:

- `ErrProgramKilled = errors.New("program was killed")`
- `ErrProgramPanic = errors.New("program experienced a panic")`
- a caught panic returns `fmt.Errorf("%w: %w", ErrProgramKilled,
  ErrProgramPanic)`, whose message is exactly
  `"program was killed: program experienced a panic"`
  (goldens/bubbletea/lifecycle/panic.json).
- a context kill returns `fmt.Errorf("%w: %w", ErrProgramKilled,
  ctx.Err())`, e.g. `"program was killed: context deadline exceeded"`
  (lifecycle.json RT-094_context_deadline).

Mojo 1.2 has one error type — `Error`, a message — with no wrapping or
identity, so `errors.Is` cannot exist. The port maps error identity onto
canonical message shapes produced only by the constructors below, plus
predicates that recognise those shapes; that is the whole `errors.Is`
surface the runtime needs (RT-076: the caught-panic error "is" both
ErrProgramKilled and ErrProgramPanic).
"""

comptime ERR_PROGRAM_KILLED_MSG = "program was killed"
comptime ERR_PROGRAM_PANIC_MSG = "program experienced a panic"


def err_program_killed(detail: String) -> Error:
    """`fmt.Errorf("%w: %w", ErrProgramKilled, detail)`.

    The Run() error for every killed program (panic, Kill, context cancel);
    `detail` carries the cause, e.g. "program experienced a panic" or
    "context deadline exceeded".
    """
    return Error(ERR_PROGRAM_KILLED_MSG + ": " + detail)


def err_program_killed_panic() -> Error:
    """The caught-panic Run() error (RT-076): both ErrProgramKilled and
    ErrProgramPanic, message-pinned by lifecycle/panic.json."""
    return err_program_killed(ERR_PROGRAM_PANIC_MSG)


def error_message(e: Error) -> String:
    """The error's message (the Mojo stand-in for `err.Error()`)."""
    return String(e)


def is_program_killed(e: Error) -> Bool:
    """`errors.Is(err, ErrProgramKilled)`: the message is exactly the
    sentinel or one of its `"%w: ..."` wrappings."""
    var msg = String(e)
    if msg == ERR_PROGRAM_KILLED_MSG:
        return True
    return msg.startswith(ERR_PROGRAM_KILLED_MSG + ": ")


def is_program_panic(e: Error) -> Bool:
    """`errors.Is(err, ErrProgramPanic)`: the message is exactly the
    sentinel or the ErrProgramKilled wrapping of it (RT-076)."""
    var msg = String(e)
    if msg == ERR_PROGRAM_PANIC_MSG:
        return True
    return msg == ERR_PROGRAM_KILLED_MSG + ": " + ERR_PROGRAM_PANIC_MSG
