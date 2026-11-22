# 02 Runtime: Bubble Tea program loop (prefix RT-)

> **Owner decisions (README.md D1-D16) override this file where they conflict.** In particular:
> threads mirror Go's goroutines (D4), upstream bugs are fixed with no `.upstream.golden` files
> kept (D6), and everything here is in v0 except Windows (D9, D10).

Upstream: charmbracelet/bubbletea v2 @ `6b30ecf3280d88d949dcc916bb91fc5e9d56f667`.
Builds on [00-terminal.md](00-terminal.md) (Ultraviolet, prefix TERM-): raw mode, input decoding, cell buffer,
`TerminalRenderer` diffing, sync output, cursor and mode sequences live there and are referenced, not restated.

## 1. Scope & upstream summary

Bubble Tea is an Elm-architecture runtime: a `Program` owns one `Model`, feeds it messages (`Msg`) from the
terminal, signals, timers, and side-effecting commands (`Cmd`), and renders the declarative `View` the model returns
after every `Update`. In v2:

- Input decoding, event types, cancelable reader, TTY opening and the screen diff renderer come from Ultraviolet
  (`uv.Event`, `uv.NewTerminalReader`, `uv.NewTerminalRenderer`, `uv.OpenTTY`). Bubble Tea mostly re-exports types
  (`KeyPressMsg = uv.KeyPressEvent` converted, `Msg = uv.Event`) [tea.go#L50](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L50) [input.go#L8](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/input.go#L8).
- Color profile detection uses `charmbracelet/colorprofile`; escape sequences come from `charmbracelet/x/ansi`;
  raw mode from `charmbracelet/x/term`.
- The *view is declarative*: terminal modes (alt screen, mouse, focus, bracketed paste, keyboard enhancements,
  cursor, window title, colors, progress bar) are fields of `View`, and the renderer diffs successive views and emits
  only mode transitions [tea.go#L84](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L84). v1 commands like `EnterAltScreen` are gone (see UPGRADE_GUIDE_V2.md).
- The "cursed renderer" (`cursed_renderer.go`) wraps `uv.TerminalRenderer`; it is FPS-ticked (default 60, max 120)
  and parks when idle [renderer.go#L10](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/renderer.go#L10) [tea.go#L1520](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L1520).
- teatest (`github.com/charmbracelet/x/exp/teatest`) is **not** in this repo; it is only referenced in a disabled,
  commented-out example test [examples/simple/main_test.go#L14](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/examples/simple/main_test.go#L14). Upstream's own tests use in-memory input/output
  plus `x/exp/golden` golden files [go.mod#L11](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/go.mod#L11).

Layering for the Mojo port: `terminal` (00) -> `style` (01, Lip Gloss) -> `runtime` (this file) -> `components` (03+).
The runtime depends on terminal for input events and screen rendering, and on style only for `Color`.

## 2. Concepts & key types (Go -> Mojo)

| Go | Role | Proposed Mojo |
|---|---|---|
| `type Msg = uv.Event` (`any`) | message | `Msg = Variant[SystemMsg, AppMsg]` where `AppMsg` is a user type parameter; see 3.1 |
| `Model` interface `Init() Cmd; Update(Msg) (Model, Cmd); View() View` [tea.go#L53](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L53) | app | `trait Model` with `fn init(mut self) -> Cmd`, `fn update(mut self, msg: Msg[A]) -> Cmd`, `fn view(self) -> View` (mutate in place instead of returning a new model) |
| `Cmd func() Msg` [tea.go#L412](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L412) | async effect | `Cmd[A]` = owned closure `fn() escaping -> Optional[Msg[A]]` plus tagged variants for built-ins (`Batch`, `Sequence`, `Tick`, `Every`, `Quit`, `Exec`) so the runtime can inspect them without calling |
| `BatchMsg []Cmd`, `sequenceMsg` [commands.go#L21](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/commands.go#L21) | combinators | `CmdKind.BATCH(List[Cmd])`, `CmdKind.SEQUENCE(List[Cmd])` |
| `View` struct [tea.go#L84](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L84) | declarative frame | `struct View` with same fields; `Optional[Cursor]`, `Optional[Color]`, `Optional[ProgressBar]`, `Optional[ProgramStatus]`, `on_mouse: Optional[MouseHandler]` |
| `Cursor{Position; Color; Shape; Blink}` [tea.go#L379](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L379) | text cursor | `struct Cursor` (x, y, color, shape, blink) |
| `ProgramOption func(*Program)` [options.go#L17](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/options.go#L17) | functional options | `struct ProgramOptions` with builder methods (`.with_fps(30)`) passed to `Program.__init__` |
| `Program` [tea.go#L448](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L448) | runtime | `struct Program[M: Model]` |
| goroutines + `chan Msg` | concurrency | threads mirroring goroutines (README D4): message-loop thread, input thread, signal thread, renderer ticker, one thread per running Cmd; thread-safe `MsgQueue`; see 3.4 |
| `context.Context` | cancellation | `CancelToken` (atomic flag + waker), optional parent token |
| `renderer` interface [renderer.go#L18](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/renderer.go#L18) | renderer | `trait Renderer` with `CursedRenderer`, `NilRenderer` |
| `ExecCommand` interface [exec.go#L60](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/exec.go#L60) | subprocess | `trait ExecCommand` (`run`, `set_stdin/out/err`) |
| errors `ErrProgramPanic`, `ErrProgramKilled`, `ErrInterrupted` [tea.go#L39](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L39) | errors | `struct RunError` with `kind: {KILLED, PANIC, INTERRUPTED, IO}` and `cause: Optional[Error]`; `is_killed()`, `is_panic()` mimic `errors.Is` wrapping |

Re-exported message types (converted from TERM- events at the boundary [input.go#L8](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/input.go#L8)): `KeyPressMsg`,
`KeyReleaseMsg` (+ `KeyMsg` interface [key.go#L259](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/key.go#L259)), `MouseClickMsg/ReleaseMsg/WheelMsg/MotionMsg` (+ `MouseMsg`
interface [mouse.go#L46](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/mouse.go#L46)), `PasteMsg/PasteStartMsg/PasteEndMsg`, `FocusMsg/BlurMsg`, `WindowSizeMsg`,
`ClipboardMsg`, `ForegroundColorMsg/BackgroundColorMsg/CursorColorMsg`, `CursorPositionMsg`, `CapabilityMsg`,
`TerminalVersionMsg`, `KeyboardEnhancementsMsg`, `ModeReportMsg`, `ProgramStatusSupportMsg`, `ColorProfileMsg`,
`EnvMsg`, plus lifecycle `QuitMsg`, `InterruptMsg`, `SuspendMsg`, `ResumeMsg`.

## 3. Mojo API sketch

> **Updated by spike W0.2** (decision doc:
> `docs/decisions/w0-2-commands-callbacks-threads.md` in this repo).
> The sketch below reflects Mojo 1.2.0 as measured: `alias` is `comptime`,
> `fn` is gone, `Variant` lives in `std.utils` with `isa`/`unwrap`
> dispatch (no `match` alternation), commands are data (README D2
> confirmed), payloads stay POD, and the threading layer is raw pthreads
> via `std.ffi.external_call` (README D4 confirmed; see §3.4 for the
> consumer-reduction forced by toolchain bugs).

### 3.1 Messages without `any`

Go uses `any` and type switches. Mojo has no open sum. Per decision D1 the
program is generic over the closed union below. Dispatch is `is_*` checks
plus consuming `take_*` accessors (spike-verified shape; `case TypeMsg(x):`
does not parse against a Variant subject):

```mojo
from std.utils import Variant

@fieldwise_init
struct KeyMsg(Copyable, Movable):
    var key_code: Int          # POD payloads only during the spike (see 3.1a)

@fieldwise_init
struct WindowSizeMsg(Copyable, Movable):
    var width: Int
    var height: Int

@fieldwise_init
struct TickMsg(Copyable, Movable):
    var at_ns: Int

@fieldwise_init
struct QuitMsg(Copyable, Movable):
    var code: Int

comptime SystemMsg = Variant[KeyMsg, WindowSizeMsg, TickMsg, QuitMsg]

@fieldwise_init
struct Msg[A: Copyable & Deinitable](Copyable, Movable):
    var _v: Variant[SystemMsg, Self.A]
    def __init__(out self, var m: SystemMsg): ...
    def __init__(out self, var a: Self.A): ...
    @staticmethod
    def key(key_code: Int) -> Msg[Self.A]: ...      # also window/tick/quit/app
    def is_key(self) -> Bool: ...                   # borrowing checks
    def take_system(deinit self) -> SystemMsg: ...  # consuming accessors
    def take_key(deinit self) raises -> KeyMsg: ...
```

Components (Bubbles) nest their message unions inside the app's `A`
(Elm-style), unchanged from the original sketch; proven by W0.2 tests.

**3.1a Payload rule (spike finding).** A message whose fields own heap
data (e.g. `String`) is silently corrupted when it crosses a generic
instantiation boundary between modules: metadata (length) survives, the
data pointer is garbage, reads SIGBUS. Until fixed upstream, message
payloads MUST be POD (the wave-1 key type is an enum; paste/clipboard
payloads need a POD repr or an upstream fix).

### 3.2 Model, Cmd, View

The `Model` contract uses the associated-type pattern (traits cannot take
parameters in Mojo 1.2; trait methods require default bodies), but
cross-module trait dispatch through a generic function crashes today, so
applications pass behaviour as callable parameters (conventions are
expressible in callable trait constraints):

```mojo
trait Model:
    comptime Message: Copyable & Deinitable
    def update(mut self, var msg: Msg[Self.Message]) raises -> Cmd[Self.Message]:
        return Cmd[Self.Message].none()
    def view(self) -> String:
        return ""
    def should_quit(self) -> Bool:
        return False

# application side (works cross-module today):
def my_update(mut model: MyModel, var msg: Msg[MyMsg]) raises -> Cmd[MyMsg]: ...
def my_view(model: MyModel) raises -> String: ...
def my_should_quit(model: MyModel) raises -> Bool: ...
```

Commands are data (README D2 confirmed; closures capture by reference only
and cannot escape, callable trait types are constraints rather than
storable fields):

```mojo
@fieldwise_init
struct Cmd[A: Copyable & Deinitable](Copyable, Movable):
    var _v: Variant[
        NoCmd, EmitCmd[Self.A], TickCmd, QuitCmd,
        BatchCmd[Self.A], SequenceCmd[Self.A],
    ]
    @staticmethod
    def none() -> Cmd[Self.A]: ...               # @staticmethod works on generics
    @staticmethod
    def emit(var msg: Msg[Self.A]) -> Cmd[Self.A]: ...
    @staticmethod
    def tick(delay_s: Float64) -> Cmd[Self.A]: ...
    @staticmethod
    def quit(code: Int = 0) -> Cmd[Self.A]: ...
    @staticmethod
    def batch(var items: List[...leaf...]) -> Cmd[Self.A]: ...  # see note
    def is_emit(self) -> Bool: ...   # inspect without running (03 §3.2)
    def take_emit(deinit self) raises -> EmitCmd[Self.A]: ...
```

Note: `batch`/`sequence` hold lists of **leaf** commands — a variant
member holding `List[Cmd[A]]` is mutually recursive and `Deinitable`
cannot be proven for the field. Nested batches need heap boxing in wave 3.
`every(d, f)` and app-typed ticks take the app message as data
(`EmitCmd`) rather than a closure argument, per D2.

### 3.3 Program and options

Unchanged in intent (RT-011's "return the final model, never raise it
away" stands). **Updated by W3.1** (decision doc:
`docs/decisions/w3-1-program-lifecycle.md`): `Program[A]`
(src/tea/program.mojo) re-centralises the loop *now*, working around the
still-unfixed toolchain bugs rather than waiting for them — model
behaviour passes as callable parameters (`run(model, init, update, view)`
and `run_with_filter(...)`), the control state lives in a raw-word
control block behind a pthread mutex (foreign threads never read Mojo
struct fields), and the input reader is a poll(2)-based scripted thread
that touches only raw words. The W0.2 examples remain as spike history.

### 3.4 Concurrency

Confirmed on raw pthreads via `std.ffi.external_call` (the stdlib ships no
Thread/Mutex/CondVar):

- **Main thread**: the only queue consumer and the only thread that
  touches the model — pops with `pop_wait(timeout)`, runs update, executes
  returned data-commands.
- **Input thread** and **ticker thread**: producer threads posting into
  the shared queue. They receive the queue pointer directly as their
  pthread argument (foreign threads misread struct fields; entries must be
  directly named functions at the spawn site).
- **Command workers**: intended as consumers of a command queue (D4 as
  sketched); blocked on this toolchain — foreign threads cannot reliably
  pop (the pop path aborts under contention) — so command execution runs
  in the main loop during the spike. Revisit once upstream fixes
  foreign-thread struct access, or shim the queues in C.
- **The queue** is a bounded ring buffer with preallocated slots (the
  sketch's bounded MPSC is required, not optional): `Deque.popleft`
  SIGBUSes from foreign threads, so no push or pop path may allocate or
  free. Push to a full queue drops and reports; `close()` wakes all
  consumers and pending messages still drain.
- Timers: `tick`/`every` become data commands; the spike approximates the
  timer with a sleeping producer thread and leaves the timer wheel to
  wave 3 (W3.2).

## 4. Requirements

### 4.1 Model lifecycle and event loop
- RT-001 MUST: `run()` on a program with no model fails with an error ("InitialModel cannot be nil") without touching the terminal. [tea.go#L1041](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L1041)
- RT-002 MUST: Call `init()` exactly once per run, after terminal setup, input reader and renderer start, and dispatch its Cmd (if any) asynchronously. [tea.go#L1211](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L1211)
- RT-003 MUST: Render the initial view once immediately after `init()` and before processing any message. [tea.go#L1227](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L1227)
- RT-004 MUST: For each message: translate (TERM- event -> Msg), drop implausible WindowSizeMsg, apply filter, handle internal message, call `update`, enqueue returned Cmd, then call `view` and hand it to the renderer. [tea.go#L785](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L785)
- RT-005 MUST: Call `view()` after every `update()` (including for messages the runtime also handled internally, e.g. WindowSizeMsg). [tea.go#L918](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L918)
- RT-006 MUST: Deliver internal/system messages (WindowSizeMsg, ColorProfileMsg, KeyPressMsg, etc.) to `update` after runtime handling; only QuitMsg, InterruptMsg, BatchMsg and sequenceMsg are consumed without reaching `update`. [tea.go#L800](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L800)
- RT-007 MUST: At startup send, asynchronously, `ColorProfileMsg`, then the initial `WindowSizeMsg`, then `EnvMsg` (ordering among these not guaranteed: each is an independent send). [tea.go#L1181](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L1181)
- RT-008 MUST: Process messages strictly one at a time; `update` and `view` are never called concurrently. [tea.go#L774](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L774)
- RT-009 MUST: On graceful quit (QuitMsg), render the final model one more time before restoring the terminal. [tea.go#L1264](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L1264)
- RT-010 MUST: On kill/interrupt/error/panic, skip the final render. [tea.go#L1245](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L1245)
- RT-011 MUST: Return the final model from `run()` in all exit paths including errors (Go returns model with err). [tea.go#L1268](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L1268)
- RT-012 MUST: A Program may be run again after a previous run returned; the second run gets a fresh cancel token, error slot and shutdown-once, and delivers messages to `update` again. [tea.go#L1073](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L1073)
- RT-013 MUST: A `kill()` issued before the first `run()` is honored (the token created at construction is not replaced on the first run). [tea.go#L1067](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L1067)
- RT-014 SHOULD: Hold an init lock during `run()` setup so `kill()` concurrent with startup waits and does not race on renderer/reader fields. [tea.go#L1050](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L1050)
- RT-015 MUST: `EnvMsg` exposes `getenv(key)` and `lookup_env(key) -> (value, found)` over the program's environment. [environ.go#L24](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/environ.go#L24)

### 4.2 Send / Quit / Kill / Wait
- RT-016 MUST: `send(msg)` before `run()` blocks until the loop receives it (message is not discarded). [tea.go#L1280](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L1280)
- RT-017 MUST: `send(msg)` after the program has finished is a no-op and never blocks. [tea.go#L1281](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L1281)
- RT-018 MUST: `quit()` on a program that was never started is a no-op: it neither cancels nor queues a quit that would stop a later run. [tea.go#L1294](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L1294)
- RT-019 MUST: `quit()` during initialization makes `run()` return without error. (test TestProgramQuitDuringInitialization) [quit_lifecycle_test.go#L100](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/quit_lifecycle_test.go#L100)
- RT-020 MUST: `quit()` sends QuitMsg through the normal path so the filter can veto it. [quit_lifecycle_test.go#L142](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/quit_lifecycle_test.go#L142)
- RT-021 MUST: `kill()` stops immediately, skips final render, restores terminal, and `run()` returns ErrProgramKilled. [tea.go#L1308](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L1308)
- RT-022 MUST: `wait()` blocks until `run()` has fully shut down; usable from another thread with Quit or Kill. [tea.go#L1318](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L1318)
- RT-023 MUST: QuitMsg from `update`'s Cmd ends the loop with no error. [tea.go#L800](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L800)
- RT-024 MUST: InterruptMsg ends the loop and `run()` returns an error that is both ErrProgramKilled and ErrInterrupted. [tea.go#L803](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L803)
- RT-025 MUST: Cancelling the external cancel token makes `run()` return an error that is ErrProgramKilled and wraps the token's cause. [tea.go#L1252](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L1252)
- RT-026 MUST: Internal cancellation (kill) returns plain ErrProgramKilled without exposing internal context errors. [tea.go#L1256](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L1256)
- RT-027 MUST: An Update that cancels the external token and then blocks briefly must not deadlock shutdown (TestTeaContextImplodeDeadlock). [tea_test.go#L389](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea_test.go#L389)
- RT-028 MUST: Cancelling while a Batch of long-running Cmds is in flight must not deadlock (TestTeaContextBatchDeadlock). [tea_test.go#L416](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea_test.go#L416)
- RT-029 MUST: Shutdown does not wait for in-flight Cmds to finish (they are leaked until they return; their results are dropped via the no-op Send). [tea.go#L748](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L748)
- RT-030 MUST: Shutdown is idempotent (once-guarded) across kill, panic recovery and normal exit. [tea.go#L1367](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L1367)
- RT-031 MUST: Shutdown order: cancel token, wait for handler threads (signals, resize, command dispatcher, init sender), cancel input reader (wait for read loop up to 500 ms unless killed), stop renderer (final flush unless killed), restore terminal. [tea.go#L1367](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L1367)
- RT-032 MUST: Waiting for the input read loop times out after 500 ms. [tty.go#L113](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tty.go#L113)
- RT-033 MUST: A read-loop error (other than cancellation) terminates the program with that error wrapped in ErrProgramKilled. [tty.go#L99](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tty.go#L99)

### 4.3 Commands
- RT-034 MUST: A nil/none Cmd is a no-op and is skipped everywhere (dispatcher, Batch, Sequence). [tea.go#L741](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L741)
- RT-035 MUST: Each Cmd runs off the event-loop thread; its returned message is sent via `send`. [tea.go#L751](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L751)
- RT-036 MUST: `batch()` drops nil cmds; returns none for 0 valid cmds, the cmd itself for 1, a BatchMsg-producing cmd otherwise. [commands.go#L36](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/commands.go#L36)
- RT-037 MUST: `sequence()` applies the same compaction as batch. [commands.go#L25](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/commands.go#L25)
- RT-038 MUST: Batch children run concurrently with no ordering guarantee; the batch completes when all children return. [tea.go#L966](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L966)
- RT-039 MUST: Sequence children run in order, each awaited before the next; their messages are sent in order. [tea.go#L940](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L940)
- RT-040 MUST: A Sequence child returning a Batch executes that batch to completion (inline) before the next sequence child. [tea.go#L956](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L956)
- RT-041 MUST: Nested sequences and batches inside batches are flattened recursively rather than delivered to `update`. [tea.go#L993](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L993)
- RT-042 MUST: BatchMsg/sequenceMsg arriving in the loop are executed on a background worker and not passed to `update`. [tea.go#L879](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L879)
- RT-043 MUST: `tick(d, f)` fires once, d after the Cmd was *created* (timer starts at construction, not when executed), then calls f(time). [commands.go#L154](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/commands.go#L154)
- RT-044 MUST: `every(d, f)` fires once at the next wall-clock multiple of d (`now.truncate(d) + d`). [commands.go#L102](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/commands.go#L102)
- RT-045 MUST: Neither tick nor every repeats; repetition is by returning a new tick from `update`. [commands.go#L94](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/commands.go#L94)
- RT-046 MUST: Tick/Every Cmds must deliver the message even when called once; TestTick/TestEvery assert the returned msg type. [commands_test.go#L8](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/commands_test.go#L8)
- RT-047 MUST: `request_window_size()` makes the runtime re-query the output tty size and send WindowSizeMsg; no-op when output is not a tty. [tty.go#L163](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tty.go#L163)
- RT-048 MUST: `println`/`printf` Cmds and `Program.println` insert a line above the inline UI that persists across renders. [renderer.go#L79](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/renderer.go#L79)
- RT-049 MUST: Printing is a no-op in alt-screen mode (inferred from doc; verify in renderer). [tea.go#L1494](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L1494)
- RT-050 MUST: `Program.println` after exit is a no-op and does not block. [tea_test.go#L588](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea_test.go#L588)
- RT-051 MUST: `raw(x)` Cmd writes the given string verbatim to output via the output buffer on the next frame. [raw.go#L33](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/raw.go#L33)
- RT-052 MUST: `clear_screen()` moves to home, erases, and forces a full redraw on next flush. [cursed_renderer.go#L705](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/cursed_renderer.go#L705)

### 4.4 Exec, suspend, resume
- RT-053 MUST: `exec(cmd, cb)` runs a subprocess blocking the event loop: blank the view (content and cursor, keep mode flags), release terminal, attach program input/output and process stderr, run, restore terminal, then send `cb(err)` if cb is set. [exec.go#L102](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/exec.go#L102)
- RT-054 MUST: If releasing the terminal fails, abort exec and send `cb(err)`. [exec.go#L111](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/exec.go#L111)
- RT-055 MUST: If the subprocess fails, still try to restore the terminal and send `cb(run_err)`. [exec.go#L125](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/exec.go#L125)
- RT-056 MUST: The last view must not leak to stdout during exec, including in alt-screen mode (TestExecProcessDoesNotLeakViewOutput, TestExecProcessAltscreenNoLeak). [exec_test.go#L194](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/exec_test.go#L194)
- RT-057 MUST: exec with input disabled works and ReleaseTerminal does not wait on a reader that does not exist. [exec_test.go#L123](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/exec_test.go#L123)
- RT-058 MUST: `release_terminal()` sets ignore-signals, cancels input and waits for read loop, stops renderer with final flush, restores tty state. [tea.go#L1449](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L1449)
- RT-059 MUST: `restore_terminal()` clears ignore-signals, re-enters raw mode, restarts input reader and renderer (re-emitting all modes of the last view), re-checks size asynchronously, flushes queued output. [tea.go#L1469](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L1469)
- RT-060 MUST: Release/restore must close the old cancel reader (no fd leak) (TestReleaseRestoreTerminalClosesCancelReader). [tty_linux_test.go#L50](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tty_linux_test.go#L50)
- RT-061 MUST: SuspendMsg on Unix: release terminal with renderer reset, send SIGTSTP to the process group, block until SIGCONT, restore terminal, then send ResumeMsg. [tty.go#L13](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tty.go#L13)
- RT-062 MUST: SuspendMsg is ignored on platforms without suspend (Windows). [tea.go#L807](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L807)
- RT-063 MUST: After restore the renderer redraws from scratch (start() re-emits alt screen, cursor, colors, bracketed paste, focus, mouse, title, progress bar, status, keyboard flags from lastView). [cursed_renderer.go#L101](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/cursed_renderer.go#L101)

### 4.5 Signals, resize, window size
- RT-064 MUST: Unless the signal handler is disabled, SIGINT -> InterruptMsg and SIGTERM -> QuitMsg (one message, then the handler exits). [tea.go#L686](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L686)
- RT-065 MUST: While ignore-signals is set (WithoutSignals, or during release), received signals are dropped. [tea.go#L696](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L696)
- RT-066 MUST: The signal handler returns promptly on cancellation even when blocked on sending (TestHandleSignalsReturnsAfterContextCancelDuringPendingSend). [signals_test.go#L18](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/signals_test.go#L18)
- RT-067 MUST: In raw mode ctrl+c arrives as a KeyPressMsg ("ctrl+c"), not as a signal; the app decides to quit. [tea.go#L676](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L676)
- RT-068 MUST: On Unix, SIGWINCH triggers a size re-query and WindowSizeMsg when output is a tty; no resize listener otherwise and on Windows (UV supplies resize events there). [signals_unix.go#L9](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/signals_unix.go#L9)
- RT-069 MUST: Initial size: query output tty; if output is not a tty use WithWindowSize values (default 0x0). [tea.go#L1133](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L1133)
- RT-070 MUST: Non-positive queried width/height falls back to $COLUMNS/$LINES (from program environ) if a positive integer, else 80x24 (TestFallbackDimensions). [tty.go#L125](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tty.go#L125)
- RT-071 MUST: Failure to query initial size aborts `run()` with an error after restoring the terminal. [tea.go#L1137](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L1137)
- RT-072 MUST: WindowSizeMsg with negative dims, any dim > 4096, or w*h > 1<<20 is dropped before filter and update (TestIsPlausibleWindowSize). [screen.go#L73](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/screen.go#L73)
- RT-073 MUST: Non-tty output reports the WithWindowSize dims as-is (TestProgramNonTTYDimensions). [tty_test.go#L125](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tty_test.go#L125)
- RT-074 MUST: WindowSizeMsg resizes the renderer (erase + mark view stale) before `update` sees it. [tea.go#L888](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L888)
- RT-075 MUST: After resize the renderer must not draw the stale pre-resize view; it waits for the next `render(view)` (TestCursedRenderer_resizeStaleFrame). [cursed_renderer.go#L700](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/cursed_renderer.go#L700)

### 4.6 Panics and cleanup
- RT-076 MUST: By default a panic/raise in Update, View, Init or any Cmd is caught; the terminal is restored; `run()` returns an error that is both ErrProgramKilled and ErrProgramPanic (TestTeaPanic, TestTeaGoroutinePanic). [tea.go#L1108](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L1108)
- RT-077 MUST: On a caught panic write to stderr "Caught panic:\r\n\r\n<msg>\r\n\r\nRestoring terminal...\r\n\r\n" then the stack trace with \n replaced by \r\n. [tea.go#L1404](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L1404)
- RT-078 SHOULD: If TEA_DEBUG parses as true, also write message and stack to `bubbletea-panic-<unix>.log` in cwd. [tea.go#L1407](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L1407)
- RT-079 MUST: Panics in multiple concurrent Cmds produce exactly one error and one shutdown (error slot capacity 1, non-blocking). [tea.go#L1396](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L1396)
- RT-080 MUST: With catch-panics disabled, panics propagate and the terminal is not restored. [options.go#L83](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/options.go#L83)
- RT-081 MUST: Every early-return error path in `run()` after raw mode was entered restores the terminal. [tea.go#L1123](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L1123)
- RT-082 SHOULD (Mojo): Because Mojo has no recover from aborts, "panic" maps to an Error raised from model/Cmd code; additionally install an atexit/abort hook that restores tty state (inferred).

### 4.7 Program options
- RT-083 MUST: Default output is stdout; WithOutput replaces it (TestOptions/output). [options.go#L30](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/options.go#L30)
- RT-084 MUST: Default input is stdin; if stdin is not a tty, open the controlling TTY (/dev/tty, CONIN$) and close it when `run()` returns. [tea.go#L1088](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L1088)
- RT-085 MUST: WithInput(nil) disables input entirely: no reader, no raw mode on input, no queries. [options.go#L47](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/options.go#L47)
- RT-086 MUST: With input disabled, never emit any query that expects a reply (sync-output/unicode mode probes, color, cursor position, clipboard read, terminal version, termcap, program-status support) (TestTeaNoCapabilityQueryWithoutInput, TestTeaNoTerminalQueriesWithoutInput). [tea.go#L1339](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L1339)
- RT-087 MUST: With input disabled, the renderer does not emit modifyOtherKeys or kitty keyboard push/pop. [cursed_renderer.go#L162](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/cursed_renderer.go#L162)
- RT-088 MUST: Default environ is the process environment; WithEnvironment replaces it for TERM, color detection, COLUMNS/LINES and EnvMsg. [tea.go#L651](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L651)
- RT-089 MUST: WithFPS: values < 1 -> 60; > 120 -> 120. [tea.go#L658](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L658)
- RT-090 MUST: WithColorProfile forces the profile; otherwise detect from output + environ. [tea.go#L1174](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L1174)
- RT-091 MUST: WithoutRenderer uses a nil renderer (all render ops no-ops), skips terminal init (no raw mode) and skips startup capability query. [tea.go#L1146](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L1146)
- RT-092 MUST: WithoutSignalHandler installs no SIGINT/SIGTERM handler. [tea.go#L1101](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L1101)
- RT-093 MUST: WithoutSignals installs the handler but ignores signals. [options.go#L91](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/options.go#L91)
- RT-094 MUST: WithContext parent cancellation kills the program (TestTeaContext). [options.go#L22](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/options.go#L22)
- RT-095 MUST: WithWindowSize sets the initial size used when output is not a tty. [options.go#L170](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/options.go#L170)
- RT-096 MUST: Options are applied in order; later options override earlier ones (inferred from closure application). [tea.go#L636](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L636)

### 4.8 Filters
- RT-097 MUST: The filter receives (current model, msg) before internal handling and update; its return replaces msg; none drops the message. [tea.go#L791](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L791)
- RT-098 MUST: A filter can veto QuitMsg (TestTeaWithFilter: N quits vetoed, then accepted). [tea_test.go#L277](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea_test.go#L277)
- RT-099 MUST: Implausible WindowSizeMsg is dropped before the filter runs. [tea.go#L786](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L786)

### 4.9 Input translation and terminal messages
- RT-100 MUST: Convert every TERM- event to its Msg counterpart (keys, mouse, paste, focus, size, clipboard, colors, cursor pos, capability, version, keyboard enhancements, mode report, program-status support); unknown events pass through unchanged. [input.go#L8](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/input.go#L8)
- RT-101 MUST: Mouse messages (click, release, wheel, motion only) are passed to the last *rendered* view's `on_mouse`; a returned Cmd runs asynchronously; the msg still reaches `update`. [tea.go#L837](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L837)
- RT-102 MUST: `on_mouse` uses the last flushed view, not the last rendered-but-unflushed one (TestCursedRenderer_mouseVsFlush). [cursed_renderer.go#L863](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/cursed_renderer.go#L863)
- RT-103 MUST: CapabilityMsg "RGB" or "Tc" upgrades the profile to TrueColor if not already, and sends ColorProfileMsg. [tea.go#L813](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L813)
- RT-104 MUST: ModeReportMsg for mode 2026 with value Reset enables synchronized updates in the renderer. [tea.go#L823](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L823)
- RT-105 MUST: ModeReportMsg for mode 2027 with value Reset, Set or PermanentlySet switches width method to grapheme and emits enable-2027. [tea.go#L829](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L829)
- RT-106 MUST: At start (renderer enabled, input enabled) query DECRQM 2026 and 2027 only if `shouldQuerySynchronizedOutput(env)`: no TERM_PROGRAM and no SSH_TTY; or WT_SESSION; or TERM_PROGRAM not containing "Apple" and no SSH_TTY; or TERM contains ghostty/wezterm/alacritty/kitty/rio. [tea.go#L1020](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L1020)
- RT-107 MUST: ColorProfileMsg updates the renderer's profile before update. [tea.go#L905](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L905)
- RT-108 MUST: `KeyboardEnhancementsMsg{flags}` exposes supports_key_disambiguation (flags>0), event_types, alternate_keys, all_keys_as_escape_codes, associated_text. [keyboard.go#L33](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/keyboard.go#L33)

### 4.10 Clipboard, colors, queries
- RT-109 MUST: `set_clipboard(s)` emits OSC 52 for system clipboard 'c'; `set_primary_clipboard(s)` for primary 'p'. [tea.go#L858](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L858)
- RT-110 MUST: `read_clipboard()` / `read_primary_clipboard()` emit the OSC 52 query; reply arrives as ClipboardMsg{content, selection}. [clipboard.go#L5](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/clipboard.go#L5)
- RT-111 MUST: `request_background_color()`, `request_foreground_color()`, `request_cursor_color()` emit OSC 11/10/12 queries; replies arrive as BackgroundColorMsg etc. with `is_dark()`. [color.go#L14](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/color.go#L14)
- RT-112 MUST: `request_cursor_position()` emits DSR 6 (CPR); reply is CursorPositionMsg. [cursor.go#L27](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/cursor.go#L27)
- RT-113 MUST: `request_terminal_version()` emits XTVERSION; reply is TerminalVersionMsg{name}. [xterm.go#L21](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/xterm.go#L21)
- RT-114 MUST: `request_capability(name)` emits XTGETTCAP; reply is CapabilityMsg{content}. [termcap.go#L31](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/termcap.go#L31)
- RT-115 MUST: `request_program_status_support()` emits the OSC 7501 support query. [programstatus.go#L53](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/programstatus.go#L53)
- RT-116 MUST: Query and raw writes go to an output buffer flushed on the next render tick (and on restore), and wake a parked renderer. [tea.go#L1323](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L1323)
- RT-117 MUST: Golden: ReadClipboard then SetClipboard("success") output matches `read_set_clipboard.golden`; bg/fg/cursor color queries match `bg_fg_cur_color.golden`. [screen_test.go#L164](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/screen_test.go#L164)

### 4.11 View -> terminal (cursed renderer)
- RT-118 MUST: `render(view)` only stores the view; output happens on the next frame flush. [cursed_renderer.go#L647](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/cursed_renderer.go#L647)
- RT-119 MUST: Skip a frame when nothing changed: not starting, not closing, no pending erase, view equal to last view (all fields incl. cursor, progress bar, status) and same frame area. [cursed_renderer.go#L331](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/cursed_renderer.go#L331)
- RT-120 MUST: Inline mode frame height = content line count (not terminal height); empty content -> height 0; alt screen uses full terminal height. [cursed_renderer.go#L306](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/cursed_renderer.go#L306)
- RT-121 MUST: When inline content is taller than the terminal, keep only the bottom `height` lines. [cursed_renderer.go#L361](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/cursed_renderer.go#L361)
- RT-122 MUST: Frame size change forces full erase/redraw. [cursed_renderer.go#L337](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/cursed_renderer.go#L337)
- RT-123 MUST: AltScreen on emits ?1049h (save cursor + alt) and switches TERM- renderer to fullscreen, absolute cursor; off emits ?1049l and restores relative inline mode. [cursed_renderer.go#L737](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/cursed_renderer.go#L737)
- RT-124 MUST: Alt screen is exited automatically on close (altscreen_autoexit golden). [cursed_renderer.go#L208](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/cursed_renderer.go#L208)
- RT-125 MUST: Bracketed paste (?2004h) is on by default; DisableBracketedPasteMode toggles it off/on across frames (bp_stop_start golden). [cursed_renderer.go#L367](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/cursed_renderer.go#L367)
- RT-126 MUST: ReportFocus toggles ?1004h/l. [cursed_renderer.go#L375](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/cursed_renderer.go#L375)
- RT-127 MUST: MouseModeCellMotion emits ?1002h?1006h; AllMotion ?1003h?1006h; switching between them resets the other; None after a mode emits ?1002l?1003l?1006l (mouse_* goldens). [cursed_renderer.go#L383](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/cursed_renderer.go#L383)
- RT-128 MUST: WindowTitle change emits OSC 2; empty title is only emitted when clearing a previously set title; close clears a set title. [cursed_renderer.go#L417](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/cursed_renderer.go#L417)
- RT-129 MUST: With input enabled, emit modifyOtherKeys 2 (CSI >4;2m) and kitty keyboard flags = 1 | requested bits; push (CSI >flags u) on first frame or alt-screen change, else set-in-place (CSI =flags;1u), then query (CSI ?u) unless closing (TestCursedRenderer_updatesKittyKeyboardFlagsInPlace). [cursed_renderer.go#L431](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/cursed_renderer.go#L431)
- RT-130 MUST: On close/alt-screen switch reset modifyOtherKeys (CSI >4m) and pop exactly one kitty level (CSI <1u), restoring the shell's stack (TestCursedRenderer_restoresKittyKeyboardStack). [cursed_renderer.go#L74](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/cursed_renderer.go#L74)
- RT-131 MUST: Cursor color/foreground/background color changes emit OSC 12/10/11 with hex; set to none emits the reset (OSC 112/110/111) (bg_set_color golden). [cursed_renderer.go#L476](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/cursed_renderer.go#L476)
- RT-132 MUST: Cursor style = shape*2+1, +1 if not blinking (DECSCUSR); emit only on change; close resets to 0 if non-default. [renderer.go#L105](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/renderer.go#L105)
- RT-133 MUST: `Cursor` None hides the text cursor (?25l); Some shows it at (x,y) relative to frame origin (cursor_hide, cursor_hideshow goldens). [cursed_renderer.go#L537](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/cursed_renderer.go#L537)
- RT-134 MUST: `new_cursor(x,y)` defaults to block shape, blinking, no color. [tea.go#L396](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L396)
- RT-135 MUST: Without a cursor in inline mode, if the cursor ended at the last column, move it to column 0 of the same row (avoid pending-wrap). [cursed_renderer.go#L544](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/cursed_renderer.go#L544)
- RT-136 MUST: When sync output is enabled wrap each non-empty frame in ?2026h ... ?2026l, with hide-cursor inside the wrap; otherwise hide cursor before and show after updates when a visible cursor is moved. [cursed_renderer.go#L597](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/cursed_renderer.go#L597)
- RT-137 MUST: ProgressBar emits OSC 9;4 per state (none->reset, default, error, indeterminate, warning) only on change; close resets if state != none. [cursed_renderer.go#L876](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/cursed_renderer.go#L876)
- RT-138 MUST: `new_progress_bar` clamps value to [0,100]; state `to_string` returns "Unknown" outside range (TestProgressBarStateStringOutOfRange). [tea.go#L374](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L374)
- RT-139 MUST: ProgramStatus changes emit OSC 7501 set; changing ID or setting none clears the previous ID; status is NOT cleared on exit (TestCursedRenderer_programStatus). [cursed_renderer.go#L909](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/cursed_renderer.go#L909)
- RT-140 MUST: Close sequence (inline): move to last frame row, erase below, show cursor if hidden, disable paste/focus/mouse, reset title/cursor style/colors/progress, reset 2027 if enabled (altscreen and mouse goldens show exact bytes). [cursed_renderer.go#L176](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/cursed_renderer.go#L176)
- RT-141 MUST: Hard tabs used for cursor motion only when termios TABDLY==TAB0 (emit tab stops every 8 at start); backspace when BSDLY==BS0. [termios_unix.go#L9](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/termios_unix.go#L9)
- RT-142 MUST: Map "\n" to "\r\n" in renderer output when the input is not a tty on non-Windows (cooked-mode emulated pty workaround). [tea.go#L1167](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L1167)
- RT-143 SHOULD: Scroll optimization enabled except on Windows. [cursed_renderer.go#L675](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/cursed_renderer.go#L675)
- RT-144 MUST: Renderer always starts in inline, relative-cursor mode after reset. [cursed_renderer.go#L662](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/cursed_renderer.go#L662)

### 4.12 Insert above (Println)
- RT-145 MUST: Empty string insert is a no-op. [cursed_renderer.go#L795](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/cursed_renderer.go#L795)
- RT-146 MUST: Inserted text: CR, move down to bottom of frame, emit N newlines (N = lines + extra wrapped rows computed with active width method), move up, insert N lines (IL), write each line with EL. [cursed_renderer.go#L791](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/cursed_renderer.go#L791)
- RT-147 MUST: Insert before the first flush uses the pending view's content height (TestCursedRenderer_insertAboveBeforeFirstFlush). [cursed_renderer.go#L799](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/cursed_renderer.go#L799)
- RT-148 MUST: Wrapped-row count uses the active width method (grapheme vs wcwidth) (TestCursedRenderer_insertAboveUsesActiveWidthMethod). [cursed_renderer.go#L826](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/cursed_renderer.go#L826)
- RT-149 MUST: Lines exactly at terminal width do not count as wrapped; width+1 does (TestCursedRenderer_insertAboveLineBoundaries). [cursed_renderer.go#L828](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/cursed_renderer.go#L828)

### 4.13 Frame rate and idle parking
- RT-150 MUST: Render ticker period = 1s / fps; each tick flushes the query buffer then the renderer. [tea.go#L1521](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L1521)
- RT-151 MUST: After max(fps/2,1) consecutive ticks with nothing drawn, stop the ticker (park) (TestRendererStopsTickingWhenIdle). [tea.go#L1523](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L1523)
- RT-152 MUST: Any new view, query, raw write or print wakes a parked renderer without blocking (TestRendererWakes). [tea.go#L933](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L933)
- RT-153 SHOULD: On wake, realign to the original frame boundaries (first tick after `period - elapsed%period`). [tea.go#L1555](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L1555)
- RT-154 MUST: Quit while parked still performs the final flush and returns (TestRendererQuitWhileParked). [renderer_park_test.go#L254](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/renderer_park_test.go#L254)
- RT-155 MUST: stopRenderer signals the tick thread before taking the renderer lock (no deadlock), then flushes (unless killed) and closes. [tea.go#L1581](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L1581)

### 4.14 Logging and tracing
- RT-156 MUST: `log_to_file(path, prefix)` opens path append/create mode 0600 and sets the default logger output/prefix; returns the file for the caller to close. [logging.go#L24](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/logging.go#L24)
- RT-157 MUST: A non-empty prefix not ending in whitespace gets a trailing space (TestLogToFileWithPrefixSpacing). [logging.go#L46](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/logging.go#L46)
- RT-158 MUST: `log_to_file_with(path, prefix, logger)` works with any logger exposing set_output/set_prefix. [logging.go#L30](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/logging.go#L30)
- RT-159 SHOULD: If TEA_TRACE is non-empty, append trace logs (renderer output bytes as quoted strings, input events) to that file, closed when `run()` returns (TestProgramClosesTraceFile). [tea.go#L664](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea.go#L664)

### 4.15 Headless testing hooks
- RT-160 MUST: A program with in-memory input and output (non-tty) runs end-to-end: no raw mode, size from WithWindowSize, output captured in the writer (TestTeaModel). [tea_test.go#L74](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/tea_test.go#L74)
- RT-161 MUST: Output for a given view sequence with fixed env (TERM=xterm-256color) and size is byte-deterministic, enabling golden tests. [screen_test.go#L89](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/screen_test.go#L89)
- RT-162 SHOULD: Provide a `teatest`-equivalent harness (not upstream in this repo): `TestProgram` with `send`, `type_text`, `wait_for(predicate, timeout)`, `final_model`, `final_output`, `quit`, initial term size. [examples/simple/main_test.go#L14](https://github.com/charmbracelet/bubbletea/blob/6b30ecf3280d88d949dcc916bb91fc5e9d56f667/examples/simple/main_test.go#L14)

## 5. Test plan

**Golden generation process (cannot run Go here).** On a machine with Go 1.24+: clone bubbletea at the pinned SHA,
run `go test ./... -run 'TestViewModel|TestClearMsg' -update` to (re)create `testdata/*.golden`, and copy the
existing 13 goldens verbatim into `tests/golden/runtime/` (they are already committed upstream, so copying suffices).
For new cases, add a Go test using the same harness (NewProgram + WithInput(bytes) + WithOutput(buf) +
WithEnvironment(TERM=xterm-256color), model emitting fixed views then Quit) and record output with `-update`.
Note the trailing `\x1b[?2026$p\x1b[?2027$p` queries in goldens: they are written at start but appear at the end
because the query buffer flushes on the next tick/close; the Mojo port MUST match byte order or the goldens need
regeneration with a documented ordering rule.

**Unit (no terminal)**: batch/sequence compaction; tick/every timing (inject clock); fallbackDimensions table;
isPlausibleWindowSize table; encodeCursorStyle; keyboardEnhancementsFlags; viewEquals; ProgressBarState strings;
log prefix spacing; shouldQuerySynchronizedOutput env table.

**Headless program tests** (in-memory I/O, port from upstream):
- tea_test.go: TestTeaModel, TestProgramClosesTraceFile, TestTeaQuit, TestTeaWaitQuit, TestTeaWaitKill,
  TestKillDuringStartupRace, TestTeaWithFilter, TestTeaKill, TestTeaContext, TestTeaContextImplodeDeadlock,
  TestTeaContextBatchDeadlock, TestTeaBatchMsg, TestTeaSequenceMsg, TestTeaSequenceMsgWithBatchMsg,
  TestTeaNestedSequenceMsg, TestTeaSend, TestProgramPrintAfterExit, TestTeaNoRun, TestTeaRunTwice, TestTeaPanic,
  TestTeaGoroutinePanic, TestTeaNoCapabilityQueryWithoutInput, TestTeaNoTerminalQueriesWithoutInput,
  TestProgressBarStateStringOutOfRange; BenchmarkTeaRun.
- quit_lifecycle_test.go: TestProgramQuitUnstarted, TestProgramQuitBeforeRunPreservesMessages,
  TestProgramQuitDuringInitialization, TestProgramQuitRespectsFilter, TestProgramSendBeforeRunStillWaits.
- commands_test.go: TestEvery, TestTick, TestBatch, TestSequence.
- screen_test.go: TestViewModel (10 goldens), TestClearMsg (3 goldens), TestIsPlausibleWindowSize.
- cursed_renderer_test.go: TestCursedRenderer_mouseVsFlush, _restoresKittyKeyboardStack,
  _updatesKittyKeyboardFlagsInPlace, _insertAboveBeforeFirstFlush, _resizeStaleFrame,
  _insertAboveUsesActiveWidthMethod, _insertAboveLineBoundaries.
- programstatus_test.go: TestCursedRenderer_programStatus, TestTranslateProgramStatusSupport.
- renderer_park_test.go: TestRendererStopsTickingWhenIdle, TestRendererWakes, TestRendererQuitWhileParked.
- exec_test.go: TestTeaExec, TestTeaExecWithNilInput, TestReleaseTerminalWithNilInputDoesNotWait,
  TestExecProcessDoesNotLeakViewOutput, TestExecProcessAltscreenNoLeak.
- options_test.go: TestOptions; logging_test.go: TestLogToFile, TestLogToFileWithPrefixSpacing;
  tty_test.go: TestFallbackDimensions, TestProgramNonTTYDimensions; signals_test.go:
  TestHandleSignalsReturnsAfterContextCancelDuringPendingSend.

**PTY tests** (Python pty driver as in PLAN.md): raw mode entered/restored (compare `stty -g` before/after) on
quit, kill, interrupt, raised error in update, and error in a Cmd; ctrl+c as key; SIGTERM -> clean exit; SIGWINCH ->
WindowSizeMsg; ctrl+z suspend then `kill -CONT` -> ResumeMsg and full redraw; exec of `true`/`false` restores
terminal and calls back with the error; stdin redirected from file -> opens /dev/tty (tty_linux_test.go).

**Concurrency stress**: 1000 batched Cmds each sending a msg; assert all delivered; cancel mid-batch; run under a
thread sanitizer if available.

## 6. Non-goals / deferred, open questions

Non-goals for v0: Windows console (termios_windows, signals_windows, CONIN$ handling) beyond compiling stubs;
TEA_DEBUG panic log files; ProgramStatus (OSC 7501) and ProgressBar (OSC 9;4) may be deferred to v0.2; BSD termios
variants; WithContext as Go context (replaced by CancelToken); Python-facing API.

Open questions:
- Q1: Message typing: generic app message Variant with component message embedding vs type-erased `AnyMsg`. Affects
  every Bubbles component signature. Prototype both on a counter + text input.
- Q2: Closure model: can Mojo escaping closures be stored in `Cmd`, `View.on_mouse`, filter and tick callbacks with
  owned captures, or do we need boxed trait objects? Determines API ergonomics.
- Q3: Threads vs poll reactor for Cmds: blocking user Cmds (HTTP, sleep) need threads; Go leaks them on shutdown. **Decided: threads (README D4).**
  Mojo must decide whether shutdown joins, detaches, or cooperatively cancels Cmd workers.
- Q4: Panic semantics: Mojo `abort()` cannot be caught; only raised Errors map to ErrProgramPanic. Is an abort hook
  restoring termios enough?
- Q5: Update signature: Go returns a new Model value (enables model replacement, e.g. screen switching); Mojo
  `mut self` in-place is cheaper but loses replacement. Consider `update(...) -> Tuple[Optional[M], Cmd]` (inferred).
- Q6: Golden byte order of the startup DECRQM queries depends on the query buffer vs renderer flush ordering; keep
  identical or regenerate.
- Q7: teatest lives in x/exp (not pinned here); decide whether to spec it from charmbracelet/x at a pinned SHA or
  design our own harness (RT-162).
