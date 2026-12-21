"""tui.tea.panics: panic catching, the error slot and the stderr report
(02-runtime §4.6; README D7; task W3.5).

Upstream maps panics onto two mechanisms:

1. A buffered error channel `p.errs` of capacity 1: a panicking `Update`,
   `View`, `Init` or Cmd goroutine sends `ErrProgramPanic` with a
   non-blocking `select` (`tea.go` recoverFromPanic/recoverFromGoPanic), so
   concurrent panics produce exactly one error and one shutdown (RT-079).
2. `recoverFromPanic` writes the report to stderr and restores the
   terminal (RT-077, RT-081).

Mojo has no `recover()`; per D7/RT-082 a "panic" is an `Error` raised out
of model/Cmd code. The catching pattern for the concrete (application- or
test-owned) event loop is therefore:

    # RT-079: first panic wins; the slot never blocks the raising thread.
    if slot.try_set(panic_msg):
        # this thread won the slot: it owns the single shutdown
        guard.restore()            # RT-081: terminal restored
        write_panic_report(2, msg, stack)   # RT-077
        return err_program_killed_panic()   # RT-076

with the loop calling model code inside `try` only when
`options.catch_panics` is set (RT-080: otherwise the raise propagates and
the terminal is deliberately left unrestored).

Adaptations (Mojo 1.2, recorded for the summary):

- The slot stores the message in preallocated bytes: producer threads
  never allocate or free (W0.2 spike finding: foreign-thread deallocation
  is unsafe), so `try_set` is a bounded memcpy under a mutex.
- Upstream writes the report from the panicking goroutine; the port lets
  the slot winner (any thread that can safely write) produce it — the
  bytes are identical (RT-077 pins the format, not the writer).
- Mojo 1.2 has no `debug.Stack()`; the stack portion of the report is the
  CRLF-converted string the caller supplies (empty at runtime today). The
  `\n -> \r\n` conversion itself is implemented and tested (RT-077).
"""

from std.ffi import external_call, c_int
from std.memory import Pointer, Allocation, alloc, dealloc, Layout

from tui.term.tty import write_fd, read_fd

from tui.tea.ffi import (
    CharPtr,
    RawMutex,
    getenv,
    unix_seconds,
)
from tui.tea.errors import err_program_killed_panic


comptime PANIC_SLOT_BYTES = 256
comptime U8 = Scalar[DType.uint8]


# ---------------------------------------------------------------------------
# RT-079: the capacity-1, non-blocking error slot


struct PanicSlot:
    """The `p.errs` channel: one error slot, first sender wins.

    Pinned where it is created (it owns a mutex and its byte storage, like
    `MsgQueue`); every method is safe to call from any thread, and
    `try_set` never allocates, frees, or blocks, so a panicking command
    thread can always record its panic and exit (RT-079: concurrent
    panics -> exactly one error, one shutdown).

    Messages longer than 255 bytes are truncated; the slot only feeds the
    stderr report, and upstream's slot carries no payload at all (it sends
    the `ErrProgramPanic` sentinel).
    """

    var _mutex: RawMutex
    var _alloc: Allocation[Scalar[DType.uint8]]
    var _bytes: Pointer[mut=True, U8, MutUntrackedOrigin]
    var _len: Int
    var _set: Bool

    def __init__(out self):
        self._mutex = RawMutex()
        self._alloc = alloc(Layout[Scalar[DType.uint8]](length=PANIC_SLOT_BYTES))
        self._bytes = (
            self._alloc.unsafe_ptr()
            .unsafe_origin_cast[MutUntrackedOrigin]()
            .unsafe_bitcast[U8]()
        )
        self._len = 0
        self._set = False

    def __deinit__(deinit self):
        dealloc(self._alloc^)

    def try_set(mut self, msg: String) -> Bool:
        """Record one panic message; `False` (no-op) if the slot is full.

        The upstream shape is `select { case p.errs <- err: default: }`:
        non-blocking, capacity 1, so N concurrent panics yield exactly one
        recorded error (RT-079).
        """
        self._mutex.lock()
        if self._set:
            self._mutex.unlock()
            return False
        var n = msg.byte_length()
        if n > PANIC_SLOT_BYTES:
            n = PANIC_SLOT_BYTES
        var i = 0
        for b in msg.bytes():
            if i >= n:
                break
            self._bytes[unsafe_offset=i] = b
            i += 1
        self._len = n
        self._set = True
        self._mutex.unlock()
        return True

    def is_set(mut self) -> Bool:
        self._mutex.lock()
        var s = self._set
        self._mutex.unlock()
        return s

    def take_msg(mut self) -> Optional[String]:
        """Move the recorded message out (consumer side); `None` if unset.

        Runs on the loop thread, so building the String may allocate.
        """
        self._mutex.lock()
        if not self._set:
            self._mutex.unlock()
            return Optional[String](None)
        var out = List[UInt8](capacity=self._len)
        for i in range(self._len):
            out.append(self._bytes[unsafe_offset=i])
        self._set = False
        self._len = 0
        self._mutex.unlock()
        return Optional[String](String(unsafe_from_utf8=Span[UInt8](out)))


# ---------------------------------------------------------------------------
# RT-077: the stderr report


def _to_crlf(s: String) -> String:
    """`strings.ReplaceAll(s, "\\n", "\\r\\n")`."""
    return s.replace("\n", "\r\n")


def panic_report(msg: String, stack: String) -> String:
    """The exact stderr report bytes for a caught panic (RT-077).

    Upstream (`tea.go` recoverFromPanic):

        rec := strings.ReplaceAll(fmt.Sprintf("%s", r), "\n", "\r\n")
        fmt.Fprintf(os.Stderr, "Caught panic:\r\n\r\n%s\r\n\r\nRestoring terminal...\r\n\r\n", rec)
        stack := strings.ReplaceAll(fmt.Sprintf("%s\n", debug.Stack()), "\n", "\r\n")
        fmt.Fprint(os.Stderr, stack)

    Note the message itself is CRLF-converted too (goldens
    lifecycle/panic.json "multiline": `line one\nline two` prints as
    `line one\r\nline two`), and a trailing `\n` is appended to the stack
    before conversion.
    """
    var rec = _to_crlf(msg)
    var head = "Caught panic:\r\n\r\n" + rec + "\r\n\r\nRestoring terminal...\r\n\r\n"
    var stack_crlf = _to_crlf(stack + "\n")
    return head + stack_crlf


def write_panic_report(fd: Int, msg: String, stack: String) raises:
    """Write the RT-077 report to `fd` (2 = stderr, the upstream target)."""
    _ = write_fd(fd, panic_report(msg, stack))


# ---------------------------------------------------------------------------
# RT-078: the TEA_DEBUG panic log


def parse_bool(s: String) -> Optional[Bool]:
    """`strconv.ParseBool` for the TEA_DEBUG check: accepts 1/t/T/true/
    TRUE/True and 0/f/F/false/FALSE/False, else None (parse error)."""
    if s == "1" or s == "t" or s == "T" or s == "true" or s == "TRUE" or s == "True":
        return Optional[Bool](True)
    if s == "0" or s == "f" or s == "F" or s == "false" or s == "FALSE" or s == "False":
        return Optional[Bool](False)
    return Optional[Bool](None)


def tea_debug_enabled() -> Bool:
    """`TEA_DEBUG` parses as true (RT-078)."""
    var v = getenv("TEA_DEBUG")
    if v is None:
        return False
    var parsed = parse_bool(v.value())
    if parsed is None:
        return False
    return parsed.value()


def panic_debug_log_path() -> String:
    """`bubbletea-panic-<unix>.log` in the current directory (RT-078)."""
    return "bubbletea-panic-" + String(unix_seconds()) + ".log"


def write_panic_debug_log(msg: String, stack: String) raises -> Optional[String]:
    """Write the TEA_DEBUG panic log when enabled (RT-078, SHOULD).

    Upstream (`os.Create` + three `Fprintln`s) writes the CRLF-converted
    message, a blank line, then the CRLF-converted stack — each with a
    trailing `\n`. Returns the path written, or `None` when TEA_DEBUG is
    unset/invalid/false (in which case no file is created).
    """
    if not tea_debug_enabled():
        return Optional[String](None)
    var rec = _to_crlf(msg)
    var stack_crlf = _to_crlf(stack + "\n")
    var content = rec + "\n" + "\n" + stack_crlf + "\n"
    var path = panic_debug_log_path()
    write_file(path, content)
    return Optional[String](path)


# ---------------------------------------------------------------------------
# libc file helpers (fopen + write_fd/read_fd + close(fileno(f)); no
# O_CREAT flag portability issues across macOS/Linux, and no stdio
# buffering to flush (all I/O is write_fd/read_fd), so close(2) is exact.


def write_file(path: String, content: String) raises:
    """Create/overwrite `path` with `content`'s bytes."""
    var mode = String("wb")
    var path_mut = path
    var f: Optional[CharPtr] = external_call["fopen", Optional[CharPtr]](
        path_mut.as_c_string_span(), mode.as_c_string_span()
    )
    if f is None:
        raise Error("could not open " + path)
    var fd = Int(external_call["fileno", c_int](f[]))
    var failure = ""
    try:
        _ = write_fd(fd, content)
    except e:
        failure = String(e)
    _ = external_call["close", c_int](external_call["fileno", c_int](f[]))
    if failure != "":
        raise Error("could not write " + path + ": " + failure)


def read_file(path: String) raises -> String:
    """Read a whole (small) file as a String."""
    var mode = String("rb")
    var path_mut = path
    var f: Optional[CharPtr] = external_call["fopen", Optional[CharPtr]](
        path_mut.as_c_string_span(), mode.as_c_string_span()
    )
    if f is None:
        raise Error("could not open " + path)
    var fd = Int(external_call["fileno", c_int](f[]))
    var sink = List[UInt8]()
    var failure = ""
    try:
        while True:
            var got = read_fd(fd, sink)
            if got == 0:
                break
    except e:
        failure = String(e)
    _ = external_call["close", c_int](external_call["fileno", c_int](f[]))
    if failure != "":
        raise Error("could not read " + path + ": " + failure)
    return String(unsafe_from_utf8=Span[UInt8](sink))


def file_exists(path: String) raises -> Bool:
    """Best-effort existence probe (fopen "rb" + close)."""
    var mode = String("rb")
    var path_mut = path
    var f: Optional[CharPtr] = external_call["fopen", Optional[CharPtr]](
        path_mut.as_c_string_span(), mode.as_c_string_span()
    )
    if f is None:
        return False
    _ = external_call["close", c_int](external_call["fileno", c_int](f[]))
    return True


def unlink_file(path: String) raises:
    """`unlink(2)`, best effort (test cleanup)."""
    var path_mut = path
    _ = external_call["unlink", c_int](path_mut.as_c_string_span())
