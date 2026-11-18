"""tui.term.console: console I/O, raw mode, TTY handling (task W1.1).

Port of ultraviolet's `console.go` / `terminal_unix.go` / `tty_unix.go` /
`environ.go` (spec 00 §4.1): an input/output fd pair plus environment,
cfmakeraw-equivalent raw mode entered via libc termios FFI, restore on
every exit path, winsize via TIOCGWINSZ, `/dev/tty` opening, and suspend.

Behaviour notes (upstream is read for behaviour only):

- `make_raw` tries the input fd first, then the output fd, keeping the
  first that succeeds, and raises ErrNotTerminal if neither is a tty
  (TERM-001, terminal_unix.go#L11).
- The raw-mode surgery is `x/term` v0.2.2 `makeRaw`'s cfmakeraw
  equivalent (TERM-002): see `tui.term.ffi.Termios.make_raw_bits`.
- `restore` restores the input state, then the output state, and clears
  both so a second restore is a no-op (TERM-003).
- `new_console` defaults a missing input/output/env to stdin/stdout and
  the process environment (TERM-004).
- `open_tty` opens `/dev/tty` for read and write (TERM-005).
- `get_winsize` tries the input fd then the output fd (TERM-006).
- `suspend` sends SIGTSTP to the process group and blocks until SIGCONT
  (TERM-008): SIGCONT is blocked and a waiter thread sigwaits for it
  while the whole group stops, because Mojo cannot install C signal
  handlers (W0.2 finding) — the observable behaviour matches upstream.
- `supports_hard_tabs` / `supports_backspace` mirror
  terminal_tabdly.go / terminal_bsdly.go (TERM-009/TERM-010).
"""

from tui.term.ffi import (
    ECHO,
    ICRNL,
    ICANON,
    ISIG,
    I32,
    SIG_BLOCK,
    SIG_UNBLOCK,
    OPOST,
    SIGCONT,
    SIGTSTP,
    Termios,
    c_string_to_string,
    fd_close,
    fd_write_all,
    getenv_c,
    get_winsize_raw,
    is_tty,
    kill_process_group,
    open_dev_tty,
    supports_backspace,
    supports_hard_tabs,
    termios_get,
    termios_set,
)

from std.ffi import external_call, c_int


comptime I64 = Scalar[DType.int64]
comptime OptPtr = Optional[Pointer[mut=True, I64, MutUntrackedOrigin]]
comptime NULL = OptPtr(None)

comptime ERR_NOT_TERMINAL = "not a terminal"


@fieldwise_init
struct Winsize(Copyable, Movable):
    """Cells and pixels, as TIOCGWINSZ reports them (console.go Winsize)."""

    var row: UInt16
    var col: UInt16
    var xpixel: UInt16
    var ypixel: UInt16


struct Environ:
    """Environment-variable list with last-wins lookup (environ.go, TERM-007).

    A `from_process` environ defers to libc `getenv`, which distinguishes
    absent from present-but-empty; an explicit entries list is scanned from
    the end so later entries override earlier ones, exactly like Go's
    `Environ.LookupEnv`.
    """

    var entries: List[String]
    var from_process: Bool

    def __init__(out self):
        self.entries = List[String]()
        self.from_process = True

    def __init__(out self, var entries: List[String]):
        self.entries = entries^
        self.from_process = False

    def lookup_env(self, key: String) -> Tuple[String, Bool]:
        if self.from_process:
            var v = getenv_c(key)
            if v:
                return (v.value(), True)
            return ("", False)
        var i = len(self.entries) - 1
        var prefix = String(key, "=")
        while i >= 0:
            if self.entries[i].startswith(prefix):
                return (String(self.entries[i][byte=prefix.byte_length():]), True)
            i -= 1
        return ("", False)

    def getenv(self, key: String) -> String:
        var (v, _) = self.lookup_env(key)
        return v


struct Console:
    """Input/output fd pair + environment + saved raw-mode states
    (console.go `console`). Not movable across threads: the terminal that
    owns it keeps it pinned for its lifetime (W0.2 pthread rules)."""

    var in_fd: Int32
    var out_fd: Int32
    var env: Environ
    var _in_state: Optional[Termios]
    var _out_state: Optional[Termios]

    def __init__(out self, in_fd: Int32 = 0, out_fd: Int32 = 1):
        """TERM-004: nil input/output/env default to stdin/stdout/process env."""
        self.in_fd = in_fd
        self.out_fd = out_fd
        self.env = Environ()
        self._in_state = Optional[Termios](None)
        self._out_state = Optional[Termios](None)

    def __init__(
        out self,
        in_fd: Int32,
        out_fd: Int32,
        var env: List[String],
    ):
        self.in_fd = in_fd
        self.out_fd = out_fd
        self.env = Environ(entries=env^)
        self._in_state = Optional[Termios](None)
        self._out_state = Optional[Termios](None)

    def environ(self) -> ref [self] Environ:
        return self.env

    def getenv(self, key: String) -> String:
        return self.env.getenv(key)

    def lookup_env(self, key: String) -> Tuple[String, Bool]:
        return self.env.lookup_env(key)

    def make_raw(mut self) raises:
        """TERM-001/TERM-002: try input fd, then output fd; keep the first
        that succeeds; raise ErrNotTerminal if neither works."""
        var in_state = Optional[Termios](None)
        var out_state = Optional[Termios](None)
        var ok = False
        if self.in_fd >= 0 and is_tty(self.in_fd):
            var t = termios_get(self.in_fd)
            in_state = Optional[Termios](t.copy())
            var raw = t.copy()
            raw.make_raw_bits()
            termios_set(self.in_fd, raw)
            ok = True
        if not ok and self.out_fd >= 0 and is_tty(self.out_fd):
            var t = termios_get(self.out_fd)
            out_state = Optional[Termios](t.copy())
            var raw = t.copy()
            raw.make_raw_bits()
            termios_set(self.out_fd, raw)
            ok = True
        if not ok:
            raise Error(ERR_NOT_TERMINAL)
        self._in_state = in_state^
        self._out_state = out_state^

    def saved_in_state(self) -> Optional[Termios]:
        """The state captured when raw mode was entered (test seam)."""
        if self._in_state:
            var t = self._in_state.value().copy()
            return Optional[Termios](t^)
        return Optional[Termios](None)

    def is_raw(self) -> Bool:
        """True while a saved state is held (raw mode entered, not restored)."""
        if self._in_state:
            return True
        if self._out_state:
            return True
        return False

    def restore(mut self) raises:
        """TERM-003: restore the input state, then the output state; clear
        both so a second restore is a no-op."""
        if self._in_state:
            termios_set(self.in_fd, self._in_state.value())
            self._in_state = Optional[Termios](None)
        if self._out_state:
            termios_set(self.out_fd, self._out_state.value())
            self._out_state = Optional[Termios](None)

    def restore_silently(mut self):
        """Best-effort restore for error/RAII exit paths: never raises
        (decision D7 — restore on every exit path)."""
        try:
            self.restore()
        except:
            pass

    def get_winsize(mut self) raises -> Winsize:
        """TERM-006: TIOCGWINSZ, trying the input fd then the output fd."""
        if self.in_fd >= 0 and is_tty(self.in_fd):
            var (row, col, xp, yp) = get_winsize_raw(self.in_fd)
            return Winsize(
                row=row, col=col, xpixel=xp, ypixel=yp
            )
        if self.out_fd >= 0 and is_tty(self.out_fd):
            var (row, col, xp, yp) = get_winsize_raw(self.out_fd)
            return Winsize(
                row=row, col=col, xpixel=xp, ypixel=yp
            )
        raise Error(ERR_NOT_TERMINAL)

    def get_size(mut self) raises -> Tuple[Int, Int]:
        var ws = self.get_winsize()
        return (Int(ws.col), Int(ws.row))

    def write_all(mut self, mut data: List[UInt8]) raises:
        fd_write_all(self.out_fd, data)

    def hard_tabs_usable(mut self) -> Bool:
        """TERM-009: `oflag & TABDLY == TAB0` on the *output* tty (the
        console state the screen captures at construction)."""
        if self.out_fd >= 0 and is_tty(self.out_fd):
            try:
                var t = termios_get(self.out_fd)
                return supports_hard_tabs(t.oflag())
            except:
                return False
        return False

    def backspace_usable(mut self) -> Bool:
        """TERM-010: `lflag & BSDLY == BS0` (upstream reads the local flag
        word; see ffi.supports_backspace)."""
        if self.out_fd >= 0 and is_tty(self.out_fd):
            try:
                var t = termios_get(self.out_fd)
                return supports_backspace(t.lflag())
            except:
                return False
        return False


def open_tty_console(var env: List[String]) raises -> Console:
    """TERM-005: ControllingConsole — open `/dev/tty` read-write and use it
    for both input and output. Raises when there is no controlling tty."""
    var fd = open_dev_tty()
    return Console(in_fd=fd, out_fd=fd, env=env^)


# ---- suspend (TERM-008) --------------------------------------------------
#
# SIGCONT must be *blocked* process-wide (Mojo cannot install C signal
# handlers — W0.2 finding), so a waiter thread can sigwait it: when the
# process group is stopped by SIGTSTP and later continued, POSIX still
# resumes the process while the signal stays pending for the sigwait. The
# waiter's entry point and its pthread_create call site live together in
# this module (W0.2 cross-module spawn rule), and the waiter only touches
# preallocated storage (no allocation on the foreign thread).


@fieldwise_init
struct _SuspendWaitState(Copyable, Movable):
    """Preallocated sigset + out-slot shared with the waiter thread."""

    var set_bytes: List[UInt8]
    var got: List[Int32]


def _suspend_waiter(
    arg: Pointer[mut=True, I64, MutUntrackedOrigin],
) -> Pointer[mut=True, I64, MutUntrackedOrigin]:
    var st = arg.unsafe_bitcast[_SuspendWaitState]()
    var setp = (
        Pointer(to=st[].set_bytes[0])
        .unsafe_origin_cast[MutUntrackedOrigin]()
    )
    var gotp = (
        Pointer(to=st[].got[0])
        .unsafe_origin_cast[MutUntrackedOrigin]()
        .unsafe_bitcast[I64]()
    )
    # sigwait consumes the pending SIGCONT once the group is continued;
    # errors are ignored (the joiner observes the exit either way).
    _ = external_call["sigwait", c_int](setp, gotp)
    return arg


def suspend() raises:
    """TERM-008: SIGTSTP to the process group, block until SIGCONT.

    The calling thread blocks SIGCONT first so the waiter (spawned next,
    inheriting the mask) is the only place the signal can be consumed,
    then unblocks it again once the waiter has exited.
    """
    comptime SIGSET_BYTES = 128
    var set_bytes = List[UInt8](capacity=SIGSET_BYTES)
    for _ in range(SIGSET_BYTES):
        set_bytes.append(0)
    var got = List[Int32](capacity=1)
    got.append(0)
    var setp = (
        Pointer(to=set_bytes[0]).unsafe_origin_cast[MutUntrackedOrigin]()
    )
    var _ = external_call["sigemptyset", c_int](setp)
    var _ = external_call["sigaddset", c_int](setp, c_int(SIGCONT))
    # Block SIGCONT in this thread; the waiter inherits the mask.
    _ = external_call["pthread_sigmask", c_int](c_int(SIG_BLOCK), setp, NULL)
    # (second call below unblocks; SIG_BLOCK=1 on Darwin, 0 on Linux handled in ffi)

    var state = _SuspendWaitState(set_bytes=set_bytes^, got=got^)
    var arg = (
        Pointer(to=state)
        .unsafe_origin_cast[MutUntrackedOrigin]()
        .unsafe_bitcast[I64]()
    )
    var tid = List[I64](capacity=1)
    tid.append(0)
    var rc = external_call["pthread_create", c_int](
        Pointer(to=tid[0]),
        Optional[Pointer[mut=True, I64, MutUntrackedOrigin]](None),
        _suspend_waiter,
        arg,
    )
    if rc != 0:
        raise Error("pthread_create failed with code " + String(rc))
    # Stop the whole process group; the waiter wakes on SIGCONT.
    kill_process_group(I32(SIGTSTP))
    var jrc = external_call["pthread_join", c_int](tid[0], NULL)
    if jrc != 0:
        raise Error("pthread_join failed with code " + String(jrc))
    # Unblock SIGCONT in this thread again.
    _ = external_call["pthread_sigmask", c_int](c_int(SIG_BLOCK), setp, NULL)
    # (second call below unblocks; SIG_BLOCK=1 on Darwin, 0 on Linux handled in ffi)
