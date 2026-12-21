"""tui.tea.terminal — tty session, window size, exec (task W3.4, spec 02
§4.4/§4.5).

Upstream (read for behaviour only): bubbletea@6b30ecf tty.go
(`fallbackDimensions`, `checkResize`, `initInputReader`, `suspend`,
`restoreTerminalState`), tea.go (`releaseTerminal`, `RestoreTerminal`,
initial size at `Run`), exec.go (`exec`), screen.go
(`isPlausibleWindowSize`), and x/term `GetSize` (the ioctl lives in
tui.term.tty; this module owns the runtime policy around it).

Layering: tui.tea drives a real tty through tui.term.tty (detection, raw
mode, poll/read/write, pty fixtures) and owns the *program-facing*
behaviour: the ignore-signals latch around release/restore, the cancel
reader that makes a pending input read interruptible, queued output that
is flushed at the right points, the window-size policy (initial query,
$COLUMNS/$LINES fallback, 80x24 default, plausibility filter), and the
exec subprocess flow.

The generic `Program` loop is wave 3.1; per the W0.2 spike finding
(generic value flow is unsafe across modules) the canonical event loop
lives in the application/test module and composes the pieces exported
here (see tests/test_w34_exec.mojo for the exec sequence and
tests/test_w34_window_size.mojo for the resize sequence).

Message mapping: SIGINT -> `Msg.interrupt()`, SIGTERM -> `Msg.quit()`,
resize -> `Msg.window(w, h)` (RT-064/RT-068/RT-072). `ExecResult` is
returned to the caller, which wraps it in its own app message — the
ExecCallback of upstream becomes a plain return value (D2 closures are
app-local).
"""

from std.collections import List
from std.ffi import c_int, external_call
from std.memory import Pointer, stack_allocation
from std.sys import CompilationTarget
from std.time import perf_counter_ns

from tui.gocompat.hexb64 import base64_std_encode, hex_encode_upper
from tui.term.renderer import TerminalRenderer
from tui.term.tty import (
    TermiosState,
    close_fd,
    drain_fd,
    is_terminal,
    make_raw,
    pipe_fds,
    restore as termios_restore,
    window_size_fd,
    write_fd,
)
from tui.tea.ffi import RawCond, RawMutex, VoidPtr
from tui.tea.signals import SignalBroker

comptime I64 = Scalar[DType.int64]
comptime I32 = Scalar[DType.int32]
comptime I16 = Scalar[DType.int16]
comptime U8 = Scalar[DType.uint8]
comptime C_NULL = Optional[VoidPtr](None)

comptime O_RDONLY = 0
comptime PROT_RW = 3
comptime MAP_PRIVATE = 0x02
comptime MAP_ANON = 0x1000 if CompilationTarget.is_macos() else 0x20
comptime PAGE_BYTES = 4096

# --- window-size policy (screen.go / tty.go) --------------------------------

comptime DEFAULT_WIDTH = 80
comptime DEFAULT_HEIGHT = 24
comptime MAX_WINDOW_DIMENSION = 4096
comptime MAX_WINDOW_CELLS = 1 << 20


@fieldwise_init
struct WindowSize(Copyable, Movable):
    var width: Int
    var height: Int


def is_plausible_window_size(width: Int, height: Int) -> Bool:
    """RT-072 (screen.go `isPlausibleWindowSize`): negative dims, any dim
    over 4096, or more than 1<<20 cells is dropped before filter and
    update ever see the message."""
    if width < 0 or height < 0:
        return False
    if width > MAX_WINDOW_DIMENSION or height > MAX_WINDOW_DIMENSION:
        return False
    return width * height <= MAX_WINDOW_CELLS


def parse_positive_int(s: String) -> Optional[Int]:
    """`strconv.Atoi` with a >0 guard (RT-070): empty, non-numeric, or
    non-positive answers are misses."""
    if s.byte_length() == 0:
        return Optional[Int](None)
    var value = 0
    for b in s.bytes():
        if b < UInt8(0x30) or b > UInt8(0x39):
            return Optional[Int](None)
        value = value * 10 + Int(b) - 0x30
    if value <= 0:
        return Optional[Int](None)
    return Optional[Int](value)


def fallback_dimensions(
    var width: Int, var height: Int, columns: String, lines: String
) raises -> Tuple[Int, Int]:
    """RT-070 (tty.go): non-positive queried dims fall back to
    $COLUMNS/$LINES (when a positive integer) else 80x24. The env values
    are passed in — upstream reads them from the *program* environ
    (p.environ), which is wave 3.1; tests read the process env with
    `getenv_str`."""
    if width <= 0:
        var cols = parse_positive_int(columns)
        if cols is not None:
            width = cols[]
        else:
            width = DEFAULT_WIDTH
    if height <= 0:
        var rows = parse_positive_int(lines)
        if rows is not None:
            height = rows[]
        else:
            height = DEFAULT_HEIGHT
    return (width, height)


def _fill_cstr(buf: Pointer[mut=True, U8, MutUntrackedOrigin], s: String):
    """Write `s` NUL-terminated into `buf` (which must live in the
    *caller's* frame: a stack buffer returned from a helper dangles —
    its frame dies before the FFI call that consumes the pointer runs,
    which the W3.4 probes caught as creat/open returning EFAULT)."""
    var k = 0
    for b in s.bytes():
        buf[unsafe_offset=k] = b
        k += 1
    buf[unsafe_offset=k] = UInt8(0)


def getenv_str(name: String) raises -> String:
    """`getenv(3)` as an owned String ("" when unset)."""
    var nbuf = stack_allocation[8, I64]()  # 64 bytes
    var nbuf_u8 = nbuf.unsafe_bitcast[U8]()
    _fill_cstr(nbuf_u8, name)
    var got = external_call[
        "getenv", Optional[Pointer[mut=True, U8, MutUntrackedOrigin]]
    ](nbuf_u8)
    if got is None:
        return String()
    var out = List[UInt8]()
    var i = 0
    while True:
        var c = Int(got[][unsafe_offset=i])
        if c == 0:
            break
        out.append(UInt8(c))
        i += 1
    return String(unsafe_from_utf8=Span[UInt8](out))


def setenv_str(name: String, value: String) raises:
    """`setenv(3)` (test fixtures: COLUMNS/LINES)."""
    var nbuf = stack_allocation[8, I64]()
    var vbuf = stack_allocation[8, I64]()
    var nbuf_u8 = nbuf.unsafe_bitcast[U8]()
    var vbuf_u8 = vbuf.unsafe_bitcast[U8]()
    _fill_cstr(nbuf_u8, name)
    _fill_cstr(vbuf_u8, value)
    _ = external_call["setenv", c_int](nbuf_u8, vbuf_u8, c_int(1))


def unsetenv_str(name: String) raises:
    """`unsetenv(3)` (test fixtures)."""
    var nbuf = stack_allocation[8, I64]()
    var nbuf_u8 = nbuf.unsafe_bitcast[U8]()
    _fill_cstr(nbuf_u8, name)
    _ = external_call["unsetenv", c_int](nbuf_u8)


def write_outcome_file(path: String, text: String) raises:
    """Create/replace `path` with `text` (creat(2) + write(2) + close).
    Test-harness plumbing: the suspend child reports through a file
    because its stdout is the pty under test."""
    var pbuf = stack_allocation[8, I64]()
    var pbuf_u8 = pbuf.unsafe_bitcast[U8]()
    _fill_cstr(pbuf_u8, path)
    var fd = external_call["creat", c_int](pbuf_u8, c_int(0o644))
    if fd < 0:
        raise Error("tui.tea.terminal: cannot create " + path)
    _ = write_fd(Int(fd), text)
    close_fd(Int(fd))


def read_file_str(path: String) raises -> String:
    """Read a small file fully (open O_RDONLY + drain); the parent side
    of the suspend test reads the child's outcome file with it."""
    var pbuf = stack_allocation[8, I64]()
    var pbuf_u8 = pbuf.unsafe_bitcast[U8]()
    _fill_cstr(pbuf_u8, path)
    var fd = external_call["open", c_int](pbuf_u8, c_int(O_RDONLY))
    if fd < 0:
        raise Error("tui.tea.terminal: cannot open " + path)
    var text = drain_fd(Int(fd), 1000)
    close_fd(Int(fd))
    return text^


def query_initial_size(
    output_fd: Int, output_is_tty: Bool, var fallback: WindowSize
) raises -> WindowSize:
    """RT-069/RT-070/RT-071/RT-073 (tea.go `Run` initial size):

    - non-tty output: report the configured (WithWindowSize) dims as-is
      (default 0x0) — RT-073;
    - tty output: query the tty; a query failure raises (RT-071: the
      caller aborts run() after restoring the terminal); non-positive
      dims fall back to $COLUMNS/$LINES else 80x24 — RT-070.
    """
    if not output_is_tty:
        return fallback^
    var queried = window_size_fd(output_fd)
    var sized = fallback_dimensions(
        queried[0], queried[1], getenv_str("COLUMNS"), getenv_str("LINES")
    )
    return WindowSize(width=sized[0], height=sized[1])


def check_resize(output_fd: Int, output_is_tty: Bool) raises -> Optional[WindowSize]:
    """RT-068 (signals_unix.go `listenForResize` -> `checkResize`): on
    SIGWINCH, if the output is a tty, re-query the size (with the
    $COLUMNS/$LINES fallback); no listener and no message otherwise.
    Plausibility filtering (RT-072) happens in `apply_window_size`."""
    if not output_is_tty:
        return Optional[WindowSize](None)
    var queried = window_size_fd(output_fd)
    var sized = fallback_dimensions(
        queried[0], queried[1], getenv_str("COLUMNS"), getenv_str("LINES")
    )
    return Optional[WindowSize](WindowSize(width=sized[0], height=sized[1]))


def apply_window_size(
    mut renderer: TerminalRenderer, width: Int, height: Int
) -> Optional[WindowSize]:
    """RT-072 + RT-074: the event-loop step for a WindowSizeMsg — drop
    implausible sizes before filter/update, then resize the renderer
    (W1.10 `TerminalRenderer.resize` latches the erase/repaint and
    invalidates the cursor model, i.e. marks the view stale) *before*
    `update` sees the message. Returns the size to deliver, or None when
    dropped."""
    if not is_plausible_window_size(width, height):
        return Optional[WindowSize](None)
    renderer.resize(width, height)
    return Optional[WindowSize](WindowSize(width=width, height=height))


# --- two-descriptor poll (cancel reader wake) -------------------------------


comptime POLLIN = 1


def poll2_fds(a: Int, b: Int, timeout_ms: Int) raises -> Int:
    """`poll(2)` on two fds for POLLIN: bit 0 set = `a` readable, bit 1
    set = `b` readable (0 = timeout). The cancel reader's read loop
    polls (input_fd, cancel_pipe_read) so `cancel()` interrupts a
    pending read."""
    var pfd = stack_allocation[2, I64]()
    var i32v = pfd.unsafe_bitcast[I32]()
    i32v[unsafe_offset=0] = I32(a)
    i32v[unsafe_offset=2] = I32(b)
    var i16v = pfd.unsafe_bitcast[I16]()
    i16v[unsafe_offset=2] = I16(POLLIN)
    i16v[unsafe_offset=3] = I16(0)
    i16v[unsafe_offset=6] = I16(POLLIN)
    i16v[unsafe_offset=7] = I16(0)
    var rc = external_call["poll", c_int](
        pfd.unsafe_bitcast[I64](), c_int(2), c_int(timeout_ms)
    )
    if rc < 0:
        raise Error("tui.tea.terminal: poll failed")
    var out = 0
    if i16v[unsafe_offset=3] != I16(0):
        out |= 1
    if i16v[unsafe_offset=7] != I16(0):
        out |= 2
    return out


# --- cancel reader (ultraviolet cancelreader; RT-057/RT-058/RT-060) ---------


struct CancelReader:
    """An interruptible input read: a cancel pipe plus a done latch.

    The read loop (application-local thread, W3.1/W3.6) polls
    (input_fd, cancel_r) with `poll2_fds` and reads whichever woke;
    `cancel()` writes a byte so a pending poll returns immediately;
    `mark_done()` latches the loop's exit; `wait_done` bounds the
    shutdown wait (upstream waits 500 ms, tea.go `waitForReadLoop`);
    `close()` releases both pipe fds — release/restore cycles must close
    the old reader or the fds leak every cycle (RT-060, upstream
    TestReleaseRestoreTerminalClosesCancelReader).

    Owns a mutex/cond pair: pinned where created (re-init in place with
    `reinit`, never reassigned).
    """

    var _r: Int
    var _w: Int
    var _lock: RawMutex
    var _cond: RawCond
    var _done: Bool

    def __init__(out self):
        # disabled reader: no fds, already done (RT-057: no reader when
        # input is disabled — release never waits on it).
        self._r = -1
        self._w = -1
        self._lock = RawMutex()
        self._cond = RawCond()
        self._done = True

    def _open(mut self) raises:
        var fds = pipe_fds()
        self._r = fds[0]
        self._w = fds[1]
        self._lock.lock()
        self._done = False
        self._lock.unlock()

    def reinit(mut self) raises:
        """Close the previous pipe pair (RT-060: no fd leak across
        release/restore cycles) and open a fresh one."""
        self.close()
        self._open()

    def active(mut self) -> Bool:
        self._lock.lock()
        var v = self._r >= 0
        self._lock.unlock()
        return v

    def fds(mut self) -> Tuple[Int, Int]:
        self._lock.lock()
        var r = self._r
        var w = self._w
        self._lock.unlock()
        return (r, w)

    def cancel(mut self):
        """Interrupt a pending poll on the read loop (one-byte write(2)
        to the cancel pipe)."""
        self._lock.lock()
        var w = self._w
        self._lock.unlock()
        if w < 0:
            return
        var buf = stack_allocation[1, I64]()
        var bu8 = buf.unsafe_bitcast[U8]()
        bu8[unsafe_offset=0] = UInt8(1)
        _ = external_call["write", Int](c_int(w), buf.unsafe_bitcast[I64](), 1)

    def mark_done(mut self):
        """The read loop's exit latch (its `defer close(readLoopDone)`)."""
        self._lock.lock()
        self._done = True
        self._lock.unlock()
        self._cond.broadcast()

    def wait_done(mut self, timeout_s: Float64) -> Bool:
        """Wait up to `timeout_s` for the read loop to finish (upstream's
        500 ms bound, tea.go `waitForReadLoop`). True when it exited."""
        var deadline_ns = perf_counter_ns() + Int(timeout_s * 1_000_000_000.0)
        self._lock.lock()
        while True:
            if self._done:
                self._lock.unlock()
                return True
            var remaining_ns = deadline_ns - perf_counter_ns()
            if remaining_ns <= 0:
                self._lock.unlock()
                return False
            self._cond.wait_timeout(self._lock, Float64(remaining_ns) / 1_000_000_000.0)

    def close(mut self):
        """Release both pipe fds (RT-060)."""
        self._lock.lock()
        var r = self._r
        var w = self._w
        self._r = -1
        self._w = -1
        self._done = True
        self._lock.unlock()
        self._cond.broadcast()
        if r >= 0:
            close_fd(r)
        if w >= 0:
            close_fd(w)


# --- the tty session (tea.go program state) ---------------------------------


struct TerminalSession:
    """The program's tty: descriptors, raw-mode state, queued output and
    the cancel reader (tea.go `initInput`/`initInputReader`/
    `restoreTerminalState`).

    Pinned where created (owns a mutex/cond pair through CancelReader).
    The generic Program loop (wave 3.1) composes `release`/`restore`/
    `exec_process` around its own event queue; the sequences are exactly
    the ones tests/test_w34_exec.mojo runs.
    """

    var input_fd: Int
    var output_fd: Int
    var input_is_tty: Bool
    var output_is_tty: Bool
    var saved_input: TermiosState
    var has_saved_input: Bool
    var raw_active: Bool
    var released: Bool
    var pending_out: String
    var reader: CancelReader

    def __init__(out self, input_fd: Int, output_fd: Int) raises:
        """`initInput` (tty_unix.go): detect tty-ness, enter raw mode on a
        tty input (snapshot kept for restore). input_fd < 0 means input
        disabled: no cancel reader is created (RT-057)."""
        self.input_fd = input_fd
        self.output_fd = output_fd
        self.input_is_tty = input_fd >= 0 and is_terminal(input_fd)
        self.output_is_tty = output_fd >= 0 and is_terminal(output_fd)
        self.saved_input = TermiosState()
        self.has_saved_input = False
        self.raw_active = False
        self.released = False
        self.pending_out = String()
        self.reader = CancelReader()
        if self.input_is_tty:
            self.saved_input = make_raw(input_fd)
            self.has_saved_input = True
            self.raw_active = True
        if input_fd >= 0:
            self.reader._open()

    def queue_out(mut self, text: String):
        """Queue terminal commands for the next flush (upstream flushes
        queued commands through the renderer; until wave 3.7's cursed
        renderer the queue lives here)."""
        self.pending_out += text

    def flush(mut self):
        """Write queued output; errors are dropped (upstream `_ = p.flush()`)."""
        if self.pending_out.byte_length() == 0:
            return
        try:
            _ = write_fd(self.output_fd, self.pending_out)
        except:
            pass
        self.pending_out = String()

    def release(mut self, mut broker: SignalBroker) raises:
        """RT-058 (tea.go `releaseTerminal`): set ignore-signals, cancel
        the input reader and bound-wait its read loop (skip both when
        input is disabled — RT-057), stop the renderer with a final
        flush of queued output, restore the tty state. The caller blanks
        the view *before* this so the flush cannot leak it (RT-056)."""
        broker.set_ignore_signals(True)
        if self.reader.active():
            self.reader.cancel()
            _ = self.reader.wait_done(0.5)
        self.flush()
        if self.raw_active and self.has_saved_input:
            termios_restore(self.input_fd, self.saved_input)
            self.raw_active = False
        self.released = True

    def restore(mut self, mut broker: SignalBroker) raises -> Optional[WindowSize]:
        """RT-059 (tea.go `RestoreTerminal`): clear ignore-signals,
        re-enter raw mode, re-initialize the input reader (closing the
        old cancel reader's fds first — RT-060), re-check the size (the
        output may have been resized while another process owned the
        terminal), then flush queued output. Returns the new size to
        deliver as a WindowSizeMsg, or None (non-tty output: no size
        events, RT-068/RT-073)."""
        broker.set_ignore_signals(False)
        if self.input_is_tty and not self.raw_active:
            self.saved_input = make_raw(self.input_fd)
            self.has_saved_input = True
            self.raw_active = True
        if self.input_fd >= 0:
            self.reader.reinit()
        self.released = False
        var size = check_resize(self.output_fd, self.output_is_tty)
        self.flush()
        return size^

    def close(mut self):
        """Tear down: release the cancel reader fds."""
        self.reader.close()


# --- exec (exec.go) ----------------------------------------------------------


comptime POSIX_SPAWN_SETPGROUP = 0x0001


@fieldwise_init
struct ExecResult(Copyable, Movable):
    """The outcome of `exec_process` (upstream's ExecCallback error):
    `error` is "" for success. `exit_code` is the child's exit status
    (-1 when the spawn itself failed); `exit_signal` is the signal that
    killed the child, 0 if none."""

    var exit_code: Int
    var exit_signal: Int
    var error: String


def _mmap_rw() raises -> VoidPtr:
    var page = external_call["mmap", VoidPtr](
        C_NULL,
        c_int(PAGE_BYTES),
        c_int(PROT_RW),
        c_int(MAP_PRIVATE | MAP_ANON),
        c_int(-1),
        c_int(0),
    )
    if page == _mmap_failed():
        raise Error("tui.tea.terminal: spawn page mmap failed")
    return page^


def _mmap_failed() -> VoidPtr:
    return external_call["mmap", VoidPtr](
        C_NULL,
        c_int(0),
        c_int(PROT_RW),
        c_int(MAP_PRIVATE | MAP_ANON),
        c_int(-1),
        c_int(0),
    )


def _munmap(page: VoidPtr):
    _ = external_call["munmap", c_int](page, c_int(PAGE_BYTES))


def _put_cstr(mut arena: List[UInt8], s: String) -> Int:
    """Append `s` NUL-terminated to the arena; returns its offset."""
    var off = len(arena)
    for b in s.bytes():
        arena.append(b)
    arena.append(UInt8(0))
    return off


def spawn_process(
    path: String,
    argv: List[String],
    env: List[String],
    stdin_fd: Int,
    stdout_fd: Int,
    new_pgroup: Bool,
) raises -> Int:
    """posix_spawn with the wiring exec needs: stdin/stdout dup2'd to
    the given fds (stderr inherited — upstream attaches the process
    stderr the same way), optionally in a new process group (the suspend
    test child must be isolated from the test runner's group). Returns
    the child pid.

    The argv/envp arrays are built in mmap'd pages (stable addresses;
    the string arena in one page, the pointer array in another so both
    can be passed directly — Mojo pointers cannot be offset). envp is
    `env` exactly: upstream inherits `os.Environ()` through the program
    environ; passing envp=NULL gives the child an *empty* environment
    (verified in the W3.4 probes), so callers pass the environment they
    want the child to see.
    """
    # arena page: path first (offset 0 -> the page pointer doubles as
    # the char* path argument), then argv strings, then env strings
    var arena = List[UInt8]()
    var path_off = _put_cstr(arena, path)
    var argv_offs = List[Int]()
    for i in range(len(argv)):
        argv_offs.append(_put_cstr(arena, argv[i]))
    var env_offs = List[Int]()
    for i in range(len(env)):
        env_offs.append(_put_cstr(arena, env[i]))

    var arena_page = _mmap_rw()
    var arena_bytes = arena_page.unsafe_bitcast[U8]()
    var arena_i64 = arena_page.unsafe_bitcast[I64]()
    var arena_addr = Int(arena_page.unsafe_bitcast[Int]())
    for i in range(len(arena)):
        arena_bytes[unsafe_offset=i] = arena[i]

    # argv array page: [path, argv..., NULL] as raw addresses
    var argv_page = _mmap_rw()
    var argv_i64 = argv_page.unsafe_bitcast[I64]()
    argv_i64[unsafe_offset=0] = Int64(arena_addr + path_off)
    for i in range(len(argv)):
        argv_i64[unsafe_offset=1 + i] = Int64(arena_addr + argv_offs[i])
    argv_i64[unsafe_offset=1 + len(argv)] = 0

    # env array page: [env..., NULL] (empty env -> [NULL]: empty child env)
    var env_page = _mmap_rw()
    var env_i64 = env_page.unsafe_bitcast[I64]()
    for i in range(len(env)):
        env_i64[unsafe_offset=i] = Int64(arena_addr + env_offs[i])
    env_i64[unsafe_offset=len(env)] = 0

    # file actions: dup2 stdin/stdout; /dev/null for a disabled stdin
    # (upstream leaves a nil Stdin, and exec.Cmd substitutes /dev/null)
    var fap = stack_allocation[32, I64]()
    var fap_i64 = fap.unsafe_bitcast[I64]()
    for i in range(32):
        fap_i64[unsafe_offset=i] = 0
    _ = external_call["posix_spawn_file_actions_init", c_int](fap.unsafe_bitcast[I64]())
    if stdin_fd >= 0:
        _ = external_call["posix_spawn_file_actions_adddup2", c_int](
            fap.unsafe_bitcast[I64](), c_int(stdin_fd), c_int(0)
        )
    else:
        var devnull_buf = stack_allocation[8, I64]()
        var devnull_u8 = devnull_buf.unsafe_bitcast[U8]()
        _fill_cstr(devnull_u8, "/dev/null")
        _ = external_call["posix_spawn_file_actions_addopen", c_int](
            fap.unsafe_bitcast[I64](),
            c_int(0),
            devnull_u8,
            c_int(O_RDONLY),
            c_int(0),
        )
    _ = external_call["posix_spawn_file_actions_adddup2", c_int](
        fap.unsafe_bitcast[I64](), c_int(stdout_fd), c_int(1)
    )

    # attributes: optional process-group isolation
    var attr = stack_allocation[64, I64]()  # 512 bytes, > any posix_spawnattr_t
    var attr_i64 = attr.unsafe_bitcast[I64]()
    for i in range(64):
        attr_i64[unsafe_offset=i] = 0
    _ = external_call["posix_spawnattr_init", c_int](attr.unsafe_bitcast[I64]())
    if new_pgroup:
        _ = external_call["posix_spawnattr_setpgroup", c_int](
            attr.unsafe_bitcast[I64](), c_int(0)
        )
        _ = external_call["posix_spawnattr_setflags", c_int](
            attr.unsafe_bitcast[I64](), Scalar[DType.int16](POSIX_SPAWN_SETPGROUP)
        )

    var pidp = stack_allocation[1, I32]()
    var rc = external_call["posix_spawn", c_int](
        pidp.unsafe_bitcast[I32](),
        arena_page.unsafe_bitcast[U8](),
        fap.unsafe_bitcast[I64](),
        attr.unsafe_bitcast[I64](),
        argv_page.unsafe_bitcast[I64](),
        env_page.unsafe_bitcast[I64](),
    )
    # the kernel consumed its copies of the arrays during the call
    _munmap(arena_page)
    _munmap(argv_page)
    _munmap(env_page)
    if rc != 0:
        raise Error("tui.tea.terminal: posix_spawn failed with code " + String(rc))
    return Int(pidp[unsafe_offset=0])


def wait_process(pid: Int) raises -> ExecResult:
    """`waitpid(2)` (no WUNTRACED): decode the exit status the way Go's
    `*exec.ExitError` reports it."""
    var statusp = stack_allocation[1, I32]()
    var rc = external_call["waitpid", c_int](
        c_int(pid), statusp.unsafe_bitcast[I32](), c_int(0)
    )
    if rc < 0:
        raise Error("tui.tea.terminal: waitpid failed")
    var status = Int(statusp[unsafe_offset=0])
    var signal = status & 0x7F
    if signal == 0:
        var code = (status >> 8) & 0xFF
        if code == 0:
            return ExecResult(exit_code=0, exit_signal=0, error=String())
        return ExecResult(
            exit_code=code, exit_signal=0, error="exit status " + String(code)
        )
    return ExecResult(
        exit_code=-1, exit_signal=signal, error="signal: " + String(signal)
    )


def exec_process(
    mut session: TerminalSession,
    mut broker: SignalBroker,
    path: String,
    argv: List[String],
    env: List[String],
) raises -> ExecResult:
    """RT-053..RT-055 (exec.go `Program.exec`): release the terminal
    (view blanked by the caller first — RT-056), run the subprocess with
    program input/output attached and stderr inherited, restore the
    terminal, and report the outcome (the caller turns it into the app's
    exec-finished message).

    - RT-054: if the release fails, abort: no subprocess runs; the
      error is reported and the session stays released (the caller's
      run() restores in its own exit path).
    - RT-055: if the subprocess fails (non-zero exit / signal / spawn
      error), still try to restore the terminal and report the run
      error.
    """
    # release (RT-058 sequence)
    try:
        session.release(broker)
    except e:
        return ExecResult(
            exit_code=-1,
            exit_signal=0,
            error="exec: terminal release failed: " + String(e),
        )

    # run the subprocess
    var run_err = ""
    var result = ExecResult(exit_code=-1, exit_signal=0, error=String())
    try:
        var pid = spawn_process(
            path, argv, env, session.input_fd, session.output_fd, False
        )
        result = wait_process(pid)
        if result.error.byte_length() > 0:
            run_err = result.error
    except e:
        run_err = "exec: " + String(e)

    # restore (RT-059 sequence) — even after a failed run (RT-055)
    var restore_err = ""
    try:
        _ = session.restore(broker)
    except e:
        restore_err = "exec: terminal restore failed: " + String(e)

    if run_err.byte_length() > 0:
        return ExecResult(
            exit_code=result.exit_code,
            exit_signal=result.exit_signal,
            error=run_err,
        )
    return ExecResult(
        exit_code=result.exit_code,
        exit_signal=result.exit_signal,
        error=restore_err,
    )


# ---------------------------------------------------------------------------
# OSC 52 clipboard sequences (RT-109, RT-110)
# ---------------------------------------------------------------------------


def _osc52(selection: String, payload: String) -> String:
    return "\x1b]52;" + selection + ";" + payload + "\x07"


def set_clipboard_seq(s: String) -> String:
    """RT-109: write `s` to the system clipboard ('c')."""
    return _osc52("c", base64_std_encode(List[UInt8](s.as_bytes())))


def set_primary_clipboard_seq(s: String) -> String:
    """RT-109: write `s` to the primary selection ('p')."""
    return _osc52("p", base64_std_encode(List[UInt8](s.as_bytes())))


def read_clipboard_seq() -> String:
    """RT-110: query the system clipboard; the reply is a ClipboardMsg."""
    return _osc52("c", "?")


def read_primary_clipboard_seq() -> String:
    """RT-110: query the primary selection."""
    return _osc52("p", "?")


# ---------------------------------------------------------------------------
# Terminal queries (RT-111 .. RT-115); bytes from tests/goldens/bubbletea/query
# ---------------------------------------------------------------------------


def request_background_color_seq() -> String:
    return "\x1b]11;?\x07"


def request_foreground_color_seq() -> String:
    return "\x1b]10;?\x07"


def request_cursor_color_seq() -> String:
    return "\x1b]12;?\x07"


def request_cursor_position_seq() -> String:
    """RT-112: DSR 6 (CPR)."""
    return "\x1b[6n"


def request_terminal_version_seq() -> String:
    """RT-113: XTVERSION."""
    return "\x1b[>q"


def request_capability_seq(name: String) -> String:
    """RT-114: XTGETTCAP with the hex-encoded capability name."""
    return "\x1bP+q" + hex_encode_upper(List[UInt8](name.as_bytes())) + "\x1b\\"


def request_program_status_support_seq() -> String:
    """RT-115: the OSC 7501 support query."""
    return "\x1b]7501;?\x07"
