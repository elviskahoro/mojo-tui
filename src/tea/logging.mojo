"""tui.tea.logging — logging and tracing hooks (task W3.8, spec 02 §4.14).

Upstream reference (read for behaviour only): bubbletea@6b30ec3
`logging.go` (LogToFile/LogToFileWith, LogOptionsSetter) and `tea.go`
(TEA_TRACE handling around L664/L1059). Covers RT-156 through RT-159:

- RT-156 `log_to_file`: open the path append/create, creation mode 0600,
  point the logger at it, return the file for the caller to close.
- RT-157 a non-empty prefix not ending in whitespace gets a trailing
  space (Go `unicode.IsSpace` set).
- RT-158 `log_to_file_with` works with *any* logger exposing
  set_output/set_prefix.
- RT-159 TEA_TRACE: a non-empty env var routes trace lines (renderer
  output bytes as Go `%q`-quoted strings, input events) to that file,
  closed when the run scope returns.

Port adaptations (Mojo 1.2.0; full detail in
docs/decisions/w3-8-logging.md):

- **No global variables.** Go's `log.Default()` is process-global; Mojo
  1.2 rejects module-level `var`, so `log_to_file` takes the app's
  default `Logger` explicitly instead of reaching for a global.
- **No cross-module trait dispatch.** Go's `LogOptionsSetter` interface
  would be a trait dispatched through a generic function, which crashes
  at runtime across modules (W0.2 spike finding). `log_to_file_with`
  therefore takes the logger's two setters as generic *callable*
  parameters (free functions, the D2 pattern), which are safe
  cross-module.
- **Creation mode without O_* constants.** `open(2)` flag values differ
  between macOS and Linux and Mojo 1.2 exposes no compile-time OS test,
  so files are opened with `fopen(path, "a")`/`"a+"` (append + create,
  the flag-portable half of libc) while a saved `umask(0o077)` is in
  effect for the open only, making the creation mode 0666 & ~077 = 0600.
  A pre-existing file keeps its mode, exactly like upstream's
  `open(O_CREAT, 0600)`.
- **fd-based writes.** `std.ffi` predeclares `fclose` with a
  `FileHandle`-based signature that conflicts with a raw-pointer
  declaration, so the `FILE*` from `fopen` is reduced to its fd
  (`fileno`) immediately and all I/O runs on `write(2)`/`close(2)` —
  the same surface `src/term/tty.mojo` uses. The `FILE*` object itself
  is never released (a ~100-byte leak per open, documented in the
  decision doc; the fd is fully closed).
- **No `LstdFlags|Lshortfile`.** Trace lines are
  `bubbletea: output: "<quoted>"` — the date/time/file:line header of
  upstream's trace logger is not reproduced (nothing pins it; Mojo has
  no source location introspection).
- `quote_go` is exact for ASCII; runes >= U+00A0 are kept literal as an
  approximation of `strconv`'s `IsPrint` (no golden pins non-ASCII
  quoting; the tui.log wave owns full slog encoding later).

`read_file_bytes` is a test-fixture helper (the role `close_fd` plays
in `src/term/tty.mojo`): `mojo run` tests read log files back to
compare bytes. The 0600 mode assertions use `std.os.stat`.
"""

from std.collections import List
from std.ffi import external_call, c_int
from std.io import FileHandle
from std.memory import stack_allocation, Pointer

comptime I64 = Scalar[DType.int64]
comptime U8 = Scalar[DType.uint8]
comptime CharPtr = Pointer[mut=True, U8, MutUntrackedOrigin]
comptime FilePtr = Pointer[mut=True, I64, MutUntrackedOrigin]

comptime WRITE_CHUNK_I64S = 128  # 1 KiB stack buffer for log writes

comptime TRACE_PREFIX = "bubbletea: "


# ---------------------------------------------------------------------------
# Prefix spacing (RT-157)
# ---------------------------------------------------------------------------


def _is_space(cp: Int) -> Bool:
    """Go `unicode.IsSpace`: the ASCII set plus the Unicode space runes
    (U+0085 through U+3000, the full Latin-1 + Zs/Zl/Zp surface Go uses)."""
    if cp == 0x09 or cp == 0x0A or cp == 0x0B or cp == 0x0C or cp == 0x0D:
        return True
    if cp == 0x20 or cp == 0x85 or cp == 0xA0:
        return True
    if cp == 0x1680:
        return True
    if cp >= 0x2000 and cp <= 0x200A:
        return True
    if cp == 0x2028 or cp == 0x2029 or cp == 0x202F or cp == 0x205F:
        return True
    if cp == 0x3000:
        return True
    return False


def _last_rune(s: String) -> Int:
    """`utf8.DecodeLastRuneInString`: the final code point of `s`, or
    U+FFFD when `s` is empty or the tail is not valid UTF-8 (Go then sees
    a non-space rune and appends the space; the port matches that)."""
    var n = s.byte_length()
    if n == 0:
        return 0xFFFD
    var bs = List[UInt8](capacity=n)
    for b in s.bytes():
        bs.append(b)
    var i = n - 1
    # Walk back to the start byte of the last rune (a byte that is not a
    # 10xxxxxx continuation).
    while i > 0:
        var b = Int(bs[i])
        if b < 0x80 or b >= 0xC0:
            break
        i -= 1
    var b0 = Int(bs[i])
    if b0 < 0x80:
        return b0
    var need = 1
    if b0 >= 0xE0:
        need = 2
    if b0 >= 0xF0:
        need = 3
    if b0 < 0xC2 or b0 > 0xF4 or i + need >= n:
        return 0xFFFD
    var cp: Int
    if b0 < 0xE0:
        cp = b0 & 0x1F
    elif b0 < 0xF0:
        cp = b0 & 0x0F
    else:
        cp = b0 & 0x07
    var k = 1
    while k <= need:
        var b = Int(bs[i + k])
        if b < 0x80 or b >= 0xC0:
            return 0xFFFD
        cp = (cp << 6) | (b & 0x3F)
        k += 1
    if cp > 0x10FFFF or (cp >= 0xD800 and cp <= 0xDFFF):
        return 0xFFFD
    return cp


def spaced_prefix(prefix: String) -> String:
    """RT-157: a non-empty prefix whose last rune is not whitespace gets a
    trailing space (upstream logging.go L46)."""
    if prefix.byte_length() == 0:
        return String()
    if _is_space(_last_rune(prefix)):
        return String(prefix)
    return prefix + " "


# ---------------------------------------------------------------------------
# Log files
# ---------------------------------------------------------------------------


@fieldwise_init
struct LogFile(Copyable, Movable):
    """An append-mode log file, for the caller to close — the port of the
    `*os.File` LogToFile returns. Holds the fd of a `fopen(path, "a")`
    open (O_APPEND|O_CREAT semantics live on the fd; see the module
    docstring for why it is an fd and not a `FILE*`).

    Copyable on purpose: `set_output` hands the logger a handle while the
    caller keeps the one it closes, mirroring Go's `*os.File` sharing
    (the last `close` wins; a copy used after its twin closed raises).
    """

    var fd: Int
    var path: String

    def is_open(self) -> Bool:
        return self.fd >= 0

    def close(mut self) raises:
        if self.fd >= 0:
            var rc = external_call["close", c_int](c_int(self.fd))
            self.fd = -1
            if rc != 0:
                raise Error("error closing log file: " + self.path)

    def write(self, data: String) raises:
        """Full append-write of `data`'s bytes to the fd (retries short
        writes; the fd's O_APPEND makes each chunk land at the end)."""
        if self.fd < 0:
            raise Error("write to closed log file: " + self.path)
        var n = data.byte_length()
        if n == 0:
            return
        var src = List[UInt8](capacity=n)
        for b in data.bytes():
            src.append(b)
        var buf = stack_allocation[WRITE_CHUNK_I64S, I64]()
        var bytes = buf.unsafe_bitcast[U8]()
        var written = 0
        while written < n:
            var chunk = n - written
            if chunk > WRITE_CHUNK_I64S * 8:
                chunk = WRITE_CHUNK_I64S * 8
            for k in range(chunk):
                bytes[unsafe_offset=k] = src[written + k]
            var got = external_call["write", Int](
                c_int(self.fd), buf.unsafe_bitcast[I64](), chunk
            )
            if got <= 0:
                raise Error("short write to log file: " + self.path)
            written += Int(got)


def _open_log_file(path: String, read_write: Bool) raises -> LogFile:
    """Open `path` for appending, creating it with mode 0600 (RT-156).

    `fopen` "a"/"a+" is O_WRONLY/O_RDWR + O_APPEND + O_CREAT without any
    platform-specific flag constants. The creation mode comes from a
    saved umask held only across the `fopen` call: 0666 & ~0o077 = 0600
    for a fresh file, and a pre-existing file keeps its mode (upstream
    `open(O_CREAT, 0600)` semantics). The umask window is process-wide
    for the duration of one libc call — documented in the decision doc.
    The `FILE*` is reduced to its fd here and never fclosed (see the
    module docstring).
    """
    var p = String(path)
    var m = String("a+") if read_write else String("a")
    var old = external_call["umask", c_int](c_int(0o077))
    var f = external_call["fopen", Optional[FilePtr]](
        p.as_c_string_span(), m.as_c_string_span()
    )
    _ = external_call["umask", c_int](old)
    if f is None:
        raise Error("error opening file for logging: " + path)
    var fd = Int(external_call["fileno", c_int](f[]))
    return LogFile(fd=fd, path=String(path))


def read_file_bytes(path: String) raises -> List[UInt8]:
    """Read a whole file as bytes — test fixture (see module docstring)."""
    var h = FileHandle(String(path), String("r"))
    var content = h.read()
    h.close()
    var out = List[UInt8](capacity=content.byte_length())
    for b in content.bytes():
        out.append(b)
    return out^


def _string_of(bs: List[UInt8]) -> String:
    return String(unsafe_from_utf8=Span[UInt8](bs))


# ---------------------------------------------------------------------------
# The logger (RT-156, RT-158)
# ---------------------------------------------------------------------------


@fieldwise_init
struct Logger(Copyable, Movable):
    """The Go `log.Logger` equivalent: an output file, a prefix and flag
    bits. `print` writes `prefix + message` and a newline when the
    message does not already end in one, which is what `log.Print` does
    with flag 0 (the golden's `log.New(_, "", 0)` shape).

    The flag bits are kept for API parity only — the date/time/shortfile
    headers they control in Go are not rendered (see module docstring).
    """

    var out: Optional[LogFile]
    var prefix: String
    var flags: Int

    @staticmethod
    def new(prefix: String, flags: Int) -> Logger:
        """`log.New(out, prefix, flag)`; the output starts unset because
        Mojo has no global default writer to pre-bind (call `set_output`
        or `log_to_file`)."""
        return Logger(out=None, prefix=prefix, flags=flags)

    def set_output(mut self, f: LogFile):
        # .copy(): the handle is Copyable (fd + path) but not
        # implicitly; the caller keeps its own handle to close.
        self.out = f.copy()

    def set_prefix(mut self, prefix: String):
        self.prefix = prefix

    def get_prefix(self) -> String:
        return self.prefix

    def get_flags(self) -> Int:
        return self.flags

    def set_flags(mut self, flags: Int):
        self.flags = flags

    def print(mut self, msg: String) raises:
        if self.out is None:
            raise Error("logger has no output; call set_output or log_to_file")
        var line = self.prefix + msg
        if not line.endswith("\n"):
            line += "\n"
        self.out[].write(line)


def log_to_file(path: String, prefix: String, mut logger: Logger) raises -> LogFile:
    """RT-156: open `path` append/create 0600, point `logger` (the app's
    default logger — see module docstring for why it is a parameter)
    at it with the spaced prefix, and return the file for the caller to
    close. Raises `error opening file for logging: <path>` when the open
    fails, mirroring upstream's wrapped error."""
    var f = _open_log_file(path, read_write=False)
    logger.set_output(f)
    logger.set_prefix(spaced_prefix(prefix))
    return f^


def log_to_file_with[
    L: Movable & Deinitable,
    SetOutput: (def(mut L, LogFile) raises -> None),
    SetPrefix: (def(mut L, String) raises -> None),
](
    path: String,
    prefix: String,
    mut logger: L,
    set_output: SetOutput,
    set_prefix: SetPrefix,
) raises -> LogFile:
    """RT-158: `log_to_file` for *any* logger. The logger type is generic
    and its two operations arrive as callable parameters (free functions
    taking `mut <logger type>`), because a LogOptionsSetter-style trait
    would be dispatched through this generic function across modules,
    which crashes at runtime (W0.2 spike; README D2's callable pattern
    instead). Example:

        def my_set_output(mut lg: MyLogger, f: LogFile) raises:
            lg.set_output(f)

        var f = log_to_file_with(path, prefix, lg,
                                 my_set_output, my_set_prefix)
    """
    var f = _open_log_file(path, read_write=False)
    set_output(logger, f)
    set_prefix(logger, spaced_prefix(prefix))
    return f^


# ---------------------------------------------------------------------------
# Tracing (RT-159)
# ---------------------------------------------------------------------------


def tea_trace_path() raises -> String:
    """The TEA_TRACE path: a non-empty TEA_TRACE env var names the trace
    file, anything else (unset, empty) means no tracing."""
    var key = String("TEA_TRACE")
    var p = external_call["getenv", Optional[CharPtr]](key.as_c_string_span())
    if p is None:
        return String()
    var q = p[]
    var n = 0
    while q[unsafe_offset=n] != 0:
        n += 1
    var v = List[UInt8](capacity=n)
    for k in range(n):
        v.append(q[unsafe_offset=k])
    return _string_of(v)


@fieldwise_init
struct TraceLog(Copyable, Movable):
    """The TEA_TRACE trace sink: a `"a+"` (O_RDWR|O_APPEND|O_CREAT, mode
    0600 on creation) log file prefixed `bubbletea: `.

    Upstream opens it in Program.run and closes it when run returns; the
    port's run loop is per-application (W0.2 architecture until W3.1
    lands), so the app owns the TraceLog and closes it in its run scope's
    `finally` — tests/test_w38_tea_logging.mojo shows the shape.
    """

    var file: LogFile

    def is_open(self) -> Bool:
        return self.file.is_open()

    def log_output(mut self, data: String) raises:
        """Renderer output bytes, quoted like Go `%q`
        (upstream: `logger.Printf("output: %q", buf)`)."""
        self.file.write(TRACE_PREFIX + "output: " + quote_go(data) + "\n")

    def log_input(mut self, event: String) raises:
        """An input event, quoted (the spec's "input events" trace)."""
        self.file.write(TRACE_PREFIX + "input: " + quote_go(event) + "\n")

    def close(mut self) raises:
        self.file.close()


def open_trace(path: String) raises -> TraceLog:
    """Open the trace file (`tea.go` L1059: O_RDWR|O_CREATE|O_APPEND,
    0600 on creation). Raises when the file cannot be opened — upstream
    silently skips tracing in that case, so callers treat the raise as
    "trace disabled"."""
    return TraceLog(file=_open_log_file(path, read_write=True))


# ---------------------------------------------------------------------------
# Go %q quoting
# ---------------------------------------------------------------------------


def _hex_digit(v: Int) -> UInt8:
    """One lowercase hex digit as an ASCII byte."""
    if v < 10:
        return UInt8(0x30 + v)
    return UInt8(0x61 + v - 10)


def _hex2(v: Int, mut sink: List[UInt8]):
    """Two lowercase hex digits of `v` (0..255)."""
    sink.append(_hex_digit(Int(v // 16)))
    sink.append(_hex_digit(Int(v % 16)))


def _hex4(v: Int, mut sink: List[UInt8]):
    """Four lowercase hex digits of `v` (0..0xFFFF)."""
    var shift = 12
    while shift >= 0:
        sink.append(_hex_digit(Int((v >> shift) & 0xF)))
        shift -= 4


def quote_go(data: String) -> String:
    """Go `strconv.Quote` (the `%q` verb) for the trace surface: exact for
    ASCII (special escapes, `\\xNN` for non-printables, `\\"` and `\\\\`
    escaped, printables literal), invalid bytes as `\\xNN`, U+0080..U+009F
    as `\\uNNNN`, and runes >= U+00A0 kept literal (an approximation of
    `IsPrint`; see module docstring)."""
    var n = data.byte_length()
    var bs = List[UInt8](capacity=n)
    for b in data.bytes():
        bs.append(b)
    var out = List[UInt8]()
    out.append(UInt8(0x22))  # opening quote
    var i = 0
    while i < n:
        var b = Int(bs[i])
        if b < 0x80:
            if b == 0x22 or b == 0x5C:  # " and backslash
                out.append(UInt8(0x5C))
                out.append(UInt8(b))
            elif b == 0x0A:
                out.append(UInt8(0x5C))
                out.append(UInt8(0x6E))  # \n
            elif b == 0x09:
                out.append(UInt8(0x5C))
                out.append(UInt8(0x74))  # \t
            elif b == 0x0D:
                out.append(UInt8(0x5C))
                out.append(UInt8(0x72))  # \r
            elif b == 0x07:
                out.append(UInt8(0x5C))
                out.append(UInt8(0x61))  # \a
            elif b == 0x08:
                out.append(UInt8(0x5C))
                out.append(UInt8(0x62))  # \b
            elif b == 0x0C:
                out.append(UInt8(0x5C))
                out.append(UInt8(0x66))  # \f
            elif b == 0x0B:
                out.append(UInt8(0x5C))
                out.append(UInt8(0x76))  # \v
            elif b >= 0x20 and b < 0x7F:
                out.append(UInt8(b))
            else:
                out.append(UInt8(0x5C))
                out.append(UInt8(0x78))  # \x
                _hex2(b, out)
            i += 1
        else:
            # Decode the rune at i; invalid tails escape as single bytes.
            var start = i
            var need = 1
            if b >= 0xE0:
                need = 2
            if b >= 0xF0:
                need = 3
            var valid = b >= 0xC2 and b <= 0xF4 and i + need < n
            var cp: Int
            if b < 0xE0:
                cp = b & 0x1F
            elif b < 0xF0:
                cp = b & 0x0F
            else:
                cp = b & 0x07
            var k = 1
            while valid and k <= need:
                var cc = Int(bs[i + k])
                if cc < 0x80 or cc >= 0xC0:
                    valid = False
                else:
                    cp = (cp << 6) | (cc & 0x3F)
                k += 1
            if valid and (cp > 0x10FFFF or (cp >= 0xD800 and cp <= 0xDFFF)):
                valid = False
            if not valid:
                out.append(UInt8(0x5C))
                out.append(UInt8(0x78))
                _hex2(b, out)
                i += 1
            elif cp < 0xA0:
                out.append(UInt8(0x5C))
                out.append(UInt8(0x75))  # \u
                _hex4(cp, out)
                i += need + 1
            else:
                # Kept literal (IsPrint approximation for >= U+00A0).
                var w = 1
                while w <= need + 1:
                    out.append(bs[start + w - 1])
                    w += 1
                i += need + 1
    out.append(UInt8(0x22))  # closing quote
    return _string_of(out)
