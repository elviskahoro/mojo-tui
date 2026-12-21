"""tui.tea.program: the program runtime (02-runtime §4.1/§4.2; task W3.1).

`Program[A]` owns one model's event loop: it feeds messages from the input
reader, `send`, startup emission and executed commands to `update`, hands
every resulting view to the render seam, and implements the
send/quit/kill/wait lifecycle the spec pins (RT-001..RT-033).

Architecture (per the W0.2 spike's toolchain findings and this task's
probes — docs/decisions/w3-1-program-lifecycle.md):

- **Model behaviour passes as callable parameters** (`init`, `update`,
  `view`, optional `filter`), not through trait dispatch: cross-module
  trait dispatch through a generic function crashes on Mojo 1.2.0. The
  `Model` trait below documents the same contract for when that is fixed.
- **The main thread is the only consumer** of the message queue and the
  only thread that touches the model (README D4); commands returned by
  `update` execute inline in the loop (the spike's proven shape).
- **Foreign threads** (tests, apps) may call `send`/`quit`/`kill`/`wait`:
  these touch only the inline message queue (first field — the layout the
  probes verified from foreign pthreads) and mutex-guarded control words.
  `send` from a foreign thread must carry POD payloads (heap allocation
  from a foreign pthread corrupts); the input reader thread is C-level
  only (src/tea/input.mojo).
- **Pinned**: like `MsgQueue`, the program owns inline pthread objects and
  must live at one address for its lifetime (create it on your frame and
  leave it there).

Deviation notes (recorded in the decision doc and the task summary):

- RT-016's "send blocks until received": the port's queue is bounded, so a
  pre-run `send` enqueues and is delivered first (the golden's observable:
  the message is not discarded); it does not block the sender.
- RT-029's "in-flight commands are leaked": with inline execution the
  currently-executing command finishes (the loop cannot abandon its own
  frame), and every not-yet-started command is dropped; the input reader
  thread is genuinely leaked when unresponsive (RT-032).
- `tick` executes as a stopgap inline sleep + TickMsg emit (the timer
  semantics RT-043..RT-046 are W3.2's timer wheel); it exists here so
  long-running command work is representable for RT-028/RT-029.
"""

from std.collections import List
from std.ffi import external_call, c_int
from std.memory import Pointer, Allocation, alloc, dealloc, Layout
from std.sys import size_of
from std.time import sleep
from std.utils import Variant

from tui.tea.ticker import FrameTicker
from tui.tea.cmd import (
    Cmd,
    NoCmd,
    EmitCmd,
    TickCmd,
    EveryCmd,
    QuitCmd,
    GroupCmd,
    EndCmd,
)
from tui.tea.error import (
    RunError,
    RunResult,
    run_error_killed,
    run_error_interrupted,
    run_error_context_canceled,
    run_error_read_error,
    run_error_nil_model,
)
from tui.tea.ffi import RawMutex, RawCond, now_ns, wall_ns
from tui.tea.input import (
    InputEvent,
    WordsPtr,
    SlotsPtr,
    fill_input_words,
    spawn_input_thread,
    join_input_thread,
    INPUT_KEY,
    INPUT_WINDOW,
    INPUT_ERROR,
    INPUT_MODE_REPORT,
    INPUT_FOCUS,
    INPUT_MOUSE,
    INPUT_CURSOR_POSITION,
    INPUT_KEYBOARD_ENHANCEMENTS,
    INPUT_PASTE,
    INPUT_CLIPBOARD,
    INPUT_BACKGROUND_COLOR,
    INPUT_FOREGROUND_COLOR,
    INPUT_CURSOR_COLOR,
    INPUT_CAPABILITY,
    INPUT_TERMINAL_VERSION,
    INPUT_PROGRAM_STATUS_SUPPORT,
    INPUT_MODE_SCRIPT,
    INPUT_MODE_STUCK,
    INPUT_CTX_HEADER_WORDS,
    INPUT_CTX_MAX_EVENTS,
    INPUT_W_DONE,
)
from tui.tea.messages import (
    Msg,
    ColorProfileMsg,
    ModeReportMsg,
    CapabilityMsg,
    profile_after_capability,
    is_plausible_window_size,
    MOUSE_PRESS,
    MOUSE_RELEASE,
    MOUSE_MOTION,
    MOUSE_WHEEL,
)
from tui.tea.terminal import (
    set_clipboard_seq,
    set_primary_clipboard_seq,
    read_clipboard_seq,
    read_primary_clipboard_seq,
    request_background_color_seq,
    request_foreground_color_seq,
    request_cursor_color_seq,
    request_cursor_position_seq,
    request_terminal_version_seq,
    request_capability_seq,
    request_program_status_support_seq,
)
from tui.tea.renderer import CursedRenderer, View
from tui.tea.queue import MsgQueue
from tui.term.screen import Environ, detect_color_profile
from tui.term.tty import (
    pipe_fds,
    close_fd,
    write_fd,
    poll_fd,
    read_fd,
    is_terminal,
    make_raw,
    restore,
    TermiosState,
)
from tui.term.reader import EventScanner
from tui.term.decoder import (
    Event,
    EVENT_KEY_PRESS,
    EVENT_MOUSE_CLICK,
    EVENT_MOUSE_RELEASE,
    EVENT_MOUSE_WHEEL,
    EVENT_MOUSE_MOTION,
    EVENT_PASTE,
    EVENT_FOCUS,
    EVENT_BLUR,
)


comptime I64 = Scalar[DType.int64]

comptime PROGRAM_FRESH = 0
comptime PROGRAM_RUNNING = 1
comptime PROGRAM_DONE = 2

# --- the raw control block -------------------------------------------------
# Foreign threads must not read Mojo struct fields (the misread is
# layout-dependent — the W3.1 probes; see the decision doc), so the
# program's control state lives in heap words accessed through raw
# pointer arithmetic and pthread calls only:
#   words 0..16:  pthread_mutex_t bytes (128 B)
#   word 16: state, 17: killed, 18: quitting, 19: runs_started,
#   word 20: shutdown_done
comptime CTRL_MUTEX_WORDS = 16
comptime CTRL_W_STATE = 16
comptime CTRL_W_KILLED = 17
comptime CTRL_W_QUITTING = 18
comptime CTRL_W_RUNS = 19
comptime CTRL_W_SHUTDOWN_DONE = 20
comptime CTRL_WORDS = 24

comptime CtrlPtr = Pointer[mut=True, I64, MutUntrackedOrigin]


def ctrl_init(cb: CtrlPtr):
    # Best effort: pthread_mutex_init on zeroed storage effectively cannot
    # fail; keeping this non-raising lets the constructors stay
    # exception-safe (all owning fields are assigned after the raising
    # calls).
    _ = external_call["pthread_mutex_init", c_int](cb, Optional[CtrlPtr](None))


def ctrl_lock(cb: CtrlPtr):
    _ = external_call["pthread_mutex_lock", c_int](cb)


def ctrl_unlock(cb: CtrlPtr):
    _ = external_call["pthread_mutex_unlock", c_int](cb)


def ctrl_load(cb: CtrlPtr, word: Int) -> Int:
    """Raw word load (callers that need cross-thread visibility hold the
    control mutex: pthread_mutex_lock is an opaque call, so the compiler
    cannot hoist the load out of a loop)."""

    return Int(cb[unsafe_offset=word])


def ctrl_store(cb: CtrlPtr, word: Int, value: Int):
    cb[unsafe_offset=word] = Int64(value)


def ctrl_get_locked_state(cb: CtrlPtr) -> Int:
    ctrl_lock(cb)
    var v = ctrl_load(cb, CTRL_W_STATE)
    ctrl_unlock(cb)
    return v


def ctrl_is_killed(cb: CtrlPtr) -> Bool:
    ctrl_lock(cb)
    var v = ctrl_load(cb, CTRL_W_KILLED)
    ctrl_unlock(cb)
    return v == 1


def ctrl_is_running(cb: CtrlPtr) -> Bool:
    ctrl_lock(cb)
    var v = ctrl_load(cb, CTRL_W_STATE)
    ctrl_unlock(cb)
    return v == PROGRAM_RUNNING


def ctrl_kill(cb: CtrlPtr):
    ctrl_lock(cb)
    ctrl_store(cb, CTRL_W_KILLED, 1)
    ctrl_unlock(cb)


def ctrl_request_quit(cb: CtrlPtr):
    """Foreign-thread quit (RT-020/RT-022): sets the quitting word; the
    run loop synthesizes the QuitMsg on the main thread so it still flows
    through the filter (and can be vetoed)."""

    ctrl_lock(cb)
    ctrl_store(cb, CTRL_W_QUITTING, 1)
    ctrl_unlock(cb)


def ctrl_cancel_token(cb: CtrlPtr):
    """CancelToken.cancel() on the raw block (any thread; the same
    raw-word shape the Program control block uses)."""

    ctrl_lock(cb)
    ctrl_store(cb, CTRL_W_STATE, 1)
    ctrl_unlock(cb)


def ctrl_token_is_cancelled(cb: CtrlPtr) -> Bool:
    """CancelToken.is_cancelled() on the raw block. Callers inside generic
    Program code and foreign threads use this directly — CancelToken
    method calls from those contexts hit a shape-dependent codegen bug
    (W3.1 probes; decision doc)."""

    ctrl_lock(cb)
    var v = ctrl_load(cb, CTRL_W_STATE)
    ctrl_unlock(cb)
    return v == 1


def ctrl_wait(cb: CtrlPtr):
    """RT-022: block until the current run fully shut down. Polling on a
    locked raw load (a condvar wait would need inline cond bytes — another
    struct-field read from the foreign thread)."""

    while True:
        ctrl_lock(cb)
        var state = ctrl_load(cb, CTRL_W_STATE)
        ctrl_unlock(cb)
        if state != PROGRAM_RUNNING:
            return
        sleep(0.01)


comptime INPUT_WORDS_COUNT = INPUT_CTX_HEADER_WORDS + 3 * INPUT_CTX_MAX_EVENTS
comptime INPUT_SLOTS_COUNT = 2  # queue pointer + words pointer

# Loop exit codes (internal).
comptime EXIT_NONE = 0
comptime EXIT_QUIT = 1
comptime EXIT_INTERRUPT = 2
comptime EXIT_READ_ERROR = 3

# How long shutdown waits for the input read loop (RT-031/RT-032).
comptime READ_LOOP_WAIT_MS = 500

# Safety valve so no run can hang a test process (the golden harness uses
# 5 s timeouts + Kill; the port's default is generous).
comptime RUN_DEADLINE_S: Float64 = 30.0


trait Model:
    """The application contract (02-runtime §3.2), Mojo 1.2 shape.

    Traits cannot take parameters in Mojo 1.2, but `comptime` members give
    the associated-type pattern; bodiless trait requirements no longer
    parse, so every method carries a default body. Cross-module trait
    dispatch through a generic function crashes at runtime (W0.2 spike
    finding), so `Program.run` takes model behaviour as callable parameters
    instead; this trait documents the same contract for when the compiler
    is fixed.
    """

    comptime Message: Copyable & Deinitable

    def init(mut self) raises -> Cmd[Self.Message]:
        return Cmd[Self.Message].none()

    def update(mut self, var msg: Msg[Self.Message]) raises -> Cmd[Self.Message]:
        return Cmd[Self.Message].none()

    def view(self) raises -> String:
        return ""

    def should_quit(self) -> Bool:
        return False


comptime CANCEL_WORDS = 24  # mutex bytes + flag word


struct CancelToken(Movable):
    """An external cancellation token (`context.Context` in Go; RT-025).

    Create it pinned on your frame, hand `Pointer(to=token)` to
    `ProgramOptions.cancel_token`, and call `cancel()` from any thread.
    Per the golden (lifecycle/lifecycle.json `RT-025_context_cancel_cause`)
    the cancel *cause* is deliberately not modelled: upstream does not wrap
    it into the run error either (`is_custom_cause` false) — spec error,
    follow the golden (docs/spec-corrections.md).

    Like the Program control block, the flag lives in raw heap words behind
    a pthread mutex: `cancel()` runs on foreign threads, which must not
    read Mojo struct fields (W3.1 probes; decision doc).
    """

    var _alloc: Allocation[Scalar[DType.int64]]
    var _cb: CtrlPtr

    def __init__(out self):
        self._alloc = alloc(Layout[Scalar[DType.int64]](length=CANCEL_WORDS))
        self._cb = self._alloc.unsafe_ptr().unsafe_origin_cast[MutUntrackedOrigin]()
        for w in range(CANCEL_WORDS):
            ctrl_store(self._cb, w, 0)
        ctrl_init(self._cb)

    def __deinit__(deinit self):
        dealloc(self._alloc^)

    def cancel(mut self):
        ctrl_lock(self._cb)
        ctrl_store(self._cb, CTRL_W_STATE, 1)
        ctrl_unlock(self._cb)

    def cb_ptr(mut self) -> CtrlPtr:
        """The raw block pointer (main thread) for foreign cancellers."""

        return self._cb

    def is_cancelled(mut self) -> Bool:
        ctrl_lock(self._cb)
        var v = ctrl_load(self._cb, CTRL_W_STATE)
        ctrl_unlock(self._cb)
        return v == 1


@fieldwise_init
struct ProgramOptions(Copyable, Movable):
    """Program options (02-runtime §3.3; the full RT-083..RT-096 matrix is
    W3.5's — these are the ones the lifecycle needs).

    - `environ`: the program environment (RT-007/RT-015). Empty means no
      environment (the process-env default arrives with W3.5's options
      work).
    - `window_size`: the initial size reported when output is not a tty.
    - `color_profile`: 0 = detect from `environ` (headless: no tty);
      otherwise a tui.term.cellcolor PROFILE_* constant.
    - `input_enabled`: False disables the reader entirely (WithInput(nil)).
    - `input_events` / `input_error_texts` / `input_stuck`: the scripted
      reader (src/tea/input.mojo). `input_stuck` makes the reader ignore
      cancellation (RT-032's timeout case).
    - `input_texts`: string payloads of the string-carrying scripted events
      (paste, clipboard, capability, version); the event's `a` indexes it.
    - `input_fd`: a real (non-scripted) input source read alongside the
      scripted events (RT-004 translate step; issue #369): -1 = none. The
      loop thread polls it without blocking, decodes bytes with the
      tui.term EventScanner and queues the resulting Msgs. A terminal fd is
      put into raw mode and restored at shutdown; a pipe/pty slave works
      headless. EOF just stops reading.
    - `fps`: renderer frame rate (RT-089 clamp; 0 = default 60).
    - `render_output`: drive a CursedRenderer with every view and capture its
      bytes in memory (RT-160, non-tty); read them with `Program.output()`.
    - `cancel_token`: external cancellation (RT-025/RT-027/RT-028), as
      the token's raw block pointer (`CancelToken.cb_ptr()`)
    """

    var environ: List[String]
    var window_size: Tuple[Int, Int]
    var color_profile: Int
    var input_enabled: Bool
    var input_events: List[InputEvent]
    var input_error_texts: List[String]
    var input_texts: List[String]
    var fps: Int
    var input_stuck: Bool
    var cancel_token: Optional[CtrlPtr]
    var render_output: Bool
    var input_fd: Int

    def __init__(out self):
        self.render_output = False
        self.input_fd = -1
        self.environ = List[String]()
        self.window_size = (0, 0)
        self.color_profile = 0
        self.input_enabled = False
        self.input_events = List[InputEvent]()
        self.input_error_texts = List[String]()
        self.input_texts = List[String]()
        self.fps = 0
        self.input_stuck = False
        self.cancel_token = Optional[CtrlPtr](None)


def _env_lookup(environ: List[String], key: String) -> String:
    var value = ""
    for entry in environ:
        if entry.startswith(key + "="):
            var parts = entry.split("=", maxsplit=1)
            value = String(parts[1])
    return value


def _term_environ(environ: List[String]) -> Environ:
    """View the program environment as tui.term's colour-detection Environ."""

    var env = Environ()
    env.term = _env_lookup(environ, "TERM")
    env.no_color = _env_lookup(environ, "NO_COLOR")
    env.clicolor = _env_lookup(environ, "CLICOLOR")
    env.clicolor_force = _env_lookup(environ, "CLICOLOR_FORCE")
    env.colorterm = _env_lookup(environ, "COLORTERM")
    env.tty_force = _env_lookup(environ, "TTY_FORCE")
    env.wt_session = _env_lookup(environ, "WT_SESSION")
    env.google_cloud_shell = _env_lookup(environ, "GOOGLE_CLOUD_SHELL")
    return env^


def _passthrough_filter[
    M: Movable & Deinitable, A: Copyable & Deinitable
](mut model: M, var msg: Msg[A]) raises -> Optional[Msg[A]]:
    """The no-filter filter: `run` passes this so one loop body serves both
    entry points (the message is copied through an Optional)."""

    return Optional[Msg[A]](msg^)


struct Program[A: Copyable & Deinitable]:
    """The program runtime. Pinned: create on a frame and never move it
    (inline pthread objects, like MsgQueue)."""

    # Field 0 is the message queue on purpose: foreign pthreads push into
    # it through its methods (the W0.2-proven producer shape; a large
    # inline aggregate first also happens to be the layout the probes
    # verified). Everything else foreign threads touch goes through the
    # raw control block instead of struct fields.
    var _msgs: MsgQueue[Msg[Self.A]]
    var _ctrl_alloc: Allocation[Scalar[DType.int64]]
    var _ctrl: CtrlPtr

    # Configuration.
    var _environ: List[String]
    var _window_size: Tuple[Int, Int]
    var _profile: Int
    var _profile_now: Int
    var _input_enabled: Bool
    var _external_cancel: Optional[CtrlPtr]
    var _use_renderer: Bool
    var _renderer: CursedRenderer
    var _ticker: FrameTicker
    var _fps: Int
    var _query_buf: String
    var _input_texts: List[String]

    # Real fd input (main-thread only; ProgramOptions.input_fd).
    var _fd_in: Int
    var _fd_buf: List[UInt8]
    var _fd_scanner: EventScanner
    var _fd_eof: Bool
    var _fd_raw: Bool
    var _fd_termios: TermiosState
    var _fd_hold_since: Int

    # Scripted input driver (concrete; see src/tea/input.mojo).
    var _input_queue: MsgQueue[InputEvent]
    var _input_events: List[InputEvent]
    var _input_error_texts: List[String]
    var _input_mode: Int
    var _input_words_alloc: Allocation[Scalar[DType.int64]]
    var _input_slots_alloc: Allocation[Scalar[DType.int64]]
    var _input_words: WordsPtr
    var _input_data_fds: Tuple[Int, Int]
    var _input_cancel_fds: Tuple[Int, Int]
    var _input_tid: Int
    var _input_running: Bool
    var _read_error_idx: Int
    var _pending_read_error: Bool

    # Observability (main thread only).
    var _render_log: List[String]
    var _teardown_log: List[String]

    # RT-101: View.on_mouse modelled as a string tag + a Cmd value (function
    # values cannot be stored). Applied to every view drawn.
    var _mouse_tag: String
    var _mouse_cmd: Cmd[Self.A]

    def __init__(
        out self,
        var opts: ProgramOptions = ProgramOptions(),
    ) raises:
        # All raising work happens before any field owns anything, so an
        # early raise cannot abandon owned storage.
        var data_fds = pipe_fds()
        var cancel_fds = pipe_fds()
        var environ = opts.environ.copy()
        var input_events = opts.input_events.copy()
        var input_error_texts = opts.input_error_texts.copy()
        self._msgs = MsgQueue[Msg[Self.A]](256)
        self._ctrl_alloc = alloc(Layout[Scalar[DType.int64]](length=CTRL_WORDS))
        self._ctrl = self._ctrl_alloc.unsafe_ptr().unsafe_origin_cast[
            MutUntrackedOrigin
        ]()
        for w in range(CTRL_WORDS):
            ctrl_store(self._ctrl, w, 0)
        ctrl_init(self._ctrl)
        ctrl_store(self._ctrl, CTRL_W_STATE, PROGRAM_FRESH)

        self._environ = environ^
        self._window_size = opts.window_size
        self._profile = opts.color_profile
        self._profile_now = 0
        self._input_enabled = opts.input_enabled
        self._external_cancel = opts.cancel_token
        self._use_renderer = opts.render_output
        self._fps = opts.fps
        self._renderer = CursedRenderer()
        var fps = opts.fps
        self._ticker = FrameTicker(fps)
        self._query_buf = String()
        self._input_texts = opts.input_texts.copy()
        self._fd_in = opts.input_fd
        self._fd_buf = List[UInt8]()
        self._fd_scanner = EventScanner()
        self._fd_eof = False
        self._fd_raw = False
        self._fd_termios = TermiosState()
        self._fd_hold_since = 0

        self._input_queue = MsgQueue[InputEvent](256)
        self._input_events = input_events^
        self._input_error_texts = input_error_texts^
        if opts.input_stuck:
            self._input_mode = INPUT_MODE_STUCK
        else:
            self._input_mode = INPUT_MODE_SCRIPT
        self._input_words_alloc = alloc(
            Layout[Scalar[DType.int64]](length=INPUT_WORDS_COUNT)
        )
        self._input_slots_alloc = alloc(
            Layout[Scalar[DType.int64]](length=INPUT_SLOTS_COUNT)
        )
        self._input_words = self._input_words_alloc.unsafe_ptr().unsafe_origin_cast[
            MutUntrackedOrigin
        ]()
        self._input_data_fds = data_fds
        self._input_cancel_fds = cancel_fds
        self._input_tid = 0
        self._input_running = False
        self._read_error_idx = 0
        self._pending_read_error = False

        self._render_log = List[String]()
        self._teardown_log = List[String]()
        self._mouse_tag = String()
        self._mouse_cmd = Cmd[Self.A].none()

    def __deinit__(deinit self):
        # The reader thread may have been leaked (RT-029/RT-032): it only
        # polls the data fd, so closing the fds leaves it spinning on
        # POLLNVAL at 100 ms intervals until the process exits.
        dealloc(self._ctrl_alloc^)
        dealloc(self._input_words_alloc^)
        dealloc(self._input_slots_alloc^)
        close_fd(self._input_data_fds[0])
        close_fd(self._input_data_fds[1])
        close_fd(self._input_cancel_fds[0])
        close_fd(self._input_cancel_fds[1])

    # ------------------------------------------------------------------
    # Thread-safe lifecycle operations (any thread; probe-verified layout)
    # ------------------------------------------------------------------

    def send(mut self, var msg: Msg[Self.A]) -> Bool:
        """Send one message into the loop (RT-016/RT-017).

        Before a run the message is retained and delivered first (the
        bounded-queue port of "blocks until the loop receives it"). After a
        run has finished it is a no-op that never blocks (dropped).
        """

        if ctrl_get_locked_state(self._ctrl) == PROGRAM_DONE:
            return False
        return self._msgs.push(msg^)

    def quit(mut self):
        """Request a graceful quit (RT-018/RT-019/RT-020).

        On a program that is not currently running this is a no-op: it
        neither cancels nor queues anything that could stop a later run
        (RT-018). While running it sends QuitMsg through the normal path so
        the filter can veto it (RT-020).
        """

        ctrl_lock(self._ctrl)
        var state = ctrl_load(self._ctrl, CTRL_W_STATE)
        if state == PROGRAM_RUNNING:
            ctrl_store(self._ctrl, CTRL_W_QUITTING, 1)
        ctrl_unlock(self._ctrl)
        if state != PROGRAM_RUNNING:
            return
        var q = Msg[Self.A].quit(0)
        _ = self._msgs.push(q^)

    def kill(mut self):
        """Kill immediately (RT-013/RT-021/RT-026): the loop stops at the
        next check (bounded by its pop timeout), skips the final render and
        shutdown does not wait for the input reader.

        A kill issued before the first run is honored (the construction
        token is not replaced on the first run, RT-013); a kill issued
        between runs hits the spent token and is a no-op for the next run.
        """

        ctrl_kill(self._ctrl)

    def wait(mut self) raises:
        """Block until the current run has fully shut down (RT-022)."""

        ctrl_wait(self._ctrl)

    def is_killed(mut self) -> Bool:
        return ctrl_is_killed(self._ctrl)

    def is_running(mut self) -> Bool:
        return ctrl_is_running(self._ctrl)

    def ctrl_block(mut self) -> CtrlPtr:
        """The raw control-block pointer (main thread). Foreign threads
        that need kill/quit/wait receive this and call the ctrl_* helpers
        — they must not read Program struct fields (W3.1 probes)."""

        return self._ctrl

    def msg_queue_ptr(
        mut self,
    ) -> Pointer[mut=True, MsgQueue[Msg[Self.A]], MutUntrackedOrigin]:
        """The message-queue pointer (main thread). Foreign senders push
        through it directly (the W0.2-proven producer shape); POD payloads
        only (foreign threads must not allocate)."""

        return Pointer(to=self._msgs).unsafe_origin_cast[MutUntrackedOrigin]()

    # ------------------------------------------------------------------
    # Observability (main thread)
    # ------------------------------------------------------------------

    def render_log(mut self) -> List[String]:
        """Every view handed to the render seam, in order: the initial
        render (RT-003), one per update (RT-005), and the final render on
        graceful quit (RT-009)."""

        var out = List[String]()
        for entry in self._render_log:
            out.append(entry.copy())
        return out^

    def teardown_log(mut self) -> List[String]:
        """The shutdown event sequence (RT-030/RT-031): cancel-token,
        handlers-joined, input-cancel + input-joined/input-timeout,
        renderer-stop, terminal-restore — preceded by final-render on the
        graceful path (RT-009) and by nothing on kill (RT-010). Resize and
        profile handling (RT-004's internal steps) is logged here too."""

        var out = List[String]()
        for entry in self._teardown_log:
            out.append(entry.copy())
        return out^

    # ------------------------------------------------------------------
    # Internals
    # ------------------------------------------------------------------

    def _set_state(mut self, state: Int):
        ctrl_lock(self._ctrl)
        ctrl_store(self._ctrl, CTRL_W_STATE, state)
        ctrl_unlock(self._ctrl)

    def _spawn_reader(mut self) raises:
        """(Re)arm the scripted input reader: refill the raw ctx (which
        also resets the done/delivered cells), spawn the thread (all
        pointer plumbing is C-level; see src/tea/input.mojo)."""

        # Drain leftovers from a previous run.
        while True:
            var leftover = self._input_queue.try_pop()
            if leftover is None:
                break
        fill_input_words(
            self._input_words,
            self._input_data_fds[0],
            self._input_cancel_fds[0],
            self._input_mode,
            self._input_events.copy(),
        )
        try:
            _ = write_fd(
                2,
                "[sp] mode_word="
                + String(Int(self._input_words[unsafe_offset=2]))
                + " field_mode="
                + String(self._input_mode)
                + "\n",
            )
        except e:
            pass
        var slots: SlotsPtr = (
            self._input_slots_alloc.unsafe_ptr()
            .unsafe_origin_cast[MutUntrackedOrigin]()
            .unsafe_bitcast[WordsPtr]()
        )
        slots[unsafe_offset=0] = (
            Pointer(to=self._input_queue)
            .unsafe_origin_cast[MutUntrackedOrigin]()
            .unsafe_bitcast[I64]()
        )
        slots[unsafe_offset=1] = self._input_words
        self._input_tid = spawn_input_thread(slots)
        self._input_running = True

    def _cancel_reader(mut self, wait: Bool):
        """RT-031's input step: write the cancel pipe, then wait for the
        read loop up to 500 ms (skipped when killed). An unresponsive
        reader is leaked (RT-029/RT-032)."""

        self._teardown_log.append("input-cancel")
        try:
            _ = write_fd(self._input_cancel_fds[1], "x")
        except e:
            pass
        if not wait:
            self._teardown_log.append("input-leaked")
            return
        var deadline = now_ns() + Int(READ_LOOP_WAIT_MS) * 1_000_000
        while True:
            # The done cell is a raw word in the input ctx (written by the
            # reader thread): raw pointer loads refresh where a struct
            # field load was observed cached across iterations.
            var d = Int(self._input_words[unsafe_offset=INPUT_W_DONE])
            if d != 0:
                break
            if now_ns() > deadline:
                break
            sleep(0.005)
        if Int(self._input_words[unsafe_offset=INPUT_W_DONE]) != 0:
            try:
                join_input_thread(self._input_tid)
            except e:
                pass
            self._teardown_log.append("input-joined")
        else:
            # RT-032: the 500 ms wait timed out; leak the reader.
            self._teardown_log.append("input-timeout")
        self._input_running = False

    def _shutdown(mut self, graceful: Bool):
        """RT-030/RT-031: idempotent, ordered shutdown."""

        ctrl_lock(self._ctrl)
        var already = ctrl_load(self._ctrl, CTRL_W_SHUTDOWN_DONE) == 1
        ctrl_store(self._ctrl, CTRL_W_SHUTDOWN_DONE, 1)
        ctrl_unlock(self._ctrl)
        if already:
            return
        self._teardown_log.append("cancel-token")
        self._teardown_log.append("handlers-joined")
        if self._input_running:
            self._cancel_reader(wait=not self.is_killed())
        else:
            self._teardown_log.append("input-none")
        if graceful:
            if self._use_renderer:
                try:
                    # RT-116: the query buffer is flushed on restore.
                    self._renderer.w_out += self._query_buf
                    self._query_buf = String()
                    self._renderer.close()
                except:
                    pass
            self._teardown_log.append("renderer-stop:final-flush")
        else:
            self._teardown_log.append("renderer-stop:skip")
        if self._fd_raw:
            try:
                restore(self._fd_in, self._fd_termios)
            except:
                pass
            self._fd_raw = False
        self._teardown_log.append("terminal-restore")

    def _external_cancelled(mut self) -> Bool:
        if self._external_cancel is None:
            return False
        return ctrl_token_is_cancelled(self._external_cancel.value().copy())

    def _aborted(mut self) -> Bool:
        """Kill or external cancel observed (checked between cmd children
        and each loop iteration)."""

        if self.is_killed():
            return True
        return self._external_cancelled()

    def _execute_cmd(mut self, var cmd: Cmd[Self.A]) raises:
        """Run one returned command inline (the D2 data-commands; the
        dispatcher semantics RT-034..RT-042 are W3.2's). Batch/sequence
        children are checked for kill/cancel between executions so
        shutdown never waits on outstanding work (RT-028/RT-029). Tick is
        a stopgap inline sleep + TickMsg (W3.2 owns real timers)."""

        if cmd.is_none():
            return
        if cmd.is_emit():
            var e = cmd^.take_emit()
            _ = self._msgs.push(e.msg.copy())
            return
        if cmd.is_raw():
            # RT-116: Cmd-leaf query/raw commands queue like queue_raw.
            self.queue_raw(cmd.raw_seq())
            return
        if cmd.is_quit():
            var q = Msg[Self.A].quit(0)
            _ = self._msgs.push(q^)
            return
        if cmd.is_tick():
            # Stopgap: blocks the loop for the delay (module docstring).
            var t = cmd^.take_tick()
            sleep(t.delay_s)
            var m = Msg[Self.A].tick(now_ns())
            _ = self._msgs.push(m^)
            return
        if cmd.is_every():
            # Stopgap like tick: block until the scheduled wall-clock fire
            # time, then deliver one TickMsg carrying it (RT-044).
            var ev = cmd^.take_every()
            var remaining_ns = ev.deadline_ns - wall_ns()
            if remaining_ns > 0:
                sleep(Float64(remaining_ns) / 1_000_000_000.0)
            var m = Msg[Self.A].tick(ev.deadline_ns)
            _ = self._msgs.push(m^)
            return
        if cmd.is_batch() or cmd.is_sequence():
            var items: List[Cmd[Self.A].Item]
            if cmd.is_batch():
                var b = cmd^.take_batch()
                items = b.items.copy()
            else:
                var s = cmd^.take_sequence()
                items = s.items.copy()
            self._execute_items(items^)
            return

    def _execute_items(mut self, var items: List[Cmd[Self.A].Item]) raises:
        """Run a batch/sequence token list in order; a nested group (marked
        by GroupCmd..EndCmd) runs to completion before the next sibling
        (RT-040). Kill/cancel is checked between children (RT-029)."""
        var i = 0
        while i < len(items):
            if self._aborted():
                return  # RT-029: drop the remaining children
            var tok = items[i].copy()
            if tok.isa[GroupCmd]():
                var depth = 1
                var j = i + 1
                while j < len(items) and depth > 0:
                    var probe = items[j].copy()
                    if probe.isa[GroupCmd]():
                        depth += 1
                    elif probe.isa[EndCmd]():
                        depth -= 1
                    j += 1
                if depth != 0:
                    raise Error("unbalanced GroupCmd in command items")
                var inner = List[Cmd[Self.A].Item]()
                for k in range(i + 1, j - 1):
                    inner.append(items[k].copy())
                self._execute_items(inner^)
                i = j
                continue
            if tok.isa[EndCmd]():
                raise Error("unmatched EndCmd in command items")
            var leaf_cmd = Cmd[Self.A].from_leaf(tok^)
            self._execute_cmd(leaf_cmd^)
            i += 1

    def _translate_input(mut self, ev: InputEvent):
        """RT-004's translate step: input event -> Msg, pushed into the
        message queue so it flows through the identical pipeline. A reader
        error (RT-033) becomes pending: upstream routes read errors
        through a separate error channel, so input that was already
        delivered ahead of the error still reaches update first."""

        if ev.kind == INPUT_KEY:
            var m = Msg[Self.A].key(ev.a)
            _ = self._msgs.push(m^)
        elif ev.kind == INPUT_WINDOW:
            var m = Msg[Self.A].window(ev.a, ev.b)
            _ = self._msgs.push(m^)
        elif ev.kind == INPUT_MODE_REPORT:
            var m = Msg[Self.A].mode_report(ev.a, ev.b)
            _ = self._msgs.push(m^)
        elif ev.kind == INPUT_FOCUS:
            var m = Msg[Self.A].focus(ev.a != 0)
            _ = self._msgs.push(m^)
        elif ev.kind == INPUT_MOUSE:
            var m = Msg[Self.A].mouse(
                ev.a, ev.b & 0xFFFF, (ev.b >> 16) & 0xFF, (ev.b >> 24) & 0xFF
            )
            _ = self._msgs.push(m^)
        elif ev.kind == INPUT_CURSOR_POSITION:
            var m = Msg[Self.A].cursor_position(ev.a, ev.b)
            _ = self._msgs.push(m^)
        elif ev.kind == INPUT_KEYBOARD_ENHANCEMENTS:
            var m = Msg[Self.A].keyboard_enhancements(ev.a)
            _ = self._msgs.push(m^)
        elif ev.kind == INPUT_PASTE:
            var m = Msg[Self.A].paste(self._text(ev.a))
            _ = self._msgs.push(m^)
        elif ev.kind == INPUT_CLIPBOARD:
            var sel = String("c")
            if ev.b == 112:
                sel = String("p")
            var m = Msg[Self.A].clipboard(self._text(ev.a), sel^)
            _ = self._msgs.push(m^)
        elif ev.kind == INPUT_BACKGROUND_COLOR:
            var m = Msg[Self.A].background_color(
                (ev.a >> 16) & 0xFF, (ev.a >> 8) & 0xFF, ev.a & 0xFF
            )
            _ = self._msgs.push(m^)
        elif ev.kind == INPUT_FOREGROUND_COLOR:
            var m = Msg[Self.A].foreground_color(
                (ev.a >> 16) & 0xFF, (ev.a >> 8) & 0xFF, ev.a & 0xFF
            )
            _ = self._msgs.push(m^)
        elif ev.kind == INPUT_CURSOR_COLOR:
            var m = Msg[Self.A].cursor_color(
                (ev.a >> 16) & 0xFF, (ev.a >> 8) & 0xFF, ev.a & 0xFF
            )
            _ = self._msgs.push(m^)
        elif ev.kind == INPUT_CAPABILITY:
            var m = Msg[Self.A].capability(self._text(ev.a))
            _ = self._msgs.push(m^)
        elif ev.kind == INPUT_TERMINAL_VERSION:
            var m = Msg[Self.A].terminal_version(self._text(ev.a))
            _ = self._msgs.push(m^)
        elif ev.kind == INPUT_PROGRAM_STATUS_SUPPORT:
            var m = Msg[Self.A].program_status_support(ev.a != 0)
            _ = self._msgs.push(m^)
        else:
            # INPUT_ERROR: the reader died; ev.a is the error-text index.
            self._read_error_idx = ev.a
            self._pending_read_error = True

    def _text(self, idx: Int) -> String:
        if idx >= 0 and idx < len(self._input_texts):
            return self._input_texts[idx].copy()
        return String()

    def _flush_frame(mut self, closing: Bool) raises -> Bool:
        """One frame tick (RT-150): the query/raw buffer goes out first,
        then the renderer flushes; returns whether the renderer drew."""
        if len(self._query_buf.bytes()) > 0:
            self._renderer.w_out += self._query_buf
            self._query_buf = String()
        return self._renderer.flush(closing)

    def _draw(mut self, view: String, closing: Bool, immediate: Bool = False) raises:
        """Hand the view to the cursed renderer (RT-118: render only
        stores). The frame ticker flushes it on the next tick; the first
        frame and the final one (closing) flush at once."""
        if not self._use_renderer:
            return
        var v = View(view)
        v.on_mouse = self._mouse_tag.copy()
        self._renderer.render(v^)
        if closing or immediate:
            _ = self._flush_frame(closing)

    def _pump_ticker(mut self) raises:
        """Advance the frame ticker with the real clock (RT-150..RT-153):
        a wake resumes a parked ticker realigned to its frame boundaries;
        a due tick flushes queries then the renderer."""
        if not self._use_renderer:
            return
        var now = now_ns()
        if self._ticker.wake_pending():
            self._ticker.resume(now)
            self._teardown_log.append("ticker-resume")
        elif self._ticker.due(now):
            var drew = self._flush_frame(False)
            self._ticker.fire(now, drew)
            if self._ticker.parked():
                self._teardown_log.append("ticker-park")

    def set_on_mouse(mut self, tag: String, var cmd: Cmd[Self.A]):
        """RT-101: attach `View.OnMouse` to every view this Program draws.
        The handler is the string `tag` plus the Cmd it yields; when a mouse
        message arrives and the last flushed view carries `tag`, the Cmd is
        executed and the mouse message still reaches update (upstream
        order). An empty tag clears it. Call before `run` or from the loop
        thread."""
        self._mouse_tag = tag.copy()
        self._mouse_cmd = cmd^

    def queue_raw(mut self, s: String):
        """RT-116: queue raw bytes/query sequences in the output buffer
        (flushed on the next render tick and on restore) and wake a parked
        renderer. Call from the loop thread (or before `run`)."""
        self._query_buf += s
        self._ticker.wake()

    def request_background_color(mut self):
        self.queue_raw(request_background_color_seq())

    def request_foreground_color(mut self):
        self.queue_raw(request_foreground_color_seq())

    def request_cursor_color(mut self):
        self.queue_raw(request_cursor_color_seq())

    def request_cursor_position(mut self):
        self.queue_raw(request_cursor_position_seq())

    def request_terminal_version(mut self):
        self.queue_raw(request_terminal_version_seq())

    def request_capability(mut self, name: String):
        self.queue_raw(request_capability_seq(name))

    def request_program_status_support(mut self):
        self.queue_raw(request_program_status_support_seq())

    def read_clipboard(mut self):
        self.queue_raw(read_clipboard_seq())

    def read_primary_clipboard(mut self):
        self.queue_raw(read_primary_clipboard_seq())

    def set_clipboard(mut self, s: String):
        self.queue_raw(set_clipboard_seq(s))

    def set_primary_clipboard(mut self, s: String):
        self.queue_raw(set_primary_clipboard_seq(s))

    def output(mut self) -> String:
        """Bytes the cursed renderer wrote so far (RT-160; empty unless
        `render_output`)."""
        return self._renderer.take_output()

    def _push_term_events(mut self, events: List[Event]):
        """Convert decoded tui.term events to Msgs (RT-100)."""
        for ev in events:
            if ev.kind == EVENT_KEY_PRESS:
                var m = Msg[Self.A].key(ev.key.code)
                _ = self._msgs.push(m^)
            elif ev.kind == EVENT_PASTE:
                var m = Msg[Self.A].paste(ev.text.copy())
                _ = self._msgs.push(m^)
            elif ev.kind == EVENT_FOCUS or ev.kind == EVENT_BLUR:
                var m = Msg[Self.A].focus(ev.kind == EVENT_FOCUS)
                _ = self._msgs.push(m^)
            elif (
                ev.kind == EVENT_MOUSE_CLICK
                or ev.kind == EVENT_MOUSE_RELEASE
                or ev.kind == EVENT_MOUSE_WHEEL
                or ev.kind == EVENT_MOUSE_MOTION
            ):
                var action = MOUSE_PRESS
                if ev.kind == EVENT_MOUSE_RELEASE:
                    action = MOUSE_RELEASE
                elif ev.kind == EVENT_MOUSE_WHEEL:
                    action = MOUSE_WHEEL
                elif ev.kind == EVENT_MOUSE_MOTION:
                    action = MOUSE_MOTION
                var m = Msg[Self.A].mouse(
                    ev.mouse.x, ev.mouse.y, ev.mouse.button, action
                )
                _ = self._msgs.push(m^)

    def _scan_fd_buf(mut self, expired: Bool):
        var res = self._fd_scanner.scan(self._fd_buf, expired)
        var consumed = res[0]
        self._push_term_events(res[1])
        if consumed > 0:
            var rest = List[UInt8]()
            for i in range(consumed, len(self._fd_buf)):
                rest.append(self._fd_buf[i])
            self._fd_buf = rest^
        if len(self._fd_buf) > 0:
            if self._fd_hold_since == 0:
                self._fd_hold_since = now_ns()
        else:
            self._fd_hold_since = 0

    def _pump_fd_input(mut self) raises:
        """Non-blocking read of the real input fd (issue #369): bytes ->
        EventScanner -> Msgs. A possibly-incomplete sequence is held until
        more bytes arrive or the 50 ms escape timeout re-scans it expired."""
        if self._fd_in < 0 or self._fd_eof:
            return
        if poll_fd(self._fd_in, 0) > 0:
            var got = read_fd(self._fd_in, self._fd_buf)
            if got == 0:
                self._fd_eof = True
                self._scan_fd_buf(True)
                return
            self._scan_fd_buf(False)
        elif len(self._fd_buf) > 0 and now_ns() - self._fd_hold_since > 50_000_000:
            self._scan_fd_buf(True)

    def _drain_input(mut self) raises:
        """Move every available input event through translation."""
        self._pump_fd_input()

        while True:
            var maybe = self._input_queue.try_pop()
            if maybe is None:
                return
            var ev = maybe.value().copy()
            self._translate_input(ev)

    def _process_msg[
        M: Movable & Deinitable,
        FUpdate: (def(mut M, var Msg[Self.A]) raises -> Cmd[Self.A]),
        FView: (def(M) raises -> String),
        FFilter: (def(mut M, var Msg[Self.A]) raises -> Optional[Msg[Self.A]]),
    ](
        mut self,
        mut model: M,
        var msg: Msg[Self.A],
        update_fn: FUpdate,
        view_fn: FView,
        filter_fn: FFilter,
    ) raises -> Int:
        """The per-message pipeline (RT-004): drop implausible
        WindowSizeMsg, apply the filter, handle internally, update,
        execute the returned command, then view. Returns the loop exit
        code."""

        # RT-004/RT-099: implausible sizes are dropped before the filter.
        if msg.is_window():
            var w = msg^.take_window()
            if not is_plausible_window_size(w.width, w.height):
                return EXIT_NONE
            var wm = Msg[Self.A].window(w.width, w.height)
            msg = wm^
        # RT-020/RT-097: the filter sees every surviving message (it can
        # veto even QuitMsg) and its return replaces the message.
        var filtered = filter_fn(model, msg.copy())
        if filtered is None:
            return EXIT_NONE
        msg = filtered.take()
        # RT-006: QuitMsg and InterruptMsg are consumed without reaching
        # update; every other system message is delivered after internal
        # handling.
        if msg.is_quit():
            return EXIT_QUIT
        if msg.is_interrupt():
            return EXIT_INTERRUPT
        # Internal handling before delivery (RT-004): renderer seams.
        if msg.is_window():
            var w = msg^.take_window()
            self._teardown_log.append(
                "resize " + String(w.width) + "x" + String(w.height)
            )
            if self._use_renderer:
                self._renderer.resize(w.width, w.height)
            var wm = Msg[Self.A].window(w.width, w.height)
            msg = wm^
        elif msg.is_mode_report():
            # RT-104/RT-105: the renderer reacts before update sees it.
            var mr = msg.copy().take_system().unwrap[ModeReportMsg]()
            self._teardown_log.append(
                "mode-report " + String(mr.mode) + "=" + String(mr.value)
            )
            if self._use_renderer and mr.is_private:
                self._renderer.handle_mode_report(mr.mode, mr.value)
        elif msg.is_mouse():
            # RT-102: mouse events route through the last flushed view's
            # handler (never a pending, unflushed view).
            if self._use_renderer:
                var tag = self._renderer.mouse_handler()
                self._teardown_log.append("mouse-handler " + tag)
                if tag.byte_length() > 0 and tag == self._mouse_tag:
                    self._execute_cmd(self._mouse_cmd.copy())
        elif msg.is_color_profile():
            var sys = msg^.take_system()
            var cp = sys^.unwrap[ColorProfileMsg]()
            self._teardown_log.append("profile " + String(cp.profile))
            self._profile_now = cp.profile
            if self._use_renderer:
                # RT-107: the renderer's profile updates before update.
                self._renderer.set_color_profile(cp.profile)
            var cpm = Msg[Self.A].color_profile(cp.profile)
            msg = cpm^
        # RT-152: any processed message is activity that wakes a parked
        # renderer.
        self._ticker.wake()
        # RT-103: a capability reply "RGB"/"Tc" upgrades the profile.
        if msg.is_capability():
            var cap = msg.copy().take_system().unwrap[CapabilityMsg]()
            var upgraded = profile_after_capability(self._profile_now, cap.content)
            if upgraded != self._profile_now:
                self._profile_now = upgraded
                var cpm = Msg[Self.A].color_profile(upgraded)
                _ = self._msgs.push(cpm^)
        # RT-006/RT-005: deliver, then view after every update.
        var cmd = update_fn(model, msg^)
        self._execute_cmd(cmd^)
        var view = view_fn(model)
        self._draw(view, False)
        self._render_log.append(view^)
        return EXIT_NONE

    # ------------------------------------------------------------------
    # The run loop
    # ------------------------------------------------------------------

    def _run_impl[
        M: Movable & Deinitable,
        FInit: (def(mut M) raises -> Cmd[Self.A]),
        FUpdate: (def(mut M, var Msg[Self.A]) raises -> Cmd[Self.A]),
        FView: (def(M) raises -> String),
        FFilter: (def(mut M, var Msg[Self.A]) raises -> Optional[Msg[Self.A]]),
    ](
        mut self,
        var model: Optional[M],
        init_fn: FInit,
        update_fn: FUpdate,
        view_fn: FView,
        filter_fn: FFilter,
    ) raises -> RunResult[M]:
        # RT-001: no model -> pinned error, terminal untouched.
        if model is None:
            return RunResult[M](
                model=Optional[M](None),
                run_error=Optional[RunError](run_error_nil_model()),
            )
        var m = model.take()

        # RT-012/RT-013 token generation: the first run keeps the
        # construction token (a pre-run kill is honored); every later run
        # gets a fresh one (kills between runs were no-ops).
        ctrl_lock(self._ctrl)
        var first_run = ctrl_load(self._ctrl, CTRL_W_RUNS) == 0
        ctrl_store(self._ctrl, CTRL_W_RUNS, ctrl_load(self._ctrl, CTRL_W_RUNS) + 1)
        if not first_run:
            ctrl_store(self._ctrl, CTRL_W_KILLED, 0)
            ctrl_store(self._ctrl, CTRL_W_QUITTING, 0)
            ctrl_store(self._ctrl, CTRL_W_SHUTDOWN_DONE, 0)
            self._pending_read_error = False
        ctrl_unlock(self._ctrl)
        if not first_run:
            # RT-017: anything that slipped in after the previous run
            # finished is drained (sends after exit are no-ops).
            while True:
                var leftover = self._msgs.try_pop()
                if leftover is None:
                    break

        # RT-013: killed before this run started -> ErrProgramKilled now.
        if self.is_killed():
            self._set_state(PROGRAM_DONE)
            return RunResult[M](
                model=Optional[M](m^),
                run_error=Optional[RunError](run_error_killed()),
            )

        # Setup (RT-002: init runs after the reader and render seam start).
        self._set_state(PROGRAM_RUNNING)
        if self._use_renderer:
            # RT-160: no tty -> no raw mode; size from the options.
            self._renderer = CursedRenderer(
                _term_environ(self._environ.copy()),
                self._window_size[0],
                self._window_size[1],
            )
            self._renderer.set_no_input(True)
            self._renderer.set_optimizations(False, False, True)
            self._renderer.start()
            self._ticker = FrameTicker(self._fps, now_ns())
        if self._input_enabled:
            self._spawn_reader()
        if self._fd_in >= 0 and is_terminal(self._fd_in):
            self._fd_termios = make_raw(self._fd_in)
            self._fd_raw = True

        # RT-007: startup messages (independent sends; order among them is
        # not guaranteed — the golden sorts).
        var profile = self._profile
        if profile == 0:
            profile = detect_color_profile(_term_environ(self._environ.copy()), False)
        self._profile_now = profile
        _ = self._msgs.push(Msg[Self.A].color_profile(profile))
        _ = self._msgs.push(
            Msg[Self.A].window(self._window_size[0], self._window_size[1])
        )
        _ = self._msgs.push(Msg[Self.A].env(self._environ.copy()))

        # RT-002: init exactly once per run, its command dispatched
        # (inline — the observable is its messages flowing through the
        # loop).
        var init_cmd = init_fn(m)

        # RT-003: the initial view renders once, before any message.
        var initial_view = view_fn(m)
        self._draw(initial_view, False, True)
        self._render_log.append(initial_view^)

        # RT-019: quit during initialization -> graceful return.
        ctrl_lock(self._ctrl)
        var quitting_early = ctrl_load(self._ctrl, CTRL_W_QUITTING) == 1
        ctrl_unlock(self._ctrl)

        var exit_code = EXIT_QUIT
        if not quitting_early:
            self._execute_cmd(init_cmd^)
            # The event loop (RT-008: one message at a time, main thread
            # only). try_pop + main-thread sleep pacing instead of
            # pop_wait: the queue condvar's timed wait overshoots ~100x
            # when a foreign thread runs concurrently (W3.1 probe
            # finding; decision doc), while main-thread sleep is exact.
            var deadline_ns = now_ns() + Int(RUN_DEADLINE_S * 1_000_000_000.0)
            while True:
                if self._aborted():
                    exit_code = EXIT_QUIT  # the error is decided below
                    break
                # A foreign quit() sets the ctrl word; synthesize the
                # QuitMsg here (main thread) so it flows through the
                # normal path — the filter can veto it (RT-020).
                ctrl_lock(self._ctrl)
                var quit_requested = ctrl_load(self._ctrl, CTRL_W_QUITTING) == 1
                if quit_requested:
                    ctrl_store(self._ctrl, CTRL_W_QUITTING, 0)
                ctrl_unlock(self._ctrl)
                if quit_requested:
                    var qm = Msg[Self.A].quit(0)
                    _ = self._msgs.push(qm^)
                self._drain_input()
                self._pump_ticker()
                var maybe = self._msgs.try_pop()
                if maybe is not None:
                    var msg = maybe.value().copy()
                    exit_code = self._process_msg[M, FUpdate, FView, FFilter](
                        m, msg^, update_fn, view_fn, filter_fn
                    )
                    if exit_code != EXIT_NONE:
                        break
                elif now_ns() > deadline_ns:
                    self._teardown_log.append("run-deadline-exceeded")
                    exit_code = EXIT_QUIT
                    break
                else:
                    # RT-033: a pending reader error ends the run only
                    # once the queue is empty — every message queued ahead
                    # of the error (including input translated just before
                    # it) gets processed first.
                    if self._pending_read_error:
                        exit_code = EXIT_READ_ERROR
                        break
                    sleep(0.002)

        # Decide the run error (RT-023..RT-026, RT-033).
        var err: Optional[RunError] = Optional[RunError](None)
        var graceful = False
        if exit_code == EXIT_READ_ERROR:
            var text = ""
            if self._read_error_idx < len(self._input_error_texts):
                text = self._input_error_texts[self._read_error_idx].copy()
            err = Optional[RunError](run_error_read_error(text))
        elif self.is_killed():
            err = Optional[RunError](run_error_killed())
        elif self._external_cancelled():
            err = Optional[RunError](run_error_context_canceled())
        elif exit_code == EXIT_INTERRUPT:
            err = Optional[RunError](run_error_interrupted())
        else:
            # EXIT_QUIT without kill/cancel: graceful (RT-023).
            graceful = True

        # RT-009/RT-010: the final render happens only on the graceful
        # path, before shutdown (so before terminal-restore).
        if graceful:
            var final_view = view_fn(m)
            self._draw(final_view, True)
            self._render_log.append(final_view^)
            self._teardown_log.append("final-render")

        self._shutdown(graceful)
        self._set_state(PROGRAM_DONE)
        return RunResult[M](model=Optional[M](m^), run_error=err^)

    def run[
        M: Movable & Deinitable,
        FInit: (def(mut M) raises -> Cmd[Self.A]),
        FUpdate: (def(mut M, var Msg[Self.A]) raises -> Cmd[Self.A]),
        FView: (def(M) raises -> String),
    ](
        mut self,
        var model: Optional[M],
        init_fn: FInit,
        update_fn: FUpdate,
        view_fn: FView,
    ) raises -> RunResult[M]:
        """Run the program (RT-001..RT-033). The model arrives as
        `Optional` (Go allows a nil initial model; RT-001 pins that error)
        and is returned on every exit path (RT-011)."""

        return self._run_impl[M, FInit, FUpdate, FView](
            model^,
            init_fn,
            update_fn,
            view_fn,
            _passthrough_filter[M, Self.A],
        )

    def run_with_filter[
        M: Movable & Deinitable,
        FInit: (def(mut M) raises -> Cmd[Self.A]),
        FUpdate: (def(mut M, var Msg[Self.A]) raises -> Cmd[Self.A]),
        FView: (def(M) raises -> String),
        FFilter: (def(mut M, var Msg[Self.A]) raises -> Optional[Msg[Self.A]]),
    ](
        mut self,
        var model: Optional[M],
        init_fn: FInit,
        update_fn: FUpdate,
        view_fn: FView,
        filter_fn: FFilter,
    ) raises -> RunResult[M]:
        """Run with a message filter (RT-097/RT-098's seam; RT-020 needs
        it: `quit()` goes through the filter and can be vetoed)."""

        return self._run_impl[M, FInit, FUpdate, FView](
            model^, init_fn, update_fn, view_fn, filter_fn
        )
