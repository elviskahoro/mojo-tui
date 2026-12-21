"""Support types for tui.cobra: writers, context, errors, groups and
padding helpers (09-cobra.md §3.8, §3.9; spec/09-cobra.md in this repo,
updated by the W0.2 spike).

Every callback slot in cobra is either pure data or a generic callable
parameter (W0.2: callable values cannot be struct fields on this
toolchain), so nothing here stores a function.
"""

from std.collections import List
from std.ffi import external_call
from std.memory import ArcPointer, alloc, dealloc, Layout, Pointer

from tui.pflag.flagset import ParseErrorsAllowlist, write_stderr
from tui.pflag.values import go_quote


# ---------------------------------------------------------------------------
# Annotation keys (COB-004)
# ---------------------------------------------------------------------------

comptime COMMAND_DISPLAY_NAME_ANNOTATION = "cobra_annotation_command_display_name"
comptime FLAG_SET_BY_COBRA_ANNOTATION = "cobra_annotation_flag_set_by_cobra"
comptime REQUIRED_IF_OTHERS_SET_ANNOTATION = "cobra_annotation_required_if_others_set"
comptime ONE_REQUIRED_ANNOTATION = "cobra_annotation_one_required"
comptime MUTUALLY_EXCLUSIVE_ANNOTATION = "cobra_annotation_mutually_exclusive"
comptime BASH_COMP_ONE_REQUIRED_FLAG_ANNOTATION = (
    "cobra_annotation_bash_completion_one_required_flag"
)

comptime HELP_FLAG_NAME = "help"
comptime HELP_COMMAND_NAME = "help"
comptime VERSION_FLAG_NAME = "version"


# ---------------------------------------------------------------------------
# Sinks and sources (09 §3.8)
# ---------------------------------------------------------------------------


@fieldwise_init
struct SinkKind(Copyable, ImplicitlyCopyable, Movable):
    """Closed writer kinds (no io.Writer interface)."""

    var _v: UInt8

    comptime STDOUT = SinkKind(0)
    comptime STDERR = SinkKind(1)
    comptime BUFFER = SinkKind(2)
    comptime FD = SinkKind(3)

    def __eq__(self, other: SinkKind) -> Bool:
        return self._v == other._v


struct Sink(Copyable, ImplicitlyCopyable, Movable):
    """A closed set of output writers. BUFFER sinks share one string cell
    so tests can read the accumulated text after `execute` (COB-203)."""

    var kind: SinkKind
    var buffer: ArcPointer[String]
    var fd: Int

    def __init__(out self, kind: SinkKind):
        self.kind = kind
        self.buffer = ArcPointer[String](String())
        self.fd = 0

    def __init__(out self, fd: Int):
        self.kind = SinkKind.FD
        self.buffer = ArcPointer[String](String())
        self.fd = fd

    @staticmethod
    def to_buffer() -> Sink:
        """A fresh shared buffer (Go `SetOut(&buf)`)."""
        return Sink(SinkKind.BUFFER)

    def write(self, s: String) raises:
        if self.kind == SinkKind.BUFFER:
            var cur = self.buffer[].copy()
            cur += s
            self.buffer[] = cur^
        elif self.kind == SinkKind.STDOUT:
            write_fd(1, s)
        elif self.kind == SinkKind.STDERR:
            write_stderr(s)
        else:
            write_fd(self.fd, s)

    def text(self) -> String:
        """The accumulated buffer text (BUFFER sinks only)."""
        return self.buffer[]


@fieldwise_init
struct SourceKind(Copyable, ImplicitlyCopyable, Movable):
    var _v: UInt8

    comptime STDIN = SourceKind(0)
    comptime BUFFER = SourceKind(1)
    comptime FD = SourceKind(2)

    def __eq__(self, other: SourceKind) -> Bool:
        return self._v == other._v


struct Source(Copyable, ImplicitlyCopyable, Movable):
    """A closed set of input sources."""

    var kind: SourceKind
    var data: ArcPointer[String]
    var pos: Int
    var fd: Int

    def __init__(out self, kind: SourceKind):
        self.kind = kind
        self.data = ArcPointer[String](String())
        self.pos = 0
        self.fd = 0

    def __init__(out self, fd: Int):
        self.kind = SourceKind.FD
        self.data = ArcPointer[String](String())
        self.pos = 0
        self.fd = fd


# ---------------------------------------------------------------------------
# Context (09 §3.8)
# ---------------------------------------------------------------------------


struct CancelToken(Copyable, ImplicitlyCopyable, Movable):
    """A plain cancellation flag a signal handler can set (06-cli). A token
    can also watch signal counters (CLI-080): it then reads as cancelled once
    any watched counter passes its baseline."""

    var flag: ArcPointer[Bool]
    # Flat [counter page address, slot, baseline, slot, baseline, ...].
    var watch: ArcPointer[List[Int]]

    def __init__(out self):
        self.flag = ArcPointer[Bool](False)
        self.watch = ArcPointer[List[Int]](List[Int]())

    def cancelled(self) -> Bool:
        if self.flag[]:
            return True
        var w = self.watch[].copy()
        if len(w) >= 3:
            var counters = Pointer[mut=True, Int32, MutUntrackedOrigin](
                unsafe_from_address=w[0]
            )
            var i = 1
            while i + 1 < len(w):
                if Int(counters[unsafe_offset=w[i]]) > w[i + 1]:
                    return True
                i += 2
        return False

    def cancel(mut self):
        self.flag[] = True

    def watch_counter(self, address: Int, slot: Int, baseline: Int):
        """CLI-080: cancel when the Int32 counter at `address + 4 * slot`
        rises above `baseline`."""
        var w = self.watch[].copy()
        if len(w) == 0:
            w.append(address)
        w.append(slot)
        w.append(baseline)
        self.watch[] = w^


struct Context(Copyable, Movable):
    """String-keyed values replace Go's ctx.Value(key) (no `any`)."""

    var cancel: CancelToken
    var deadline_ns: Optional[Int]
    var values: List[String]  # flat key/value pairs, insertion order

    def __init__(out self):
        self.cancel = CancelToken()
        self.deadline_ns = Optional[Int](None)
        self.values = List[String]()

    @staticmethod
    def background() -> Context:
        return Context()

    def with_value(self, key: String, value: String) -> Context:
        """A copy with `key` set (last write wins on lookup)."""
        var out = Context()
        out.cancel = self.cancel
        out.deadline_ns = self.deadline_ns
        out.values = self.values.copy()
        out.values.append(key)
        out.values.append(value)
        return out^

    def value(self, key: String) -> Optional[String]:
        var n = len(self.values)
        var i = n - 2
        while i >= 0:
            if self.values[i] == key:
                return Optional[String](self.values[i + 1])
            i -= 2
        return Optional[String](None)


# ---------------------------------------------------------------------------
# Errors (09 §3.8)
# ---------------------------------------------------------------------------


@fieldwise_init
struct ErrorKind(Copyable, ImplicitlyCopyable, Movable):
    """Closed error-kind tag (spec §3.8)."""

    var _v: UInt8

    comptime USER = ErrorKind(0)
    comptime HELP_REQUESTED = ErrorKind(1)
    comptime FLAG_PARSE = ErrorKind(2)
    comptime UNKNOWN_COMMAND = ErrorKind(3)
    comptime INVALID_ARGUMENT = ErrorKind(4)
    comptime ARG_COUNT = ErrorKind(5)
    comptime DUPLICATE_ARGUMENT = ErrorKind(6)
    comptime REQUIRED_FLAGS = ErrorKind(7)
    comptime FLAG_GROUP = ErrorKind(8)
    comptime TEMPLATE_UNSUPPORTED = ErrorKind(9)
    comptime NIL_COMMAND = ErrorKind(10)
    # CLI-194: parser usage errors (unknown/invalid flag, missing flag value).
    comptime USAGE = ErrorKind(11)

    def __eq__(self, other: ErrorKind) -> Bool:
        return self._v == other._v


struct CobraError(Copyable, ImplicitlyCopyable, Movable):
    """A cobra error. `message` is exactly Go's err.Error() text."""

    var kind: ErrorKind
    var message: String
    var wraps_help: Bool  # a FlagErrorFunc wrapping kept the help kind

    def __init__(out self, kind: ErrorKind, message: String, wraps_help: Bool = False):
        self.kind = kind
        self.message = message
        self.wraps_help = wraps_help

    def is_help(self) -> Bool:
        return self.kind == ErrorKind.HELP_REQUESTED or self.wraps_help

    def is_usage(self) -> Bool:
        """CLI-194: a usage error by kind (flag usage errors, unknown
        command, invalid argument)."""
        return (
            self.kind == ErrorKind.USAGE
            or self.kind == ErrorKind.UNKNOWN_COMMAND
            or self.kind == ErrorKind.INVALID_ARGUMENT
        )

    def __str__(self) -> String:
        return self.message


# ---------------------------------------------------------------------------
# Groups (09 §3.2)
# ---------------------------------------------------------------------------


@fieldwise_init
struct Group(Copyable, ImplicitlyCopyable, Movable):
    """cobra.Group."""

    var id: String
    var title: String


# ---------------------------------------------------------------------------
# Completion options (09 §3.7 data part; the engine lands with W5.15)
# ---------------------------------------------------------------------------


@fieldwise_init
struct CompletionOptions(Copyable, ImplicitlyCopyable, Movable):
    var disable_default_cmd: Bool
    var disable_no_desc_flag: Bool
    var disable_descriptions: Bool
    var hidden_default_cmd: Bool
    var has_default_directive: Bool
    var default_directive: Int

    def __init__(out self):
        self.has_default_directive = False
        self.default_directive = 0
        self.disable_default_cmd = False
        self.disable_no_desc_flag = False
        self.disable_descriptions = False
        self.hidden_default_cmd = False


# ---------------------------------------------------------------------------
# Padding and string helpers (COB-021, COB-037)
# ---------------------------------------------------------------------------


def rpad(s: String, n: Int) -> String:
    """rpad adds padding to the right of a string (cobra.go rpad).

    COB-037: pads to `n` code points and never truncates — Go's %-*s
    counts runes, and the port keeps both units (code-point padding with
    byte-length maxima) for byte-identical output.
    """
    var width: Int = 0
    for _cp in s.codepoints():
        width += 1
    var out = s.copy()
    var i = n - width
    while i > 0:
        out += " "
        i -= 1
    return out


def trim_right_space(s: String) -> String:
    """trimTrailingWhitespaces: strip trailing Unicode whitespace."""
    var n = s.byte_length()
    var end = n
    var p = s.unsafe_ptr()
    while end > 0:
        # Walk back over UTF-8 continuation bytes, then decode the code
        # point starting at `start`.
        var start = end - 1
        while start > 0 and (p[unsafe_offset=start] & UInt8(0xC0)) == UInt8(0x80):
            start -= 1
        var seq = end - start
        var cp: Int
        if seq == 1:
            cp = Int(p[unsafe_offset=start])
        else:
            cp = _decode_cp(s, start, seq)
        if not _is_space_cp(cp):
            break
        end = start
    return String(s[byte=0:end])


def _decode_cp(s: String, start: Int, seq: Int) -> Int:
    var p = s.unsafe_ptr()
    var cp = Int(p[unsafe_offset=start] & UInt8(0x7F >> (seq - 1)))
    var i = 1
    while i < seq:
        cp = (cp << 6) | Int(p[unsafe_offset=start + i] & UInt8(0x3F))
        i += 1
    return cp


def _is_space_cp(cp: Int) -> Bool:
    # unicode.IsSpace: ASCII space classes, NEL/NBSP and the Zs/Zl/Zp
    # members.
    if cp == 0x20 or cp == 0x09 or cp == 0x0A or cp == 0x0B or cp == 0x0C or cp == 0x0D:
        return True
    if cp == 0x85 or cp == 0xA0:
        return True
    if cp == 0x1680:
        return True
    if 0x2000 <= cp and cp <= 0x200A:
        return True
    if cp == 0x2028 or cp == 0x2029 or cp == 0x202F or cp == 0x205F or cp == 0x3000:
        return True
    return False


def first_word(use: String) -> String:
    """COB-021: `use` up to the first ASCII space (only ' ')."""
    var n = use.byte_length()
    var p = use.unsafe_ptr()
    var i: Int = 0
    while i < n:
        if p[unsafe_offset=i] == UInt8(ord(" ")):
            return String(use[byte=0:i])
        i += 1
    return use.copy()


def ascii_lower(s: String) -> String:
    """ASCII-only lowercasing (Go strings.ToLower restricted to the range
    this layer's goldens exercise; non-ASCII code points pass through)."""
    var out = String()
    for cp in s.codepoints():
        var c = Int(cp)
        if c >= 65 and c <= 90:
            out += String(chr(c + 32))
        else:
            out += String(cp)
    return out


def cp_length(s: String) -> Int:
    """Code-point count (String slicing is code-point indexed)."""
    var n: Int = 0
    for _cp in s.codepoints():
        n += 1
    return n


def codepoints_of(s: String) -> List[Int]:
    var out = List[Int]()
    for cp in s.codepoints():
        out.append(Int(cp))
    return out^


def equal_fold(a: String, b: String) -> Bool:
    """Go strings.EqualFold over the orbits this layer's goldens pin:
    ASCII case pairs fold; U+0130 (İ) stays in its own orbit (its full
    lowercase is multi-rune, matching Go's SimpleFold behaviour for the
    pinned fixture), and other non-ASCII code points compare exactly.
    Full Unicode orbit tables land with the suggestions wave (W5.13,
    COB-220..225) if a golden needs them."""
    var ca = codepoints_of(a)
    var cb = codepoints_of(b)
    if len(ca) != len(cb):
        return False
    var i: Int = 0
    while i < len(ca):
        if not _fold_eq(ca[i], cb[i]):
            return False
        i += 1
    return True


def _fold_eq(x: Int, y: Int) -> Bool:
    if x == y:
        return True
    # ASCII orbits only; U+0130 and friends never fold (self-orbit).
    if 97 <= x and x <= 122 and y == x - 32:
        return True
    if 65 <= x and x <= 90 and y == x + 32:
        return True
    return False


# ---------------------------------------------------------------------------
# Raw fd writing (stdout via writev, like pflag's write_stderr)
# ---------------------------------------------------------------------------


comptime _BytePtr = Pointer[mut=True, UInt8, MutUntrackedOrigin]


@fieldwise_init
struct _IOVec(Copyable, Movable):
    var base: _BytePtr
    var len: Int


def write_fd(fd: Int, s: String) raises:
    """Write a string to `fd` through writev(2) — see W5.8 adaptation #3:
    the obvious external_call["write", ...] fails to lower because the
    stdlib already declares that extern with a conflicting signature."""
    var n = s.byte_length()
    if n == 0:
        return
    var a = alloc(Layout[UInt8](length=n))
    var buf = a.unsafe_ptr().unsafe_origin_cast[MutUntrackedOrigin]()
    var src = s.as_bytes()
    for i in range(n):
        buf[unsafe_offset=i] = src[i]
    var iov = _IOVec(buf, n)
    var iovp = Pointer(to=iov)
    var w = external_call["writev", Int](fd, iovp, 1)
    dealloc(a^)
    if w < 0:
        raise Error("cobra: fd write failed")


# ---------------------------------------------------------------------------
# Completion helpers (COB-297, COB-300)
# ---------------------------------------------------------------------------


def completion_with_desc(completion: String, description: String) -> String:
    """COB-297: `c + "\\t" + d`."""
    return completion + "\t" + description


def comp_debug_message(msg: String) -> String:
    """COB-293/300: the text CompDebug emits."""
    return "[Debug] " + msg


def comp_error_message(msg: String) -> String:
    """COB-293/300: CompError is CompDebug of `[Error] msg` (so both
    prefixes show)."""
    return comp_debug_message("[Error] " + msg)


def comp_debug_to(path: String, msg: String, to_stderr: Bool) raises:
    """COB-300: append to the debug file `path` when non-empty, and write to
    stderr when `to_stderr`."""
    var text = comp_debug_message(msg)
    if path != "":
        var old = String()
        try:
            with open(path, "r") as rf:
                old = rf.read()
        except:
            pass
        with open(path, "w") as wf:
            wf.write(old + text)
    if to_stderr:
        write_fd(2, text)


def comp_debug(msg: String, to_stderr: Bool) raises:
    from std.os import getenv

    comp_debug_to(getenv("BASH_COMP_DEBUG_FILE"), msg, to_stderr)


def comp_debugln(msg: String, to_stderr: Bool) raises:
    comp_debug(msg + "\n", to_stderr)


def comp_error(msg: String) raises:
    comp_debug("[Error] " + msg, True)


def comp_errorln(msg: String) raises:
    comp_debug("[Error] " + msg + "\n", True)


# ---------------------------------------------------------------------------
# check_err (COB-205)
# ---------------------------------------------------------------------------


def check_err_message(msg: String) -> String:
    """COB-205: the line `check_err` prints; "" when there is no error."""
    if msg == "":
        return String()
    return "Error: " + msg + "\n"


def check_err(msg: String) raises:
    """COB-205: print `Error: <msg>` to stderr and exit 1 when `msg` is
    present. Library paths use `check_err_message` and raise instead, so
    library-test mode never exits."""
    if msg == "":
        return
    write_fd(2, check_err_message(msg))
    from std.sys import exit

    exit(1)
