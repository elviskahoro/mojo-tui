"""tui.pflag.process: the process-global `CommandLine` set
(10-pflag §4.22; task W5.11).

Upstream: spf13/pflag@v1.0.6-d77ebfa flag.go (`CommandLine`, `Parse`,
package-level definers), read for behaviour only.

What lands here (W5.11):

- `command_line()` (FLG-260): a lazily created, process-global flag set
  named `argv[0]` with `ExitOnError`, and `parse_command_line()`, which
  parses `argv[1:]`.
- Package-level wrappers (FLG-262, MAY): every valued definer,
  `parse`/`parse_all`/`parse_command_line`, lookup, `set`/`changed`,
  arg accessors, marking, visiting and usage rendering — one thin
  delegation per upstream package function, all going through
  `command_line()`.
- FLG-261 (MUST NOT) is honoured by omission: no Go `flag` interop
  (`AddGoFlag`, `AddGoFlagSet`, `PFlagFromGoFlag`, `CopyToGoFlagSet`,
  `ParseSkippedFlags`, `-test.*` skipping) and no `TextVar`/`GetText`
  exist in this port.

Toolchain adaptation — how a "process-global" exists at all on
Mojo 1.2.0 (details and probes in docs/decisions/w5-11-pflag-usage.md):

- Mojo 1.2 has no module-level mutable globals, no placement
  construction, and no safe way to resurrect an `ArcPointer` handle from
  external storage. The singleton therefore lives as the **raw bytes of
  one `FlagSet` value** in a pid-keyed page file under `TMPDIR`, and
  every `GlobalFlagSet` method round-trips it: copy the page bytes over
  a freshly constructed (allocation-free) dummy `FlagSet`, run the
  method on that live copy, write the bytes back, then *neuter* the
  copy's owning fields by overwriting them with the bit patterns of
  empty-constructed values so its destructor frees nothing the page
  still references. `try/finally` makes the write-back + neuter happen
  on every path, so the page never dangles.
- Stale adoption (a same-pid crashed predecessor's page file) is
  rejected by a canary: creation leaks a small marker allocation whose
  address + magic word are stored in the page header; a later load
  re-dereferences that address (unchecked byte-offset load, proven by
  probe) and only adopts the page if the marker still reads back. A
  dead process's heap is unmapped, so its canary can never validate.
- Consequences, documented as the price of the toolchain: the set is
  **not thread-safe** (upstream's package globals are not synchronised
  either), a `fork()` child gets a fresh `command_line()` (its pid
  differs), one leaked 64-byte marker and one page file per process
  that uses the global, and callers must use the handle's methods
  sequentially (each method is a load/mutate/store transaction; the
  handle never hands out an owning `FlagSet` copy, because dropping
  such a copy would free storage the page still points at).
"""

from std.collections import Dict, List
from std.ffi import external_call, c_int
from std.memory import Pointer
from std.sys import argv, size_of

from tui.binding import Binding
from tui.gocompat import GoDuration, GoTime, IP, IPMask, IPNet
from tui.pflag.flagset import (
    ErrorHandling,
    FlagError,
    FlagRef,
    FlagSet,
    NormalizerKind,
    OutputBuffer,
)

comptime I64 = Scalar[DType.int64]
comptime VoidPtr = Pointer[mut=True, I64, MutUntrackedOrigin]
comptime CharPtr = Pointer[mut=True, Scalar[DType.uint8], MutUntrackedOrigin]


struct _RawCell:
    """An opaque one-byte cell: `Pointer[_RawCell]` exists only to give
    unchecked byte-offset pointer *arithmetic* (a scalar pointee would
    load/store instead — probed in docs/decisions/w5-11-pflag-usage.md)."""

    var b: UInt8

    def __init__(out self):
        self.b = 0


comptime RawPtr = Pointer[mut=True, _RawCell, MutUntrackedOrigin]


def _advance(p: VoidPtr, delta: Int) -> VoidPtr:
    """`p + delta` bytes (unchecked)."""
    return p.unsafe_bitcast[RawPtr]()[unsafe_offset=delta].unsafe_bitcast[VoidPtr]()

comptime _PAGE_MAGIC = Int64(0x54554950464731)  # "TUIPFG1"
comptime _CANARY_MAGIC = Int64(0x54554943414E41)  # "TUICANA"
comptime _O_RDWR = 2  # portable across macOS/Linux
comptime _FS_SIZE = size_of[FlagSet]()
comptime _HEADER_I64S = 4  # magic, body size, canary address, canary magic
comptime _PAGE_BYTES = 8 * _HEADER_I64S + _FS_SIZE
comptime _PERMS = 384  # 0o600


# ---------------------------------------------------------------------------
# libc plumbing (same external_call style as src/term/tty.mojo)
# ---------------------------------------------------------------------------


def _ptr_to_int(p: VoidPtr) -> Int:
    """The address of `p` as an integer: `memcpy(p, q, 0)` returns its
    first argument, and declaring the return type `Int64` reads the same
    return register as an integer (probed in the W5.11 decision doc)."""
    return Int(external_call["memcpy", I64](p, p, 0))


def _getenv(key: String) raises -> String:
    """`getenv(3)`; unset variables read as ""."""
    var key_copy = String(key)
    var p: Optional[CharPtr] = external_call["getenv", Optional[CharPtr]](
        key_copy.as_c_string_span()
    )
    if p is None:
        return ""
    var q = p[]
    var n: Int = 0
    while Int(q[unsafe_offset=n]) != 0:
        n += 1
    var bs = List[UInt8](capacity=n)
    var i: Int = 0
    while i < n:
        bs.append(q[unsafe_offset=i])
        i += 1
    return String(unsafe_from_utf8=Span[UInt8](bs))


def _page_path() raises -> String:
    """The pid-keyed page file path (TMPDIR when set, /tmp otherwise)."""
    var tmp = _getenv("TMPDIR")
    if tmp == "":
        tmp = "/tmp"
    var pid = Int(external_call["getpid", c_int]())
    var name = tmp
    if not name.endswith("/"):
        name += "/"
    return name + "tui-pflag-command-line-" + String(pid) + ".bin"


def _read_exact(fd: Int, dst: VoidPtr, want: Int, base: Int) raises -> Int:
    """`pread(2)` loop starting at file offset `base`; returns bytes
    read (short at EOF). The offset is explicit so the header and body
    reads compose."""
    var got: Int = 0
    while got < want:
        var n = Int(
            external_call["pread", Int](
                c_int(fd),
                dst,
                Int64(want - got),
                Int64(base + got),
            )
        )
        if n <= 0:
            return got
        got += n
    return got


def _write_exact(fd: Int, src: VoidPtr, want: Int, base: Int) raises -> None:
    """`pwrite(2)` loop starting at file offset `base`; raises on a
    short write. The offset is explicit (not the fd position) so the
    header and body writes compose."""
    var put: Int = 0
    while put < want:
        var n = Int(
            external_call["pwrite", Int](
                c_int(fd),
                src,
                Int64(want - put),
                Int64(base + put),
            )
        )
        if n <= 0:
            raise Error("pflag: short write on the CommandLine page")
        put += n


# ---------------------------------------------------------------------------
# The page: load-or-create, store, neuter
# ---------------------------------------------------------------------------


def _leak_canary() raises -> Int:
    """A deliberately leaked marker allocation; its address is the
    page-ownership canary. It is never freed, so it stays mapped for
    the whole process and no later process can validate it."""
    var marker = external_call["malloc", VoidPtr](64)
    marker.unsafe_store(_CANARY_MAGIC)
    return _ptr_to_int(marker)


def _canary_reads_back(canary_addr: Int, probe_base: VoidPtr) -> Bool:
    """True when `canary_addr` still holds the canary magic. The load
    goes through an unchecked byte offset from a live pointer
    (`probe_base[unsafe_offset=delta]` loads the word at
    `probe_base + delta`), so a stale page from a dead process (unmapped
    heap) either faults into `False` territory or reads a mismatched
    word."""
    var base_addr = _ptr_to_int(probe_base)
    # [unsafe_offset=k] on Pointer[Int64] addresses element k, and both
    # addresses are malloc-aligned, so the byte delta is element-sized.
    var delta = (canary_addr - base_addr) // 8
    var word = probe_base[unsafe_offset=delta]
    return word == _CANARY_MAGIC



def _create_page(path: String) raises -> Int:
    """Create (or truncate) the page file with `creat(2)` — its
    `O_CREAT|O_WRONLY|O_TRUNC` semantics are folded into the function,
    so no platform-dependent open flags are needed (macOS and Linux
    disagree on `O_CREAT`'s value). Returns the write fd."""
    var path_copy = String(path)
    var fd = Int(
        external_call["creat", c_int](path_copy.as_c_string_span(), c_int(_PERMS))
    )
    if fd < 0:
        raise Error("pflag: cannot create the CommandLine page " + path)
    return fd


def _fs_from_created(fd: Int) raises -> FlagSet:
    """Write the first page for a freshly created global set and return
    the live copy (its bytes are already in the page)."""
    var fs = FlagSet(String(argv()[0]), ErrorHandling.EXIT_ON_ERROR)
    var canary = _leak_canary()
    var header = external_call["malloc", VoidPtr](8 * _HEADER_I64S)
    header.unsafe_store(_PAGE_MAGIC)
    header[unsafe_offset=1] = Int64(_FS_SIZE)
    header[unsafe_offset=2] = Int64(canary)
    header[unsafe_offset=3] = _CANARY_MAGIC
    _write_exact(fd, header, 8 * _HEADER_I64S, 0)
    var body = external_call["malloc", VoidPtr](_FS_SIZE)
    _ = external_call["memcpy", I64](
        body, Pointer(to=fs), Int64(_FS_SIZE)
    )
    _write_exact(fd, body, _FS_SIZE, 8 * _HEADER_I64S)
    _ = external_call["free", c_int](body)
    _ = external_call["close", c_int](c_int(fd))
    _ = external_call["free", c_int](header)
    return fs^


def _load_or_create() raises -> FlagSet:
    """Copy the page's `FlagSet` bytes over an allocation-free dummy
    (FLG-260's lazy creation), or create the set — named `argv[0]`,
    `ExitOnError` — and write the first page."""
    var path = _page_path()
    var path_copy = String(path)
    var fd = Int(
        external_call["open", c_int](
            path_copy.as_c_string_span(), c_int(_O_RDWR), c_int(0)
        )
    )
    if fd < 0:
        fd = _create_page(path)
        return _fs_from_created(fd)^

    var header = external_call["malloc", VoidPtr](8 * _HEADER_I64S)
    var got = _read_exact(fd, header, 8 * _HEADER_I64S, 0)
    var usable = got == 8 * _HEADER_I64S
    if usable:
        usable = (
            header[unsafe_offset=0] == _PAGE_MAGIC
            and header[unsafe_offset=1] == Int64(_FS_SIZE)
            and header[unsafe_offset=3] == _CANARY_MAGIC
        )
    if usable:
        usable = _canary_reads_back(Int(header[unsafe_offset=2]), header)

    var fs = FlagSet("", ErrorHandling.CONTINUE_ON_ERROR)
    if usable:
        var scratch = external_call["malloc", VoidPtr](_FS_SIZE)
        var body = _read_exact(fd, scratch, _FS_SIZE, 8 * _HEADER_I64S)
        _ = external_call["close", c_int](c_int(fd))
        if body == _FS_SIZE:
            _ = external_call["memcpy", I64](
                Pointer(to=fs),
                scratch,
                Int64(_FS_SIZE),
            )
            _ = external_call["free", c_int](scratch)
            return fs^
        # Short body: recreate below.
        _ = external_call["free", c_int](scratch)
        fs = FlagSet(String(argv()[0]), ErrorHandling.EXIT_ON_ERROR)
        fd = _create_page(path)
        return _fs_from_created(fd)^
    else:
        _ = external_call["close", c_int](c_int(fd))
        fs = FlagSet(String(argv()[0]), ErrorHandling.EXIT_ON_ERROR)
        fd = _create_page(path)
        return _fs_from_created(fd)^


def _store_page(ref fs: FlagSet) raises -> None:
    """Write the live copy's bytes back to the page file, preserving the
    creation canary words (their marker allocation cannot be re-derived,
    so the existing header is read back and reused)."""
    var path = _page_path()
    var path_copy = String(path)
    var fd = Int(
        external_call["open", c_int](
            path_copy.as_c_string_span(), c_int(_O_RDWR), c_int(0)
        )
    )
    if fd < 0:
        raise Error("pflag: cannot reopen the CommandLine page " + path)
    var header = external_call["malloc", VoidPtr](8 * _HEADER_I64S)
    var got = _read_exact(fd, header, 8 * _HEADER_I64S, 0)
    if got != 8 * _HEADER_I64S:
        _ = external_call["close", c_int](c_int(fd))
        _ = external_call["free", c_int](header)
        raise Error("pflag: short header on the CommandLine page " + path)
    if not (
        header[unsafe_offset=0] == _PAGE_MAGIC
        and header[unsafe_offset=1] == Int64(_FS_SIZE)
        and header[unsafe_offset=3] == _CANARY_MAGIC
    ):
        _ = external_call["close", c_int](c_int(fd))
        _ = external_call["free", c_int](header)
        raise Error("pflag: corrupt header on the CommandLine page " + path)
    header.unsafe_store(_PAGE_MAGIC)
    header[unsafe_offset=1] = Int64(_FS_SIZE)
    _write_exact(fd, header, 8 * _HEADER_I64S, 0)
    var body = external_call["malloc", VoidPtr](_FS_SIZE)
    _ = external_call["memcpy", I64](
        body, Pointer(to=fs), Int64(_FS_SIZE)
    )
    _write_exact(fd, body, _FS_SIZE, 8 * _HEADER_I64S)
    _ = external_call["free", c_int](body)
    _ = external_call["close", c_int](c_int(fd))
    _ = external_call["free", c_int](header)


def _neuter(ref fs: FlagSet) raises -> None:
    """Overwrite every owning field of the live copy with the bit
    pattern of an empty-constructed value, so the copy's destructor
    frees nothing the page still references. Raw `memcpy` bypasses the
    destructors of the overwritten patterns, which is safe because the
    empty patterns own no heap storage."""
    var e_name = String()
    _ = external_call["memcpy", I64](
        Pointer(to=fs._name),
        Pointer(to=e_name),
        Int64(size_of[String]()),
    )
    var e_formal = Dict[String, FlagRef]()
    _ = external_call["memcpy", I64](
        Pointer(to=fs._formal),
        Pointer(to=e_formal),
        Int64(size_of[Dict[String, FlagRef]]()),
    )
    var e_ordered_formal = List[FlagRef]()
    _ = external_call["memcpy", I64](
        Pointer(to=fs._ordered_formal),
        Pointer(to=e_ordered_formal),
        Int64(size_of[List[FlagRef]]()),
    )
    var e_actual = Dict[String, FlagRef]()
    _ = external_call["memcpy", I64](
        Pointer(to=fs._actual),
        Pointer(to=e_actual),
        Int64(size_of[Dict[String, FlagRef]]()),
    )
    var e_ordered_actual = List[FlagRef]()
    _ = external_call["memcpy", I64](
        Pointer(to=fs._ordered_actual),
        Pointer(to=e_ordered_actual),
        Int64(size_of[List[FlagRef]]()),
    )
    var e_shorthands = Dict[Int, FlagRef]()
    _ = external_call["memcpy", I64](
        Pointer(to=fs._shorthands),
        Pointer(to=e_shorthands),
        Int64(size_of[Dict[Int, FlagRef]]()),
    )
    var e_args = List[String]()
    _ = external_call["memcpy", I64](
        Pointer(to=fs._args),
        Pointer(to=e_args),
        Int64(size_of[List[String]]()),
    )
    var e_output = Optional[OutputBuffer](None)
    _ = external_call["memcpy", I64](
        Pointer(to=fs._output),
        Pointer(to=e_output),
        Int64(size_of[Optional[OutputBuffer]]()),
    )


def _store_and_neuter(ref fs: FlagSet) raises -> None:
    """The `finally` half of every method transaction (see the module
    docstring): write the bytes back, then neuter the copy."""
    _store_page(fs)
    _neuter(fs)


# ---------------------------------------------------------------------------
# The global handle (FLG-260)
# ---------------------------------------------------------------------------


struct GlobalFlagSet(Copyable, Movable):
    """A handle to the process-global `CommandLine` set.

    Zero-sized: every method is a load/mutate/store transaction against
    the page file, so any number of handles observe one set. Use the
    methods (or the package-level wrappers) sequentially; the handle
    never exposes an owning `FlagSet` copy.
    """

    def __init__(out self):
        pass

    # -- definers (FLG-262; FLG-285's generic core does the work) -------

    def bool(
        self, name: String, default_value: Bool, usage: String, short: String = ""
    ) raises -> Binding[Bool]:
        var fs = _load_or_create()
        try:
            return fs.bool(name, default_value, usage, short)
        finally:
            _store_and_neuter(fs)

    def count(
        self, name: String, usage: String, short: String = ""
    ) raises -> Binding[Int]:
        var fs = _load_or_create()
        try:
            return fs.count(name, usage, short)
        finally:
            _store_and_neuter(fs)

    def string(
        self, name: String, default_value: String, usage: String, short: String = ""
    ) raises -> Binding[String]:
        var fs = _load_or_create()
        try:
            return fs.string(name, default_value, usage, short)
        finally:
            _store_and_neuter(fs)

    def int(
        self, name: String, default_value: Int, usage: String, short: String = ""
    ) raises -> Binding[Int]:
        var fs = _load_or_create()
        try:
            return fs.int(name, default_value, usage, short)
        finally:
            _store_and_neuter(fs)

    def int8(
        self, name: String, default_value: Int8, usage: String, short: String = ""
    ) raises -> Binding[Int8]:
        var fs = _load_or_create()
        try:
            return fs.int8(name, default_value, usage, short)
        finally:
            _store_and_neuter(fs)

    def int16(
        self, name: String, default_value: Int16, usage: String, short: String = ""
    ) raises -> Binding[Int16]:
        var fs = _load_or_create()
        try:
            return fs.int16(name, default_value, usage, short)
        finally:
            _store_and_neuter(fs)

    def int32(
        self, name: String, default_value: Int32, usage: String, short: String = ""
    ) raises -> Binding[Int32]:
        var fs = _load_or_create()
        try:
            return fs.int32(name, default_value, usage, short)
        finally:
            _store_and_neuter(fs)

    def int64(
        self, name: String, default_value: Int64, usage: String, short: String = ""
    ) raises -> Binding[Int64]:
        var fs = _load_or_create()
        try:
            return fs.int64(name, default_value, usage, short)
        finally:
            _store_and_neuter(fs)

    def uint(
        self, name: String, default_value: UInt, usage: String, short: String = ""
    ) raises -> Binding[UInt]:
        var fs = _load_or_create()
        try:
            return fs.uint(name, default_value, usage, short)
        finally:
            _store_and_neuter(fs)

    def uint8(
        self, name: String, default_value: UInt8, usage: String, short: String = ""
    ) raises -> Binding[UInt8]:
        var fs = _load_or_create()
        try:
            return fs.uint8(name, default_value, usage, short)
        finally:
            _store_and_neuter(fs)

    def uint16(
        self, name: String, default_value: UInt16, usage: String, short: String = ""
    ) raises -> Binding[UInt16]:
        var fs = _load_or_create()
        try:
            return fs.uint16(name, default_value, usage, short)
        finally:
            _store_and_neuter(fs)

    def uint32(
        self, name: String, default_value: UInt32, usage: String, short: String = ""
    ) raises -> Binding[UInt32]:
        var fs = _load_or_create()
        try:
            return fs.uint32(name, default_value, usage, short)
        finally:
            _store_and_neuter(fs)

    def uint64(
        self, name: String, default_value: UInt64, usage: String, short: String = ""
    ) raises -> Binding[UInt64]:
        var fs = _load_or_create()
        try:
            return fs.uint64(name, default_value, usage, short)
        finally:
            _store_and_neuter(fs)

    def float32(
        self, name: String, default_value: Float32, usage: String, short: String = ""
    ) raises -> Binding[Float32]:
        var fs = _load_or_create()
        try:
            return fs.float32(name, default_value, usage, short)
        finally:
            _store_and_neuter(fs)

    def float64(
        self, name: String, default_value: Float64, usage: String, short: String = ""
    ) raises -> Binding[Float64]:
        var fs = _load_or_create()
        try:
            return fs.float64(name, default_value, usage, short)
        finally:
            _store_and_neuter(fs)

    def duration(
        self,
        name: String,
        default_value: GoDuration,
        usage: String,
        short: String = "",
    ) raises -> Binding[GoDuration]:
        var fs = _load_or_create()
        try:
            return fs.duration(name, default_value, usage, short)
        finally:
            _store_and_neuter(fs)

    def ip(
        self, name: String, default_value: IP, usage: String, short: String = ""
    ) raises -> Binding[IP]:
        var fs = _load_or_create()
        try:
            return fs.ip(name, default_value, usage, short)
        finally:
            _store_and_neuter(fs)

    def ip_mask(
        self, name: String, default_value: IPMask, usage: String, short: String = ""
    ) raises -> Binding[IPMask]:
        var fs = _load_or_create()
        try:
            return fs.ip_mask(name, default_value, usage, short)
        finally:
            _store_and_neuter(fs)

    def ip_net(
        self, name: String, default_value: IPNet, usage: String, short: String = ""
    ) raises -> Binding[IPNet]:
        var fs = _load_or_create()
        try:
            return fs.ip_net(name, default_value, usage, short)
        finally:
            _store_and_neuter(fs)

    def bytes_hex(
        self, name: String, default_value: List[UInt8], usage: String, short: String = ""
    ) raises -> Binding[List[UInt8]]:
        var fs = _load_or_create()
        try:
            return fs.bytes_hex(name, default_value, usage, short)
        finally:
            _store_and_neuter(fs)

    def bytes_base64(
        self, name: String, default_value: List[UInt8], usage: String, short: String = ""
    ) raises -> Binding[List[UInt8]]:
        var fs = _load_or_create()
        try:
            return fs.bytes_base64(name, default_value, usage, short)
        finally:
            _store_and_neuter(fs)

    def time(
        self, name: String, default_value: GoTime, usage: String, short: String = ""
    ) raises -> Binding[GoTime]:
        var fs = _load_or_create()
        try:
            return fs.time(name, default_value, usage, short)
        finally:
            _store_and_neuter(fs)

    def bool_slice(
        self,
        name: String,
        default_value: List[Bool],
        usage: String,
        short: String = "",
    ) raises -> Binding[List[Bool]]:
        var fs = _load_or_create()
        try:
            return fs.bool_slice(name, default_value, usage, short)
        finally:
            _store_and_neuter(fs)

    def int_slice(
        self, name: String, default_value: List[Int], usage: String, short: String = ""
    ) raises -> Binding[List[Int]]:
        var fs = _load_or_create()
        try:
            return fs.int_slice(name, default_value, usage, short)
        finally:
            _store_and_neuter(fs)

    def int32_slice(
        self,
        name: String,
        default_value: List[Int32],
        usage: String,
        short: String = "",
    ) raises -> Binding[List[Int32]]:
        var fs = _load_or_create()
        try:
            return fs.int32_slice(name, default_value, usage, short)
        finally:
            _store_and_neuter(fs)

    def int64_slice(
        self,
        name: String,
        default_value: List[Int64],
        usage: String,
        short: String = "",
    ) raises -> Binding[List[Int64]]:
        var fs = _load_or_create()
        try:
            return fs.int64_slice(name, default_value, usage, short)
        finally:
            _store_and_neuter(fs)

    def uint_slice(
        self,
        name: String,
        default_value: List[UInt],
        usage: String,
        short: String = "",
    ) raises -> Binding[List[UInt]]:
        var fs = _load_or_create()
        try:
            return fs.uint_slice(name, default_value, usage, short)
        finally:
            _store_and_neuter(fs)

    def float32_slice(
        self,
        name: String,
        default_value: List[Float32],
        usage: String,
        short: String = "",
    ) raises -> Binding[List[Float32]]:
        var fs = _load_or_create()
        try:
            return fs.float32_slice(name, default_value, usage, short)
        finally:
            _store_and_neuter(fs)

    def float64_slice(
        self,
        name: String,
        default_value: List[Float64],
        usage: String,
        short: String = "",
    ) raises -> Binding[List[Float64]]:
        var fs = _load_or_create()
        try:
            return fs.float64_slice(name, default_value, usage, short)
        finally:
            _store_and_neuter(fs)

    def duration_slice(
        self,
        name: String,
        default_value: List[GoDuration],
        usage: String,
        short: String = "",
    ) raises -> Binding[List[GoDuration]]:
        var fs = _load_or_create()
        try:
            return fs.duration_slice(name, default_value, usage, short)
        finally:
            _store_and_neuter(fs)

    def ip_slice(
        self, name: String, default_value: List[IP], usage: String, short: String = ""
    ) raises -> Binding[List[IP]]:
        var fs = _load_or_create()
        try:
            return fs.ip_slice(name, default_value, usage, short)
        finally:
            _store_and_neuter(fs)

    def ip_net_slice(
        self,
        name: String,
        default_value: List[IPNet],
        usage: String,
        short: String = "",
    ) raises -> Binding[List[IPNet]]:
        var fs = _load_or_create()
        try:
            return fs.ip_net_slice(name, default_value, usage, short)
        finally:
            _store_and_neuter(fs)

    def string_slice(
        self,
        name: String,
        default_value: List[String],
        usage: String,
        short: String = "",
    ) raises -> Binding[List[String]]:
        var fs = _load_or_create()
        try:
            return fs.string_slice(name, default_value, usage, short)
        finally:
            _store_and_neuter(fs)

    def string_array(
        self,
        name: String,
        default_value: List[String],
        usage: String,
        short: String = "",
    ) raises -> Binding[List[String]]:
        var fs = _load_or_create()
        try:
            return fs.string_array(name, default_value, usage, short)
        finally:
            _store_and_neuter(fs)

    def string_to_string(
        self,
        name: String,
        default_value: Dict[String, String],
        usage: String,
        short: String = "",
    ) raises -> Binding[Dict[String, String]]:
        var fs = _load_or_create()
        try:
            return fs.string_to_string(name, default_value, usage, short)
        finally:
            _store_and_neuter(fs)

    def string_to_int(
        self,
        name: String,
        default_value: Dict[String, Int],
        usage: String,
        short: String = "",
    ) raises -> Binding[Dict[String, Int]]:
        var fs = _load_or_create()
        try:
            return fs.string_to_int(name, default_value, usage, short)
        finally:
            _store_and_neuter(fs)

    def string_to_int64(
        self,
        name: String,
        default_value: Dict[String, Int],
        usage: String,
        short: String = "",
    ) raises -> Binding[Dict[String, Int]]:
        var fs = _load_or_create()
        try:
            return fs.string_to_int64(name, default_value, usage, short)
        finally:
            _store_and_neuter(fs)

    # -- marking and configuration --------------------------------------

    def mark_deprecated(self, name: String, message: String) raises -> Optional[FlagError]:
        var fs = _load_or_create()
        try:
            return fs.mark_deprecated(name, message)
        finally:
            _store_and_neuter(fs)

    def mark_shorthand_deprecated(
        self, name: String, message: String
    ) raises -> Optional[FlagError]:
        var fs = _load_or_create()
        try:
            return fs.mark_shorthand_deprecated(name, message)
        finally:
            _store_and_neuter(fs)

    def mark_hidden(self, name: String) raises -> Optional[FlagError]:
        var fs = _load_or_create()
        try:
            return fs.mark_hidden(name)
        finally:
            _store_and_neuter(fs)

    def set_interspersed(self, b: Bool) raises -> None:
        var fs = _load_or_create()
        try:
            fs.set_interspersed(b)
        finally:
            _store_and_neuter(fs)

    def set_normalize_func(self, kind: NormalizerKind) raises -> None:
        var fs = _load_or_create()
        try:
            fs.set_normalize_func(kind)
        finally:
            _store_and_neuter(fs)

    # -- lookup, parse, accessors ---------------------------------------

    def lookup(self, name: String) raises -> Optional[FlagRef]:
        var fs = _load_or_create()
        try:
            return fs.lookup(name)
        finally:
            _store_and_neuter(fs)

    def shorthand_lookup(self, name: String) raises -> Optional[FlagRef]:
        var fs = _load_or_create()
        try:
            return fs.shorthand_lookup(name)
        finally:
            _store_and_neuter(fs)

    def set(self, name: String, value: String) raises -> Optional[FlagError]:
        var fs = _load_or_create()
        try:
            return fs.set(name, value)
        finally:
            _store_and_neuter(fs)

    def changed(self, name: String) raises -> Bool:
        var fs = _load_or_create()
        try:
            return fs.changed(name)
        finally:
            _store_and_neuter(fs)

    def parse(self, arguments: List[String]) raises -> Optional[FlagError]:
        var fs = _load_or_create()
        try:
            return fs.parse(arguments)
        finally:
            _store_and_neuter(fs)

    def parse_all[
        cb: def(FlagRef, String) capturing raises -> None
    ](self, arguments: List[String]) raises -> Optional[FlagError]:
        var fs = _load_or_create()
        try:
            return fs.parse_all[cb](arguments)
        finally:
            _store_and_neuter(fs)

    def args(self) raises -> List[String]:
        var fs = _load_or_create()
        try:
            return fs.args()
        finally:
            _store_and_neuter(fs)

    def arg(self, i: Int) raises -> String:
        var fs = _load_or_create()
        try:
            return fs.arg(i)
        finally:
            _store_and_neuter(fs)

    def n_arg(self) raises -> Int:
        var fs = _load_or_create()
        try:
            return fs.n_arg()
        finally:
            _store_and_neuter(fs)

    def n_flag(self) raises -> Int:
        var fs = _load_or_create()
        try:
            return fs.n_flag()
        finally:
            _store_and_neuter(fs)

    def args_len_at_dash(self) raises -> Int:
        var fs = _load_or_create()
        try:
            return fs.args_len_at_dash()
        finally:
            _store_and_neuter(fs)

    def visit_all[cb: def(FlagRef) capturing raises -> None](self) raises -> None:
        var fs = _load_or_create()
        try:
            fs.visit_all[cb]()
        finally:
            _store_and_neuter(fs)

    def visit[cb: def(FlagRef) capturing raises -> None](self) raises -> None:
        var fs = _load_or_create()
        try:
            fs.visit[cb]()
        finally:
            _store_and_neuter(fs)

    def has_flags(self) raises -> Bool:
        var fs = _load_or_create()
        try:
            return fs.has_flags()
        finally:
            _store_and_neuter(fs)

    def has_available_flags(self) raises -> Bool:
        var fs = _load_or_create()
        try:
            return fs.has_available_flags()
        finally:
            _store_and_neuter(fs)

    # -- usage rendering --------------------------------------------------

    def usage(self) raises -> None:
        var fs = _load_or_create()
        try:
            fs.usage()
        finally:
            _store_and_neuter(fs)

    def print_defaults(self) raises -> None:
        var fs = _load_or_create()
        try:
            fs.print_defaults()
        finally:
            _store_and_neuter(fs)

    def flag_usages(self) raises -> String:
        var fs = _load_or_create()
        try:
            return fs.flag_usages()
        finally:
            _store_and_neuter(fs)

    def flag_usages_wrapped(self, cols: Int) raises -> String:
        var fs = _load_or_create()
        try:
            return fs.flag_usages_wrapped(cols)
        finally:
            _store_and_neuter(fs)


# ---------------------------------------------------------------------------
# Package-level API (FLG-260 / FLG-262)
# ---------------------------------------------------------------------------


def command_line() raises -> GlobalFlagSet:
    """The process-global `CommandLine` set (FLG-260): lazily created,
    named `argv[0]`, `ExitOnError`. Every handle shares one set (see
    `GlobalFlagSet`)."""
    return GlobalFlagSet()


def parse_command_line() raises -> Optional[FlagError]:
    """`pflag.Parse()`: parse `argv[1:]` on the global set (FLG-260).
    Under its `ExitOnError` mode errors never return — help exits 0,
    everything else prints usage then the message and exits 2."""
    var g = command_line()
    var rest = List[String]()
    var raw = argv()
    var i: Int = 1
    while i < len(raw):
        rest.append(raw[i])
        i += 1
    return g.parse(rest)


def parse(arguments: List[String]) raises -> Optional[FlagError]:
    """Package-level `Parse` over an explicit argument vector (FLG-262)."""
    var g = command_line()
    return g.parse(arguments)


# -- package-level definers and accessors (FLG-262; one thin
#    delegation per upstream package function, generated shape) ------

def bool(
    name: String, default_value: Bool, usage: String, short: String = ""
) raises -> Binding[Bool]:
    """Package-level `pflag.bool` (FLG-262)."""
    var g = command_line()
    return g.bool(name, default_value, usage, short)


def count(name: String, usage: String, short: String = "") raises -> Binding[Int]:
    """Package-level `pflag.count` (FLG-262)."""
    var g = command_line()
    return g.count(name, usage, short)


def string(
    name: String, default_value: String, usage: String, short: String = ""
) raises -> Binding[String]:
    """Package-level `pflag.string` (FLG-262)."""
    var g = command_line()
    return g.string(name, default_value, usage, short)


def int(
    name: String, default_value: Int, usage: String, short: String = ""
) raises -> Binding[Int]:
    """Package-level `pflag.int` (FLG-262)."""
    var g = command_line()
    return g.int(name, default_value, usage, short)


def int8(
    name: String, default_value: Int8, usage: String, short: String = ""
) raises -> Binding[Int8]:
    """Package-level `pflag.int8` (FLG-262)."""
    var g = command_line()
    return g.int8(name, default_value, usage, short)


def int16(
    name: String, default_value: Int16, usage: String, short: String = ""
) raises -> Binding[Int16]:
    """Package-level `pflag.int16` (FLG-262)."""
    var g = command_line()
    return g.int16(name, default_value, usage, short)


def int32(
    name: String, default_value: Int32, usage: String, short: String = ""
) raises -> Binding[Int32]:
    """Package-level `pflag.int32` (FLG-262)."""
    var g = command_line()
    return g.int32(name, default_value, usage, short)


def int64(
    name: String, default_value: Int64, usage: String, short: String = ""
) raises -> Binding[Int64]:
    """Package-level `pflag.int64` (FLG-262)."""
    var g = command_line()
    return g.int64(name, default_value, usage, short)


def uint(
    name: String, default_value: UInt, usage: String, short: String = ""
) raises -> Binding[UInt]:
    """Package-level `pflag.uint` (FLG-262)."""
    var g = command_line()
    return g.uint(name, default_value, usage, short)


def uint8(
    name: String, default_value: UInt8, usage: String, short: String = ""
) raises -> Binding[UInt8]:
    """Package-level `pflag.uint8` (FLG-262)."""
    var g = command_line()
    return g.uint8(name, default_value, usage, short)


def uint16(
    name: String, default_value: UInt16, usage: String, short: String = ""
) raises -> Binding[UInt16]:
    """Package-level `pflag.uint16` (FLG-262)."""
    var g = command_line()
    return g.uint16(name, default_value, usage, short)


def uint32(
    name: String, default_value: UInt32, usage: String, short: String = ""
) raises -> Binding[UInt32]:
    """Package-level `pflag.uint32` (FLG-262)."""
    var g = command_line()
    return g.uint32(name, default_value, usage, short)


def uint64(
    name: String, default_value: UInt64, usage: String, short: String = ""
) raises -> Binding[UInt64]:
    """Package-level `pflag.uint64` (FLG-262)."""
    var g = command_line()
    return g.uint64(name, default_value, usage, short)


def float32(
    name: String, default_value: Float32, usage: String, short: String = ""
) raises -> Binding[Float32]:
    """Package-level `pflag.float32` (FLG-262)."""
    var g = command_line()
    return g.float32(name, default_value, usage, short)


def float64(
    name: String, default_value: Float64, usage: String, short: String = ""
) raises -> Binding[Float64]:
    """Package-level `pflag.float64` (FLG-262)."""
    var g = command_line()
    return g.float64(name, default_value, usage, short)


def duration(
    name: String, default_value: GoDuration, usage: String, short: String = ""
) raises -> Binding[GoDuration]:
    """Package-level `pflag.duration` (FLG-262)."""
    var g = command_line()
    return g.duration(name, default_value, usage, short)


def ip(
    name: String, default_value: IP, usage: String, short: String = ""
) raises -> Binding[IP]:
    """Package-level `pflag.ip` (FLG-262)."""
    var g = command_line()
    return g.ip(name, default_value, usage, short)


def ipmask(
    name: String, default_value: IPMask, usage: String, short: String = ""
) raises -> Binding[IPMask]:
    """Package-level `pflag.ip_mask` (FLG-262)."""
    var g = command_line()
    return g.ip_mask(name, default_value, usage, short)


def ipnet(
    name: String, default_value: IPNet, usage: String, short: String = ""
) raises -> Binding[IPNet]:
    """Package-level `pflag.ip_net` (FLG-262)."""
    var g = command_line()
    return g.ip_net(name, default_value, usage, short)


def byteshex(
    name: String, default_value: List[UInt8], usage: String, short: String = ""
) raises -> Binding[List[UInt8]]:
    """Package-level `pflag.bytes_hex` (FLG-262)."""
    var g = command_line()
    return g.bytes_hex(name, default_value, usage, short)


def bytesbase64(
    name: String, default_value: List[UInt8], usage: String, short: String = ""
) raises -> Binding[List[UInt8]]:
    """Package-level `pflag.bytes_base64` (FLG-262)."""
    var g = command_line()
    return g.bytes_base64(name, default_value, usage, short)


def time(
    name: String, default_value: GoTime, usage: String, short: String = ""
) raises -> Binding[GoTime]:
    """Package-level `pflag.time` (FLG-262)."""
    var g = command_line()
    return g.time(name, default_value, usage, short)


def boolslice(
    name: String, default_value: List[Bool], usage: String, short: String = ""
) raises -> Binding[List[Bool]]:
    """Package-level `pflag.bool_slice` (FLG-262)."""
    var g = command_line()
    return g.bool_slice(name, default_value, usage, short)


def intslice(
    name: String, default_value: List[Int], usage: String, short: String = ""
) raises -> Binding[List[Int]]:
    """Package-level `pflag.int_slice` (FLG-262)."""
    var g = command_line()
    return g.int_slice(name, default_value, usage, short)


def int32slice(
    name: String, default_value: List[Int32], usage: String, short: String = ""
) raises -> Binding[List[Int32]]:
    """Package-level `pflag.int32_slice` (FLG-262)."""
    var g = command_line()
    return g.int32_slice(name, default_value, usage, short)


def int64slice(
    name: String, default_value: List[Int64], usage: String, short: String = ""
) raises -> Binding[List[Int64]]:
    """Package-level `pflag.int64_slice` (FLG-262)."""
    var g = command_line()
    return g.int64_slice(name, default_value, usage, short)


def uintslice(
    name: String, default_value: List[UInt], usage: String, short: String = ""
) raises -> Binding[List[UInt]]:
    """Package-level `pflag.uint_slice` (FLG-262)."""
    var g = command_line()
    return g.uint_slice(name, default_value, usage, short)


def float32slice(
    name: String, default_value: List[Float32], usage: String, short: String = ""
) raises -> Binding[List[Float32]]:
    """Package-level `pflag.float32_slice` (FLG-262)."""
    var g = command_line()
    return g.float32_slice(name, default_value, usage, short)


def float64slice(
    name: String, default_value: List[Float64], usage: String, short: String = ""
) raises -> Binding[List[Float64]]:
    """Package-level `pflag.float64_slice` (FLG-262)."""
    var g = command_line()
    return g.float64_slice(name, default_value, usage, short)


def durationslice(
    name: String, default_value: List[GoDuration], usage: String, short: String = ""
) raises -> Binding[List[GoDuration]]:
    """Package-level `pflag.duration_slice` (FLG-262)."""
    var g = command_line()
    return g.duration_slice(name, default_value, usage, short)


def ipslice(
    name: String, default_value: List[IP], usage: String, short: String = ""
) raises -> Binding[List[IP]]:
    """Package-level `pflag.ip_slice` (FLG-262)."""
    var g = command_line()
    return g.ip_slice(name, default_value, usage, short)


def ipnetslice(
    name: String, default_value: List[IPNet], usage: String, short: String = ""
) raises -> Binding[List[IPNet]]:
    """Package-level `pflag.ip_net_slice` (FLG-262)."""
    var g = command_line()
    return g.ip_net_slice(name, default_value, usage, short)


def stringslice(
    name: String, default_value: List[String], usage: String, short: String = ""
) raises -> Binding[List[String]]:
    """Package-level `pflag.string_slice` (FLG-262)."""
    var g = command_line()
    return g.string_slice(name, default_value, usage, short)


def stringarray(
    name: String, default_value: List[String], usage: String, short: String = ""
) raises -> Binding[List[String]]:
    """Package-level `pflag.string_array` (FLG-262)."""
    var g = command_line()
    return g.string_array(name, default_value, usage, short)


def stringtostring(
    name: String, default_value: Dict[String, String], usage: String, short: String = ""
) raises -> Binding[Dict[String, String]]:
    """Package-level `pflag.string_to_string` (FLG-262)."""
    var g = command_line()
    return g.string_to_string(name, default_value, usage, short)


def stringtoint(
    name: String, default_value: Dict[String, Int], usage: String, short: String = ""
) raises -> Binding[Dict[String, Int]]:
    """Package-level `pflag.string_to_int` (FLG-262)."""
    var g = command_line()
    return g.string_to_int(name, default_value, usage, short)


def stringtoint64(
    name: String, default_value: Dict[String, Int], usage: String, short: String = ""
) raises -> Binding[Dict[String, Int]]:
    """Package-level `pflag.string_to_int64` (FLG-262)."""
    var g = command_line()
    return g.string_to_int64(name, default_value, usage, short)


def lookup(name: String) raises -> Optional[FlagRef]:
    """Package-level `pflag.lookup` (FLG-262)."""
    var g = command_line()
    return g.lookup(name)


def set(name: String, value: String) raises -> Optional[FlagError]:
    """Package-level `pflag.set` (FLG-262)."""
    var g = command_line()
    return g.set(name, value)


def changed(name: String) raises -> Bool:
    """Package-level `pflag.changed` (FLG-262)."""
    var g = command_line()
    return g.changed(name)


def args() raises -> List[String]:
    """Package-level `pflag.args` (FLG-262)."""
    var g = command_line()
    return g.args()


def arg(i: Int) raises -> String:
    """Package-level `pflag.arg` (FLG-262)."""
    var g = command_line()
    return g.arg(i)


def n_arg() raises -> Int:
    """Package-level `pflag.n_arg` (FLG-262)."""
    var g = command_line()
    return g.n_arg()


def n_flag() raises -> Int:
    """Package-level `pflag.n_flag` (FLG-262)."""
    var g = command_line()
    return g.n_flag()


def args_len_at_dash() raises -> Int:
    """Package-level `pflag.args_len_at_dash` (FLG-262)."""
    var g = command_line()
    return g.args_len_at_dash()


def flag_usages() raises -> String:
    """Package-level `pflag.flag_usages` (FLG-262)."""
    var g = command_line()
    return g.flag_usages()


def flag_usages_wrapped(cols: Int) raises -> String:
    """Package-level `pflag.flag_usages_wrapped` (FLG-262)."""
    var g = command_line()
    return g.flag_usages_wrapped(cols)


def has_flags() raises -> Bool:
    """Package-level `pflag.has_flags` (FLG-262)."""
    var g = command_line()
    return g.has_flags()


def has_available_flags() raises -> Bool:
    """Package-level `pflag.has_available_flags` (FLG-262)."""
    var g = command_line()
    return g.has_available_flags()


def mark_deprecated(name: String, message: String) raises -> Optional[FlagError]:
    """Package-level `pflag.mark_deprecated` (FLG-262)."""
    var g = command_line()
    return g.mark_deprecated(name, message)


def mark_shorthand_deprecated(name: String, message: String) raises -> Optional[FlagError]:
    """Package-level `pflag.mark_shorthand_deprecated` (FLG-262)."""
    var g = command_line()
    return g.mark_shorthand_deprecated(name, message)


def mark_hidden(name: String) raises -> Optional[FlagError]:
    """Package-level `pflag.mark_hidden` (FLG-262)."""
    var g = command_line()
    return g.mark_hidden(name)


def set_interspersed(b: Bool) raises:
    """Package-level `pflag.set_interspersed` (FLG-262)."""
    var g = command_line()
    g.set_interspersed(b)


def parse_all[
    cb: def(FlagRef, String) capturing raises -> None
](arguments: List[String]) raises -> Optional[FlagError]:
    """Package-level `ParseAll` over an explicit argument vector (FLG-262)."""
    var g = command_line()
    return g.parse_all[cb](arguments)


def visit_all[cb: def(FlagRef) capturing raises -> None]() raises -> None:
    """Package-level visiting of the global set's flags (FLG-262)."""
    var g = command_line()
    g.visit_all[cb]()


def visit[cb: def(FlagRef) capturing raises -> None]() raises -> None:
    """Package-level `VisitAll`-but-changed-only (FLG-262)."""
    var g = command_line()
    g.visit[cb]()


def usage() raises -> None:
    """Package-level default usage printer on the global set (FLG-262)."""
    var g = command_line()
    g.usage()


def print_defaults() raises -> None:
    """Package-level `PrintDefaults` on the global set (FLG-262)."""
    var g = command_line()
    g.print_defaults()


def set_normalize_func(kind: NormalizerKind) raises -> None:
    """Package-level normalizer choice on the global set (FLG-262)."""
    var g = command_line()
    g.set_normalize_func(kind)
