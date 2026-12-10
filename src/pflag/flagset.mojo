"""tui.pflag.flagset: Flag, FlagSet, errors, configuration and the parser
(10-pflag §3.3-§3.4; W5.8 scope: §4.1-§4.5, §4.24; W5.9: §4.6-§4.12).

Implemented here (task W5.8): FlagSet construction/configuration, flag
definition (generic `add[K]`/`add_var[K]` plus thin named wrappers,
FLG-285), lookup/set/changed/annotations/marking, normalization,
ordering/visiting/merging, the shared `Binding[T]` binding model
(FLG-280), shared `ArcPointer[Flag]` handles (FLG-282), definition-time
errors that raise after writing the upstream text to `output()`
(FLG-283), `Optional[FlagError]` returns (FLG-284), and the default
usage printer with an unwrapped `flag_usages()` (FLG-006; the wrapped
formatter is W5.11).

Implemented here (task W5.9): the parser — `parse`/`parse_all` and the
shared token loop (FLG-080..FLG-086), long flags (FLG-090..FLG-097),
shorthand clusters incl. README D12 consumption (FLG-100..FLG-113),
unknown-flag policies (FLG-120..FLG-128), help/failure modes/output
(FLG-130..FLG-137) and `parse_all` callbacks (FLG-150..FLG-152), all
ported from upstream `parseArgs`/`parseLongArg`/`parseShortArg`/
`parseSingleShortArg` at the pinned commit (behaviour only, per the
task rules).

Deferred by the work breakdown (and why): value kinds needing the
gocompat module (§4.13-§4.20, W5.10), usage wrapping (§4.21, W5.11),
the process-global set (§4.22, W5.11), typed getters (§4.20, W5.10).

Toolchain adaptations (Mojo 1.2.0; details and probes in
docs/decisions/w5-8-pflag-flagset.md):

- `NormalizeFn`/`UsageFn` cannot be storable struct fields (function
  values exist only as compile-time parameters), so the normalizer is a
  closed `NormalizerKind` enum covering every generator normalizer
  (identity, word_sep_dot, alias_old_valid, alias_dir_src) and only the
  default usage printer exists. Custom normalizers/usage hooks stay
  blocked on the toolchain (tracked).
- Everything crossing a generic boundary is pointer-shaped (`Binding`,
  `ArcPointer[Flag]`); that is the payload class the W0.2 spike proved
  safe.
- `output()` defaults to stderr, written through a `writev(2)` FFI (the
  obvious `write(2)` extern collides with the stdlib's own declaration
  and fails to lower).
"""

from std.collections import List
from std.ffi import external_call
from std.memory import ArcPointer, alloc, dealloc, Layout, Pointer
from std.utils import Variant

from tui.binding import Binding
from tui.gocompat import GoDuration, GoTime, IP, IPMask, IPNet
from tui.pflag.values import (
    CustomValue,
    FlagValue,
    FuncValue,
    Kind,
    KBool,
    KBoolFunc,
    KFunc,
    KCount,
    KString,
    KInt,
    KInt8,
    KInt16,
    KInt32,
    KInt64,
    KUint,
    KUint8,
    KUint16,
    KUint32,
    KUint64,
    KFloat32,
    KFloat64,
    KDuration,
    KIP,
    KIPMask,
    KIPNet,
    KBytesHex,
    KBytesBase64,
    KTime,
    KBoolSlice,
    KIntSlice,
    KInt32Slice,
    KInt64Slice,
    KUintSlice,
    KFloat32Slice,
    KFloat64Slice,
    KDurationSlice,
    KIPSlice,
    KIPNetSlice,
    KStringSlice,
    KStringArray,
    KStringToString,
    KStringToInt,
    KStringToInt64,
    ValueKind,
    fv_is_bool_flag,
    fv_kind,
    fv_set,
    fv_string,
    fv_type_name,
    go_quote,
    go_quote_rune,
    utf8_seq_len,
)

# ---------------------------------------------------------------------------
# Flag (10 §3.3) — defined first: FlagError carries a FlagRef
# ---------------------------------------------------------------------------


@fieldwise_init
struct Flag(Copyable, Movable):
    """One defined flag; held by sets through a shared `FlagRef`."""

    var name: String
    var shorthand: String
    var usage: String
    var value: FlagValue
    var def_value: String
    var changed: Bool
    var no_opt_def_val: String
    var deprecated: String
    var hidden: Bool
    var shorthand_deprecated: String
    var annotations: Dict[String, List[String]]


comptime FlagRef = ArcPointer[Flag]


# ---------------------------------------------------------------------------
# Configuration types (10 §3.3)
# ---------------------------------------------------------------------------


comptime USAGE_DEFAULT = 0
comptime USAGE_TEXT = 1
comptime USAGE_DEFAULTS_ONLY = 2
comptime USAGE_SILENT = 3


struct UsageFn(Copyable, Movable):
    """A storable usage callback (closed kinds, #125 / D-w0-3): the default
    printer, fixed text, defaults without the header, or nothing."""

    var kind: Int
    var text: String

    def __init__(out self, kind: Int = USAGE_DEFAULT, text: String = ""):
        self.kind = kind
        self.text = text


@fieldwise_init
struct ErrorHandling(Copyable, ImplicitlyCopyable, Movable):
    """The three error-handling modes, in upstream order (FLG-003)."""

    var _v: UInt8

    comptime CONTINUE_ON_ERROR = ErrorHandling(0)
    comptime EXIT_ON_ERROR = ErrorHandling(1)
    comptime PANIC_ON_ERROR = ErrorHandling(2)

    def __eq__(self, other: ErrorHandling) -> Bool:
        return self._v == other._v


@fieldwise_init
struct UnknownFlagsHandling(Copyable, ImplicitlyCopyable, Movable):
    """Unknown-flag policy (resolved by FLG-120 in the W5.9 parser)."""

    var _v: UInt8

    comptime ERROR_ON_UNKNOWN_FLAG = UnknownFlagsHandling(0)
    comptime IGNORE_UNKNOWN_FLAG = UnknownFlagsHandling(1)
    comptime PASS_UNKNOWN_FLAG_TO_ARGS = UnknownFlagsHandling(2)

    def __eq__(self, other: UnknownFlagsHandling) -> Bool:
        return self._v == other._v


@fieldwise_init
struct ParseErrorsAllowlist(Copyable, Movable):
    """Upstream `ParseErrorsAllowlist` (FLG-120; consumed by W5.9)."""

    var unknown_flags: Bool
    var unknown_flags_handling: UnknownFlagsHandling


@fieldwise_init
struct NormalizerKind(Copyable, ImplicitlyCopyable, Movable):
    """Flag-name normalizer, one of the generator's fixed set (FLG-060).

    A closed enum instead of a stored function pointer: struct fields
    cannot hold callable values on this toolchain. Every normalizer the
    goldens use (`identity | word_sep_dot | alias_old_valid |
    alias_dir_src`) is here; `set_normalize_func` taking an arbitrary
    function returns with the toolchain fix (tracked in the decision
    doc).
    """

    var _v: UInt8

    comptime IDENTITY = NormalizerKind(0)
    comptime WORD_SEP_DOT = NormalizerKind(1)
    comptime ALIAS_OLD_VALID = NormalizerKind(2)
    comptime ALIAS_DIR_SRC = NormalizerKind(3)

    def __eq__(self, other: NormalizerKind) -> Bool:
        return self._v == other._v


def normalize_name(kind: NormalizerKind, name: String) raises -> String:
    """Apply the normalizer (fixtures/format.json "normalizers")."""
    if kind == NormalizerKind.WORD_SEP_DOT or kind == NormalizerKind.ALIAS_OLD_VALID:
        var out = String()
        for c in name:
            if c == "-" or c == "_":
                out += "."
            else:
                out += c
        if kind == NormalizerKind.ALIAS_OLD_VALID and out == "old.valid.flag":
            return "valid.flag"
        return out
    if kind == NormalizerKind.ALIAS_DIR_SRC:
        if name == "dir":
            return "src"
        return name
    return name


# ---------------------------------------------------------------------------
# Output plumbing (FLG-005, FLG-136)
# ---------------------------------------------------------------------------


comptime _BytePtr = Pointer[mut=True, UInt8, MutUntrackedOrigin]


@fieldwise_init
struct _IOVec(Copyable, Movable):
    var base: _BytePtr
    var len: Int


def write_stderr(s: String) raises:
    """Write `s` to fd 2 via `writev(2)`.

    `external_call["write", ...]` fails to lower on this toolchain (the
    stdlib already declares that extern with a conflicting signature), so
    the bytes take the `writev` route with a stack iovec.
    """
    var n = s.byte_length()
    if n == 0:
        return
    var a = alloc(Layout[UInt8](count=n))
    var buf = a.unsafe_ptr().unsafe_origin_cast[MutUntrackedOrigin]()
    var src = s.as_bytes()
    for i in range(n):
        buf[unsafe_offset=i] = src[i]
    var iov = _IOVec(buf, n)
    var iovp = Pointer(to=iov)
    var w = external_call["writev", Int](2, iovp, 1)
    dealloc(a^)
    if w < 0:
        raise Error("pflag: stderr write failed")


struct OutputBuffer(Copyable, ImplicitlyCopyable, Movable):
    """A capture buffer for `set_output` (Go `SetOutput(&buf)`)."""

    var _buf: ArcPointer[String]

    def __init__(out self):
        self._buf = ArcPointer[String](String())

    def write(self, s: String):
        # Borrowed self is fine: the write goes through the ArcPointer's
        # interior mutability, so any holder can append.
        var cur = self._buf[].copy()
        cur += s
        self._buf[] = cur^

    def text(self) -> String:
        return self._buf[]


# ---------------------------------------------------------------------------
# Errors (10 §3.4; messages FLG-140..FLG-147)
# ---------------------------------------------------------------------------


@fieldwise_init
struct FlagErrorKind(Copyable, ImplicitlyCopyable, Movable):
    """Closed error-kind tag (drives `message()` and `is_usage_error()`)."""

    var _v: UInt8

    comptime NOT_EXIST = FlagErrorKind(0)
    comptime NO_SUCH_FLAG = FlagErrorKind(1)
    comptime UNKNOWN_FLAG = FlagErrorKind(2)
    comptime UNKNOWN_SHORTHAND = FlagErrorKind(3)
    comptime VALUE_REQUIRED = FlagErrorKind(4)
    comptime INVALID_VALUE = FlagErrorKind(5)
    comptime INVALID_SYNTAX = FlagErrorKind(6)
    comptime HELP = FlagErrorKind(7)
    comptime TYPE_MISMATCH = FlagErrorKind(8)
    comptime NOT_DEFINED = FlagErrorKind(9)
    comptime DEPRECATION_MESSAGE = FlagErrorKind(10)
    comptime CALLBACK = FlagErrorKind(11)
    comptime OTHER = FlagErrorKind(12)
    # Internal PASS token bookkeeping (FLG-124..FLG-126): `raw` holds the
    # token `parse` appends to `args()`. It never escapes `parse`
    # (FLG-145) and is never observed by user code.
    comptime PASS_BOOKKEEPING = FlagErrorKind(13)

    def __eq__(self, other: FlagErrorKind) -> Bool:
        return self._v == other._v


@fieldwise_init
struct FlagError(Copyable, Movable):
    """A pflag error with upstream accessors and exact message text."""

    var kind: FlagErrorKind
    var name: String
    var specified_shorthands: String
    var specified_flag: String
    var value: String
    var cause: String
    var raw: String
    var flag: Optional[FlagRef]

    @staticmethod
    def not_exist(name: String) -> FlagError:
        return FlagError(
            FlagErrorKind.NOT_EXIST,
            name,
            "",
            "",
            "",
            "",
            "",
            Optional[FlagRef](None),
        )

    @staticmethod
    def no_such_flag(name: String) -> FlagError:
        return FlagError(
            FlagErrorKind.NO_SUCH_FLAG,
            name,
            "",
            "",
            "",
            "",
            "",
            Optional[FlagRef](None),
        )

    @staticmethod
    def other(raw: String) -> FlagError:
        return FlagError(
            FlagErrorKind.OTHER,
            "",
            "",
            "",
            "",
            "",
            raw,
            Optional[FlagRef](None),
        )

    @staticmethod
    def help() -> FlagError:
        """ErrHelp (FLG-130: `pflag: help requested`)."""
        return FlagError(
            FlagErrorKind.HELP,
            "",
            "",
            "",
            "",
            "",
            "pflag: help requested",
            Optional[FlagRef](None),
        )

    @staticmethod
    def unknown_flag(name: String) -> FlagError:
        """FLG-121: `unknown flag: --<name>` (the part before `=`)."""
        return FlagError(
            FlagErrorKind.UNKNOWN_FLAG,
            name,
            "",
            "",
            "",
            "",
            "",
            Optional[FlagRef](None),
        )

    @staticmethod
    def unknown_shorthand(letter: String, shorthands: String) -> FlagError:
        """FLG-109: `unknown shorthand flag: '<letter>' in -<rest>`.

        `letter` is the whole character when the unknown letter starts a
        multibyte sequence (FLG-113, Deviation); `shorthands` is the rest
        of the cluster from this letter to the end."""
        return FlagError(
            FlagErrorKind.UNKNOWN_SHORTHAND,
            letter,
            shorthands,
            "",
            "",
            "",
            "",
            Optional[FlagRef](None),
        )

    @staticmethod
    def value_required(
        name: String, shorthands: String, flag: Optional[FlagRef]
    ) -> FlagError:
        """FLG-094/FLG-106/FLG-141 (FLG-144: `flag` accessor kept)."""
        return FlagError(
            FlagErrorKind.VALUE_REQUIRED,
            name,
            shorthands,
            "",
            "",
            "",
            "",
            flag,
        )

    @staticmethod
    def invalid_syntax(token: String) -> FlagError:
        """FLG-090: `bad flag syntax: <token>` (dashes included)."""
        return FlagError(
            FlagErrorKind.INVALID_SYNTAX,
            "",
            "",
            token,
            "",
            "",
            "",
            Optional[FlagRef](None),
        )

    @staticmethod
    def pass_bookkeeping(token: String) -> FlagError:
        """Internal PASS token (FLG-124..FLG-126, FLG-145): `raw` is the
        token appended to `args()`. Never escapes `parse`."""
        return FlagError(
            FlagErrorKind.PASS_BOOKKEEPING,
            "",
            "",
            "",
            "",
            "",
            token,
            Optional[FlagRef](None),
        )

    def message(self) raises -> String:
        """The exact upstream text (FLG-140..FLG-146)."""
        if self.kind == FlagErrorKind.NOT_EXIST:
            return "flag " + go_quote(self.name) + " does not exist"
        if self.kind == FlagErrorKind.NO_SUCH_FLAG:
            return "no such flag -" + self.name
        if self.kind == FlagErrorKind.UNKNOWN_FLAG:
            return "unknown flag: --" + self.name
        if self.kind == FlagErrorKind.UNKNOWN_SHORTHAND:
            return (
                "unknown shorthand flag: "
                + go_quote_rune(self.name)
                + " in -"
                + self.specified_shorthands
            )
        if self.kind == FlagErrorKind.VALUE_REQUIRED:
            if self.specified_shorthands != "":
                return (
                    "flag needs an argument: "
                    + go_quote_rune(self.name)
                    + " in -"
                    + self.specified_shorthands
                )
            return "flag needs an argument: --" + self.name
        if self.kind == FlagErrorKind.INVALID_VALUE:
            var desc = "--" + self.name
            if self.flag:
                var f = self.flag[]
                desc = "--" + f[].name
                if f[].shorthand != "" and f[].shorthand_deprecated == "":
                    desc = "-" + f[].shorthand + ", --" + f[].name
            return (
                "invalid argument "
                + go_quote(self.value)
                + " for "
                + go_quote(desc)
                + " flag: "
                + self.cause
            )
        if self.kind == FlagErrorKind.INVALID_SYNTAX:
            return "bad flag syntax: " + self.specified_flag
        if self.kind == FlagErrorKind.HELP:
            return "pflag: help requested"
        if self.kind == FlagErrorKind.DEPRECATION_MESSAGE:
            return "deprecated message for flag " + go_quote(self.name) + " must be set"
        if self.kind == FlagErrorKind.PASS_BOOKKEEPING:
            # Upstream's internal unknownFlagError text; never escapes parse.
            return "unknown flag: " + self.raw
        return self.raw

    def is_usage_error(self) -> Bool:
        """True for the errors that make cobra/fang set ErrorKind.USAGE
        (FLG-147)."""
        if self.kind == FlagErrorKind.UNKNOWN_FLAG:
            return True
        if self.kind == FlagErrorKind.UNKNOWN_SHORTHAND:
            return True
        if self.kind == FlagErrorKind.VALUE_REQUIRED:
            return True
        if self.kind == FlagErrorKind.INVALID_VALUE:
            return True
        if self.kind == FlagErrorKind.INVALID_SYNTAX:
            return True
        return False


# ---------------------------------------------------------------------------
# FlagSet (10 §3.3)
# ---------------------------------------------------------------------------


struct FlagSet:
    """A pflag flag set (construction through merging in W5.8 scope)."""

    var sort_flags: Bool
    var parse_errors_allowlist: ParseErrorsAllowlist
    var _name: String
    var _parsed: Bool
    var _formal: Dict[String, FlagRef]
    var _ordered_formal: List[FlagRef]
    var _actual: Dict[String, FlagRef]
    var _ordered_actual: List[FlagRef]
    var _shorthands: Dict[Int, FlagRef]
    var _args: List[String]
    var _args_len_at_dash: Int
    var _error_handling: ErrorHandling
    var _output: Optional[OutputBuffer]
    var _interspersed: Bool
    var _normalize: Optional[NormalizerKind]
    var _usage_fn: UsageFn

    def __init__(out self, name: String, error_handling: ErrorHandling):
        """`FlagSet(name, error_handling)` (FLG-001)."""
        self.sort_flags = True
        self.parse_errors_allowlist = ParseErrorsAllowlist(
            False, UnknownFlagsHandling.ERROR_ON_UNKNOWN_FLAG
        )
        self._name = name
        self._parsed = False
        self._formal = Dict[String, FlagRef]()
        self._ordered_formal = List[FlagRef]()
        self._actual = Dict[String, FlagRef]()
        self._ordered_actual = List[FlagRef]()
        self._shorthands = Dict[Int, FlagRef]()
        self._args = List[String]()
        self._args_len_at_dash = -1
        self._error_handling = error_handling
        self._output = Optional[OutputBuffer](None)
        self._interspersed = True
        self._normalize = Optional[NormalizerKind](None)
        self._usage_fn = UsageFn()

    def __init__(out self):
        """Default construction: ContinueOnError with an empty name (FLG-002)."""
        self.sort_flags = True
        self.parse_errors_allowlist = ParseErrorsAllowlist(
            False, UnknownFlagsHandling.ERROR_ON_UNKNOWN_FLAG
        )
        self._name = ""
        self._parsed = False
        self._formal = Dict[String, FlagRef]()
        self._ordered_formal = List[FlagRef]()
        self._actual = Dict[String, FlagRef]()
        self._ordered_actual = List[FlagRef]()
        self._shorthands = Dict[Int, FlagRef]()
        self._args = List[String]()
        self._args_len_at_dash = -1
        self._error_handling = ErrorHandling.CONTINUE_ON_ERROR
        self._output = Optional[OutputBuffer](None)
        self._interspersed = True
        self._normalize = Optional[NormalizerKind](None)
        self._usage_fn = UsageFn()

    def init(mut self, name: String, error_handling: ErrorHandling):
        """Re-initialize name/error handling, keeping defined flags (FLG-002)."""
        self._name = name
        self._error_handling = error_handling
        self._args_len_at_dash = -1

    # -- configuration -----------------------------------------------------

    def name(self) -> String:
        return self._name

    def error_handling(self) -> ErrorHandling:
        return self._error_handling

    def parsed(self) -> Bool:
        """FLG-009: false until `parse`/`parse_all` (W5.9) runs."""
        return self._parsed

    def set_interspersed(mut self, b: Bool):
        """FLG-008."""
        self._interspersed = b

    def interspersed(self) -> Bool:
        return self._interspersed

    def set_output(mut self, w: Optional[OutputBuffer]):
        """FLG-005: `None` (or never set) means stderr."""
        self._output = w

    def set_normalize_func(mut self, kind: NormalizerKind) raises:
        """Install a normalizer and rename existing flags (FLG-061,
        FLG-062, FLG-064)."""
        # Snapshot keys first: the rename loop below mutates the map.
        var keys = List[String]()
        for k in self._formal.keys():
            keys.append(k)
        # FLG-064 (Deviation): refuse a rename that would merge two
        # flags into one name. The check runs before anything changes,
        # so a failed install leaves the set (normalizer included)
        # untouched.
        var targets = Dict[String, FlagRef]()
        for k in keys:
            var fr = self._formal[k]
            var nname = normalize_name(kind, fr[].name)
            if nname in targets:
                var msg = self._name + " flag redefined: " + nname
                self._emit(msg + "\n")
                raise Error(msg)
            targets[nname] = fr
        self._normalize = Optional[NormalizerKind](kind)
        for k in keys:
            var fr = self._formal[k]
            var nname = self._normalize_one(fr[].name)
            if k == nname:
                continue
            fr[].name = nname
            _ = self._formal.pop(String(k))
            self._formal[nname] = fr
            if k in self._actual:
                _ = self._actual.pop(String(k))
                self._actual[nname] = fr
        return

    def normalize(self, name: String) raises -> String:
        """Apply the current normalizer (FLG-060)."""
        return self._normalize_one(name)

    def _normalize_one(self, name: String) raises -> String:
        if self._normalize:
            return normalize_name(self._normalize[], name)
        return name

    def _emit(self, s: String) raises:
        if self._output:
            self._output[].write(s)
        else:
            write_stderr(s)

    # -- defining flags (FLG-020..FLG-033, FLG-280, FLG-285) ---------------

    def add[
        K: Kind
    ](
        mut self,
        name: String,
        var default_value: K.Native,
        usage: String,
        short: String = "",
    ) raises -> Binding[K.Native]:
        """Generic definer: define a flag and return its new cell."""
        var cell = Binding[K.Native](default_value^)
        _ = self._define_value[K](cell.copy(), name, usage, short)
        return cell^

    def add_var[
        K: Kind
    ](
        mut self,
        cell: Binding[K.Native],
        name: String,
        var default_value: K.Native,
        usage: String,
        short: String = "",
    ) raises -> FlagRef:
        """Generic `_var` definer: overwrite the caller's cell with the
        default and register the flag on it (FLG-031, FLG-280)."""
        cell[] = default_value^
        return self._define_value[K](cell.copy(), name, usage, short)

    def _define_value[
        K: Kind
    ](
        mut self, cell: Binding[K.Native], name: String, usage: String, short: String
    ) raises -> FlagRef:
        var value = K.make_value(cell.copy())
        # FLG-020: DefValue is captured here and never recomputed.
        var def_value = fv_string(value)
        var flag = Flag(
            name,
            short,
            usage,
            value^,
            def_value,
            False,
            "",
            "",
            False,
            "",
            Dict[String, List[String]](),
        )
        return self.add_flag(flag^)

    def add_flag(mut self, var flag: Flag) raises -> FlagRef:
        """Register a pre-built `Flag` (FLG-029)."""
        return self.add_flag_ref(FlagRef(flag^))

    def add_flag_ref(mut self, flag: FlagRef) raises -> FlagRef:
        """Register (and share) an existing flag handle (FLG-029, FLG-073).

        FLG-026 (Deviation): every definition check runs before the set
        is mutated, so a failed definition leaves the set unchanged
        (upstream registers the long name before the shorthand checks
        panic).
        """
        var normalized = self._normalize_one(flag[].name)
        if normalized in self._formal:
            # FLG-023: written to output with a trailing newline, then raise.
            var msg = self._name + " flag redefined: " + flag[].name
            self._emit(msg + "\n")
            raise Error(msg)
        if flag[].shorthand != "":
            if flag[].shorthand.byte_length() > 1:
                # FLG-024: no trailing newline.
                var msg = (
                    go_quote(flag[].shorthand)
                    + " shorthand is more than one ASCII character"
                )
                self._emit(msg)
                raise Error(msg)
            var key = Int(flag[].shorthand.unsafe_ptr()[unsafe_offset=0])
            if key in self._shorthands:
                # FLG-025: no trailing newline.
                var msg = (
                    "unable to redefine "
                    + go_quote_rune(flag[].shorthand)
                    + " shorthand in "
                    + go_quote(self._name)
                    + " flagset: it's already used for "
                    + go_quote(self._shorthands[key][].name)
                    + " flag"
                )
                self._emit(msg)
                raise Error(msg)
        # All checks passed; mutate the set.
        flag[].name = normalized
        if flag[].no_opt_def_val == "" and fv_is_bool_flag(flag[].value):
            flag[].no_opt_def_val = "true"  # FLG-027
        self._formal[normalized] = flag
        self._ordered_formal.append(flag)
        if flag[].shorthand != "":
            self._shorthands[Int(flag[].shorthand.unsafe_ptr()[unsafe_offset=0])] = flag
        return flag

    def add_flag_set(mut self, other: FlagSet) raises:
        """Merge `other`'s flags into this set (FLG-073, FLG-074).

        Walks `other` in its `visit_all` order; a flag whose name
        (normalized by *this* set) already exists here is skipped
        silently; added flags are shared handles, not copies (FLG-075).
        Go's nil `newSet` case is unrepresentable with a by-value
        parameter.
        """
        for fr in other.flags():
            if not (self._normalize_one(fr[].name) in self._formal):
                _ = self.add_flag_ref(fr)
        return

    # -- lookup / state (FLG-040..FLG-055) ----------------------------------

    def lookup(self, name: String) raises -> Optional[FlagRef]:
        """FLG-040: normalizes `name`; None when absent."""
        var key = self._normalize_one(name)
        if key in self._formal:
            return Optional[FlagRef](self._formal[key])
        return Optional[FlagRef](None)

    def shorthand_lookup(self, name: String) raises -> Optional[FlagRef]:
        """FLG-041."""
        if name == "":
            return Optional[FlagRef](None)
        if name.byte_length() > 1:
            var msg = (
                "can not look up shorthand which is more than one ASCII"
                + " character: "
                + go_quote(name)
            )
            self._emit(msg)
            raise Error(msg)
        var key = Int(name.unsafe_ptr()[unsafe_offset=0])
        if key in self._shorthands:
            return Optional[FlagRef](self._shorthands[key])
        return Optional[FlagRef](None)

    def set(mut self, name: String, value: String) raises -> Optional[FlagError]:
        """FLG-042..FLG-045."""
        var key = self._normalize_one(name)
        if not (key in self._formal):
            return Optional[FlagError](FlagError.no_such_flag(name))
        var fr = self._formal[key]
        try:
            fv_set(fr[].value, value)
        except e:
            return Optional[FlagError](
                FlagError(
                    FlagErrorKind.INVALID_VALUE,
                    fr[].name,
                    "",
                    "",
                    value,
                    String(e),
                    "",
                    Optional[FlagRef](fr),
                )
            )
        if not fr[].changed:
            self._actual[key] = fr
            self._ordered_actual.append(fr)
            fr[].changed = True
        if fr[].deprecated != "":
            # FLG-045: names the flag as passed, not normalized.
            self._emit(
                "Flag --" + name + " has been deprecated, " + fr[].deprecated + "\n"
            )
        return Optional[FlagError](None)

    def changed(self, name: String) raises -> Bool:
        """FLG-046."""
        var maybe = self.lookup(name)
        if maybe == None:
            return False
        var fr = maybe[]
        return fr[].changed

    def set_annotation(
        mut self, name: String, key: String, values: List[String]
    ) raises -> Optional[FlagError]:
        """FLG-049: replaces the list for `key` (empty list stored as given)."""
        var nkey = self._normalize_one(name)
        if not (nkey in self._formal):
            return Optional[FlagError](FlagError.no_such_flag(name))
        var fr = self._formal[nkey]
        fr[].annotations[key] = values.copy()
        return Optional[FlagError](None)

    def mark_deprecated(
        mut self, name: String, usage_message: String
    ) raises -> Optional[FlagError]:
        """FLG-050."""
        var maybe = self.lookup(name)
        if maybe == None:
            return Optional[FlagError](FlagError.not_exist(name))
        if usage_message == "":
            return Optional[FlagError](
                FlagError.other(
                    "deprecated message for flag " + go_quote(name) + " must be set"
                )
            )
        var fr = maybe[]
        fr[].deprecated = usage_message
        fr[].hidden = True
        return Optional[FlagError](None)

    def mark_shorthand_deprecated(
        mut self, name: String, usage_message: String
    ) raises -> Optional[FlagError]:
        """FLG-051."""
        var maybe = self.lookup(name)
        if maybe == None:
            return Optional[FlagError](FlagError.not_exist(name))
        if usage_message == "":
            return Optional[FlagError](
                FlagError.other(
                    "deprecated message for flag " + go_quote(name) + " must be set"
                )
            )
        var fr = maybe[]
        fr[].shorthand_deprecated = usage_message
        return Optional[FlagError](None)

    def mark_hidden(mut self, name: String) raises -> Optional[FlagError]:
        """FLG-052."""
        var maybe = self.lookup(name)
        if maybe == None:
            return Optional[FlagError](FlagError.not_exist(name))
        var fr = maybe[]
        fr[].hidden = True
        return Optional[FlagError](None)

    # -- typed getters (§4.20; FLG-230..FLG-235) ---------------------------

    def get[K: Kind](self, name: String) raises -> K.Native:
        """Generic typed getter (FLG-230, FLG-285).

        NOT_EXIST text is `flag "<name>" does not exist`; the time
        getter alone keeps upstream's older `flag accessed but not
        defined: <name>` (FLG-192). A type mismatch reads `trying to
        get <want> value of flag of type <actual>` (FLG-230). Getters
        work before `parse` and return the default (FLG-234); kinds are
        told apart by type name only (FLG-233).
        """
        var want = String(K.TYPE_NAME)
        var maybe = self.lookup(name)
        if maybe == None:
            if want == "time":
                raise Error("flag accessed but not defined: " + name)
            raise Error('flag "' + name + '" does not exist')
        var fr = maybe[]
        var actual = fv_type_name(fr[].value)
        if actual != want:
            raise Error("trying to get " + want + " value of flag of type " + actual)
        return K.current(fr[].value)

    def get_bool(self, name: String) raises -> Bool:
        return self.get[KBool](name)

    def get_int(self, name: String) raises -> Int:
        return self.get[KInt](name)

    def get_int8(self, name: String) raises -> Int8:
        return self.get[KInt8](name)

    def get_int16(self, name: String) raises -> Int16:
        return self.get[KInt16](name)

    def get_int32(self, name: String) raises -> Int32:
        return self.get[KInt32](name)

    def get_int64(self, name: String) raises -> Int64:
        return self.get[KInt64](name)

    def get_uint(self, name: String) raises -> UInt:
        return self.get[KUint](name)

    def get_uint8(self, name: String) raises -> UInt8:
        return self.get[KUint8](name)

    def get_uint16(self, name: String) raises -> UInt16:
        return self.get[KUint16](name)

    def get_uint32(self, name: String) raises -> UInt32:
        return self.get[KUint32](name)

    def get_uint64(self, name: String) raises -> UInt64:
        return self.get[KUint64](name)

    def get_float32(self, name: String) raises -> Float32:
        return self.get[KFloat32](name)

    def get_float64(self, name: String) raises -> Float64:
        return self.get[KFloat64](name)

    def get_string(self, name: String) raises -> String:
        return self.get[KString](name)

    def get_count(self, name: String) raises -> Int:
        return self.get[KCount](name)

    def get_duration(self, name: String) raises -> GoDuration:
        return self.get[KDuration](name)

    def get_ip(self, name: String) raises -> IP:
        return self.get[KIP](name)

    def get_ipv4_mask(self, name: String) raises -> IPMask:
        return self.get[KIPMask](name)

    def get_ip_net(self, name: String) raises -> IPNet:
        return self.get[KIPNet](name)

    def get_bytes_hex(self, name: String) raises -> List[UInt8]:
        return self.get[KBytesHex](name)

    def get_bytes_base64(self, name: String) raises -> List[UInt8]:
        return self.get[KBytesBase64](name)

    def get_time(self, name: String) raises -> GoTime:
        return self.get[KTime](name)

    def get_bool_slice(self, name: String) raises -> List[Bool]:
        return self.get[KBoolSlice](name)

    def get_int_slice(self, name: String) raises -> List[Int]:
        return self.get[KIntSlice](name)

    def get_int32_slice(self, name: String) raises -> List[Int32]:
        return self.get[KInt32Slice](name)

    def get_int64_slice(self, name: String) raises -> List[Int64]:
        return self.get[KInt64Slice](name)

    def get_uint_slice(self, name: String) raises -> List[UInt]:
        return self.get[KUintSlice](name)

    def get_float32_slice(self, name: String) raises -> List[Float32]:
        return self.get[KFloat32Slice](name)

    def get_float64_slice(self, name: String) raises -> List[Float64]:
        return self.get[KFloat64Slice](name)

    def get_duration_slice(self, name: String) raises -> List[GoDuration]:
        return self.get[KDurationSlice](name)

    def get_ip_slice(self, name: String) raises -> List[IP]:
        return self.get[KIPSlice](name)

    def get_ip_net_slice(self, name: String) raises -> List[IPNet]:
        return self.get[KIPNetSlice](name)

    def get_string_slice(self, name: String) raises -> List[String]:
        return self.get[KStringSlice](name)

    def get_string_array(self, name: String) raises -> List[String]:
        return self.get[KStringArray](name)

    def get_string_to_string(self, name: String) raises -> Dict[String, String]:
        return self.get[KStringToString](name)

    def get_string_to_int(self, name: String) raises -> Dict[String, Int]:
        return self.get[KStringToInt](name)

    def get_string_to_int64(self, name: String) raises -> Dict[String, Int]:
        return self.get[KStringToInt64](name)

    # -- argument accessors (FLG-048, FLG-054; populated by the W5.9 parser)

    def args(self) -> List[String]:
        var out = List[String]()
        for a in self._args:
            out.append(a)
        return out^

    def arg(self, i: Int) -> String:
        if i < 0 or i >= len(self._args):
            return ""
        return self._args[i]

    def n_arg(self) -> Int:
        return len(self._args)

    def n_flag(self) -> Int:
        """FLG-047: distinct flags set through *this* set (its actual map).

        A flag shared with another set counts only there — see
        docs/spec-corrections.md (FLG-047/FLG-075: the golden's
        per-set counting wins over the spec's looser wording).
        """
        return len(self._actual)

    def args_len_at_dash(self) -> Int:
        """FLG-054."""
        return self._args_len_at_dash

    def begin_parse(mut self):
        """Parse-entry bookkeeping shared by `parse`/`parse_all` (W5.9):
        mark parsed, drop old positionals, reset the dash position.

        FLG-055 (Deviation): the dash position resets to -1 on every
        parse; upstream keeps a stale value from an earlier `--` parse.
        FLG-080's args reset lives here too.
        """
        self._parsed = True
        self._args = List[String]()
        self._args_len_at_dash = -1

    # -- parsing (10 §4.6-§4.12; FLG-080..FLG-152; W5.9) -------------------

    def unknown_flags_policy(self) -> UnknownFlagsHandling:
        """FLG-120: resolve the unknown-flag policy from the allowlist
        (`unknown_flags_handling` wins, then the deprecated
        `unknown_flags` bool, then ERROR). Upstream repeats the check on
        the deprecated `ParseErrorsWhitelist` field, which this port
        drops."""
        if not (
            self.parse_errors_allowlist.unknown_flags_handling
            == UnknownFlagsHandling.ERROR_ON_UNKNOWN_FLAG
        ):
            return self.parse_errors_allowlist.unknown_flags_handling
        if self.parse_errors_allowlist.unknown_flags:
            return UnknownFlagsHandling.IGNORE_UNKNOWN_FLAG
        return UnknownFlagsHandling.ERROR_ON_UNKNOWN_FLAG

    def _fail(mut self, err: FlagError) raises -> FlagError:
        """Upstream `fail`: sets not in ContinueOnError invoke usage
        before the error is handled (FLG-132). Help and PASS bookkeeping
        never pass through here."""
        if not (self._error_handling == ErrorHandling.CONTINUE_ON_ERROR):
            self.usage()
        return err.copy()

    def parse(mut self, arguments: List[String]) raises -> Optional[FlagError]:
        """`Parse(arguments)` — arguments without the program name
        (FLG-080..FLG-086, §4.7-§4.9). Under ContinueOnError the error
        is returned (FLG-133); ExitOnError/PanicOnError never return
        (FLG-134/FLG-135)."""
        self.begin_parse()

        @__parameter
        def _unused_cb(fr: FlagRef, value: String) raises:
            # parse() applies values through `set`, never the callback;
            # this placeholder only satisfies the shared core's shape.
            _ = fr
            _ = value

        var err = self._parse_args[False, _unused_cb](arguments)
        return self._handle_parse_result(err^)

    def parse_all[
        cb: def(FlagRef, String) capturing raises -> None
    ](mut self, arguments: List[String]) raises -> Optional[FlagError]:
        """`ParseAll(arguments, fn)` (FLG-150..FLG-152): tokenizes exactly
        like `parse`, but each occurrence calls `cb(flag, value_text)`
        instead of `set` — nothing is marked changed, no FLG-045 warning
        is printed and values are not validated. The FLG-110 shorthand
        deprecation warning is still printed. A callback error goes
        through the failure path with its message unchanged (CALLBACK)."""
        self.begin_parse()
        var err = self._parse_args[True, cb](arguments)
        return self._handle_parse_result(err^)

    def _handle_parse_result(
        mut self, err: Optional[FlagError]
    ) raises -> Optional[FlagError]:
        """FLG-133..FLG-135: the error-mode switch. ExitOnError and
        PanicOnError never return."""
        if err == None:
            return Optional[FlagError](None)
        if self._error_handling == ErrorHandling.CONTINUE_ON_ERROR:
            return err.copy()
        if self._error_handling == ErrorHandling.EXIT_ON_ERROR:
            if err[].kind == FlagErrorKind.HELP:
                # FLG-134: help exits 0 (usage was already invoked).
                _exit_process(0)
            self._emit(err[].message() + "\n")
            _exit_process(2)
        # PANIC_ON_ERROR (FLG-135): Go panics with the message and the
        # process dies with status 2. The port writes the `panic:` line
        # to output() and exits 2 — same observable (exit status and
        # stderr bytes), a documented difference in mechanism (no Go
        # runtime dump to keep the golden stderr byte-comparable).
        self._emit("panic: " + err[].message() + "\n")
        _exit_process(2)
        return Optional[FlagError](None)  # unreachable; exit() never returns

    def _parse_args[
        is_parse_all: Bool,
        cb: def(FlagRef, String) capturing raises -> None,
    ](mut self, arguments: List[String]) raises -> Optional[FlagError]:
        """Upstream `parseArgs`: the shared token loop (FLG-080..FLG-086).
        `pos` is the index of the next unread token."""
        var n = len(arguments)
        var pos: Int = 0
        while pos < n:
            var s = arguments[pos]
            pos += 1
            var slen = s.byte_length()
            if (
                slen == 0
                or s.unsafe_ptr()[unsafe_offset=0] != UInt8(ord("-"))
                or slen == 1
            ):
                # FLG-081: positional when empty, not starting with '-',
                # or exactly '-'.
                if not self._interspersed:
                    # FLG-083: the first positional ends parsing; the
                    # rest go to args() verbatim, dash position stays -1.
                    self._args.append(s)
                    while pos < n:
                        self._args.append(arguments[pos])
                        pos += 1
                    return Optional[FlagError](None)
                self._args.append(s)  # FLG-082
                continue
            var err: Optional[FlagError] = Optional[FlagError](None)
            if s.unsafe_ptr()[unsafe_offset=1] == UInt8(ord("-")):
                if slen == 2:
                    # FLG-084: '--' terminates the flags.
                    self._args_len_at_dash = len(self._args)
                    while pos < n:
                        self._args.append(arguments[pos])
                        pos += 1
                    return Optional[FlagError](None)
                var lpair = self._parse_long_arg[is_parse_all, cb](s, arguments, pos)
                pos = lpair[0]
                err = lpair[1].copy()
            else:
                var spair = self._parse_short_arg[is_parse_all, cb](s, arguments, pos)
                pos = spair[0]
                err = spair[1].copy()
            if err != None:
                if err[].kind == FlagErrorKind.PASS_BOOKKEEPING:
                    # FLG-124..FLG-126, FLG-145: PASS bookkeeping is
                    # recorded in args() and never escapes parse.
                    self._args.append(err[].raw)
                    if not self._interspersed:
                        while pos < n:
                            self._args.append(arguments[pos])
                            pos += 1
                        return Optional[FlagError](None)
                    continue
                return err^  # FLG-086: parsing stops at the first error.
        return Optional[FlagError](None)

    def _parse_long_arg[
        is_parse_all: Bool,
        cb: def(FlagRef, String) capturing raises -> None,
    ](mut self, s: String, arguments: List[String], base_pos: Int) raises -> Tuple[
        Int, Optional[FlagError]
    ]:
        """Upstream `parseLongArg` (FLG-090..FLG-097). Returns
        (next position, error)."""
        var n = len(arguments)
        var pos = base_pos
        var slen = s.byte_length()
        var name = String(s[byte=2:slen])
        var nb = name.byte_length()
        var first = name.unsafe_ptr()[unsafe_offset=0]
        if nb == 0 or first == UInt8(ord("-")) or first == UInt8(ord("=")):
            # FLG-090/FLG-143: '---x', '--=x', '--='.
            var e = self._fail(FlagError.invalid_syntax(s))
            return (pos, Optional[FlagError](e^))
        # FLG-091: split at the first '=' (the value may hold more '=').
        var has_value = False
        var value = String()
        var i: Int = 0
        while i < nb:
            if name.unsafe_ptr()[unsafe_offset=i] == UInt8(ord("=")):
                has_value = True
                value = String(name[byte = i + 1 : nb])
                var head = String(name[byte=0:i])
                name = head^
                break
            i += 1
        var key = self._normalize_one(name)
        var fr: Optional[FlagRef] = Optional[FlagRef](None)
        if key in self._formal:
            fr = Optional[FlagRef](self._formal[key])
        if fr == None:
            if name == "help":
                # FLG-095/FLG-127: help wins in every mode and policy;
                # usage is invoked directly, not through the fail path.
                self.usage()
                return (pos, Optional[FlagError](FlagError.help()))
            var policy = self.unknown_flags_policy()
            if policy == UnknownFlagsHandling.IGNORE_UNKNOWN_FLAG:
                # FLG-122: '--x=v' drops alone; '--x' also drops the
                # next token when it exists and doesn't start with '-'
                # (an empty next token is dropped too).
                if has_value:
                    return (pos, Optional[FlagError](None))
                if pos < n:
                    var nextb = arguments[pos]
                    if not (
                        nextb.byte_length() > 0
                        and nextb.unsafe_ptr()[unsafe_offset=0] == UInt8(ord("-"))
                    ):
                        pos += 1
                return (pos, Optional[FlagError](None))
            if policy == UnknownFlagsHandling.PASS_UNKNOWN_FLAG_TO_ARGS:
                # FLG-124: the whole token goes to args() verbatim.
                return (pos, Optional[FlagError](FlagError.pass_bookkeeping(s)))
            # FLG-121: unknown flag under the default policy.
            var e = self._fail(FlagError.unknown_flag(name))
            return (pos, Optional[FlagError](e^))
        var f = fr[]
        if has_value:
            pass  # '--name=value'
        elif f[].no_opt_def_val != "":
            # FLG-092: '--name' with a no-value default never consumes.
            value = f[].no_opt_def_val
        elif pos < n:
            # FLG-093: '--name value' consumes the next token whatever
            # it is, including '-x', '--' and ''.
            value = arguments[pos]
            pos += 1
        else:
            # FLG-094: '--name' as the last token.
            var e = self._fail(FlagError.value_required(name, "", fr))
            return (pos, Optional[FlagError](e^))
        var aerr = self._apply_value[is_parse_all, cb](f, name, value)
        if aerr != None:
            return (pos, aerr^)  # FLG-097: the failure path ran inside.
        return (pos, Optional[FlagError](None))

    def _parse_short_arg[
        is_parse_all: Bool,
        cb: def(FlagRef, String) capturing raises -> None,
    ](mut self, s: String, arguments: List[String], base_pos: Int) raises -> Tuple[
        Int, Optional[FlagError]
    ]:
        """Upstream `parseShortArg` (FLG-100..FLG-109, FLG-125, FLG-126):
        walk the cluster left to right. Under PASS with interspersed on,
        unknown letters accumulate into one '-letters' token that is
        appended after the cluster is processed."""
        var n = s.byte_length()
        var idx: Int = 1  # byte index of the current letter
        var a_pos = base_pos
        var pass_buf = String()
        var have_pass = False
        while idx < n:
            var out_idx: Int = idx
            var out_pos: Int = base_pos
            var err: Optional[FlagError] = Optional[FlagError](None)
            var triple = self._parse_single_short_arg[is_parse_all, cb](
                s, idx, arguments, base_pos
            )
            out_idx = triple[0]
            out_pos = triple[1]
            err = triple[2].copy()
            a_pos = out_pos
            if err != None:
                if err[].kind == FlagErrorKind.PASS_BOOKKEEPING:
                    if not have_pass:
                        pass_buf = "-"
                        have_pass = True
                    pass_buf += err[].raw
                    if not self._interspersed:
                        # FLG-126: parsing stops; keep the unprocessed
                        # rest of the cluster in the passed token.
                        if out_idx < n:
                            pass_buf += String(s[byte=out_idx:n])
                        idx = n
                        break
                else:
                    return (a_pos, err^)
            idx = out_idx
        if have_pass:
            return (a_pos, Optional[FlagError](FlagError.pass_bookkeeping(pass_buf)))
        return (a_pos, Optional[FlagError](None))

    def _parse_single_short_arg[
        is_parse_all: Bool,
        cb: def(FlagRef, String) capturing raises -> None,
    ](
        mut self, s: String, idx: Int, arguments: List[String], base_pos: Int
    ) raises -> Tuple[Int, Int, Optional[FlagError]]:
        """Upstream `parseSingleShortArg` for the letter at `s[idx]`.
        Returns (next letter index, next token position, error).

        `base_pos` is the token position after the cluster, recomputed
        from the original list for every letter exactly like upstream
        (FLG-123): only the *last* letter's position survives, so the
        token after the cluster is dropped only when the last letter
        processed was an unknown letter not in the 'x=v' form.

        FLG-112 (Deviation): no `-test.*` special case — unknown
        shorthand 't' is an error like any other letter."""
        var n = s.byte_length()
        var nargs = len(arguments)
        var out_idx = idx + 1
        var out_pos = base_pos
        var c = s.unsafe_ptr()[unsafe_offset=idx]
        # FLG-113 (Deviation): an unknown multibyte letter is quoted as
        # the whole character (upstream quotes one byte as a rune, e.g.
        # 'é' becoming 'Ã'). Known letters are single ASCII bytes
        # (FLG-024), and an invalid lead byte falls back to upstream's
        # byte-as-rune behaviour via chr().
        var seq = utf8_seq_len(c, s, idx)
        var letter = String()
        if seq > 1:
            letter = String(s[byte = idx : idx + seq])
        else:
            letter = chr(Int(c))
        var key = Int(c)
        var fr: Optional[FlagRef] = Optional[FlagRef](None)
        if key in self._shorthands:
            fr = Optional[FlagRef](self._shorthands[key])
        if fr == None:
            if c == UInt8(ord("h")):
                # FLG-108/FLG-127: help wins in every mode and policy.
                self.usage()
                return (out_idx, out_pos, Optional[FlagError](FlagError.help()))
            var policy = self.unknown_flags_policy()
            if policy == UnknownFlagsHandling.IGNORE_UNKNOWN_FLAG:
                if (n - idx) > 2 and s.unsafe_ptr()[unsafe_offset=idx + 1] == UInt8(
                    ord("=")
                ):
                    # FLG-123: 'x=v' drops the rest of the cluster.
                    out_idx = n
                    return (out_idx, out_pos, Optional[FlagError](None))
                # FLG-123: skip the letter (whole character, so the walk
                # never lands mid-rune) and continue the cluster.
                out_idx = idx + seq
                if base_pos < nargs:
                    var nextb = arguments[base_pos]
                    if not (
                        nextb.byte_length() > 0
                        and nextb.unsafe_ptr()[unsafe_offset=0] == UInt8(ord("-"))
                    ):
                        out_pos = base_pos + 1
                return (out_idx, out_pos, Optional[FlagError](None))
            if policy == UnknownFlagsHandling.PASS_UNKNOWN_FLAG_TO_ARGS:
                if (n - idx) > 2 and s.unsafe_ptr()[unsafe_offset=idx + 1] == UInt8(
                    ord("=")
                ):
                    # FLG-125: 'x=v' is passed verbatim and ends the cluster.
                    out_idx = n
                    return (
                        out_idx,
                        out_pos,
                        Optional[FlagError](
                            FlagError.pass_bookkeeping(String(s[byte=idx:n]))
                        ),
                    )
                # FLG-125: pass only the first switch; the cluster continues.
                out_idx = idx + seq
                return (
                    out_idx,
                    out_pos,
                    Optional[FlagError](FlagError.pass_bookkeeping(letter)),
                )
            # FLG-109: unknown letter under the default policy.
            var rest = String(s[byte=idx:n])
            var e = self._fail(FlagError.unknown_shorthand(letter, rest))
            return (out_idx, out_pos, Optional[FlagError](e^))
        var f = fr[]
        var value = String()
        if (n - idx) > 2 and s.unsafe_ptr()[unsafe_offset=idx + 1] == UInt8(ord("=")):
            # FLG-101: '-f=VALUE' (at least one byte after '='), so the
            # value may be empty only in the FLG-107 '-f=' shape below.
            value = String(s[byte = idx + 2 : n])
            out_idx = n
        elif (n - idx) > 1 and f[].no_opt_def_val == "":
            # FLG-102: '-fVALUE' — the rest of the cluster is the value
            # (including '-f=' giving '=' for required-value flags).
            value = String(s[byte = idx + 1 : n])
            out_idx = n
        elif (
            (n - idx) == 1
            and base_pos < nargs
            and (
                f[].no_opt_def_val == ""
                or (
                    not (
                        arguments[base_pos].byte_length() > 0
                        and arguments[base_pos].unsafe_ptr()[unsafe_offset=0]
                        == UInt8(ord("-"))
                    )
                    and not fv_is_bool_flag(f[].value)
                )
            )
        ):
            # FLG-103 (README D12): the letter is last in the cluster and
            # the next token is consumed — always for required-value
            # flags, and for optional-value flags only when it doesn't
            # start with '-' and the value isn't bool-like. Bool-like
            # flags never consume in short form (FLG-105).
            value = arguments[base_pos]
            out_pos = base_pos + 1
            out_idx = n
        elif f[].no_opt_def_val != "":
            # FLG-104: the no-value default applies and the cluster
            # continues with the next letter ('-vb', '-vvv').
            value = f[].no_opt_def_val
            out_idx = idx + 1
        else:
            # FLG-106/FLG-141: '-f' at the end without a value.
            var rest2 = String(s[byte=idx:n])
            var e2 = self._fail(FlagError.value_required(letter, rest2, fr))
            return (out_idx, out_pos, Optional[FlagError](e2^))
        if f[].shorthand_deprecated != "":
            # FLG-110: written before the value is applied.
            self._emit(
                "Flag shorthand -"
                + f[].shorthand
                + " has been deprecated, "
                + f[].shorthand_deprecated
                + "\n"
            )
        var aerr = self._apply_value[is_parse_all, cb](f, f[].name, value)
        if aerr != None:
            return (out_idx, out_pos, aerr^)
        return (out_idx, out_pos, Optional[FlagError](None))

    def _apply_value[
        is_parse_all: Bool,
        cb: def(FlagRef, String) capturing raises -> None,
    ](mut self, fr: FlagRef, name: String, value: String) raises -> Optional[FlagError]:
        """Upstream's `parseFunc` step: apply a value to a found flag.

        parse: `set(name, value)` with the name as it must appear in the
        FLG-045 warning — as typed for long flags (FLG-096, so an alias
        names itself), canonical for shorthands (FLG-111). parse_all:
        the callback instead of `set` (FLG-150). Errors go through the
        failure path (FLG-097, FLG-152)."""
        if is_parse_all:
            try:
                cb(fr, value)
            except e:
                # FLG-152: the callback's message passes through
                # unchanged with the CALLBACK kind.
                var ferr = FlagError(
                    FlagErrorKind.CALLBACK,
                    "",
                    "",
                    "",
                    "",
                    "",
                    String(e),
                    Optional[FlagRef](None),
                )
                return Optional[FlagError](self._fail(ferr^))
            return Optional[FlagError](None)
        var serr = self.set(name, value)
        if serr != None:
            return Optional[FlagError](self._fail(serr[].copy()))
        return Optional[FlagError](None)

    # -- iteration (FLG-070..FLG-072) ---------------------------------------

    def flags(self) raises -> List[FlagRef]:
        """Every flag in `visit_all` order (hidden included)."""
        var out = List[FlagRef]()

        @__parameter
        def push(fr: FlagRef) raises:
            out.append(fr)

        self.visit_all[push]()
        return out^

    def set_flags(self) -> List[FlagRef]:
        """Changed flags in order of first successful set (FLG-071/072)."""
        var out = List[FlagRef]()
        for fr in self._ordered_actual:
            out.append(fr)
        return out^

    def visit_all[cb: def(FlagRef) capturing raises -> None](self) raises:
        """FLG-070/072: sorted by normalized name (byte order) when
        `sort_flags` is set, else definition order."""
        if len(self._formal) == 0:
            return
        if self.sort_flags:
            var names = List[String]()
            for k in self._formal.keys():
                names.append(k)
            # Insertion sort, ascending byte order (sortFlags; FLG-070).
            for i in range(len(names)):
                var j = i
                while j > 0 and names[j] < names[j - 1]:
                    var tmp = names[j]
                    names[j] = names[j - 1]
                    names[j - 1] = tmp
                    j -= 1
            for n in names:
                cb(self._formal[n])
        else:
            for fr in self._ordered_formal:
                cb(fr)
        return

    def visit[cb: def(FlagRef) capturing raises -> None](self) raises:
        """FLG-072: only changed flags, in first-set order."""
        for fr in self._ordered_actual:
            cb(fr)
        return

    def has_flags(self) -> Bool:
        """FLG-007: true with at least one flag defined (hidden included)."""
        return len(self._formal) > 0

    def has_available_flags(self) raises -> Bool:
        """FLG-007: true with at least one non-hidden flag."""
        for fr in self._ordered_formal:
            if not fr[].hidden:
                return True
        return False

    # -- usage (FLG-006, FLG-137; wrapped formatting is W5.11) --------------

    def set_usage(mut self, f: UsageFn):
        """Install a usage callback (FLG-131)."""
        self._usage_fn = UsageFn(f.kind, f.text)

    def usage(mut self) raises:
        """FLG-131: the installed callback, else the default printer."""
        if self._usage_fn.kind == USAGE_TEXT:
            self._emit(self._usage_fn.text)
        elif self._usage_fn.kind == USAGE_DEFAULTS_ONLY:
            self.print_defaults()
        elif self._usage_fn.kind == USAGE_SILENT:
            pass
        else:
            self.default_usage()

    def default_usage(mut self) raises:
        """The default usage printer (FLG-006)."""
        self._emit("Usage of " + self._name + ":\n")
        self.print_defaults()

    def print_defaults(mut self) raises:
        """FLG-137."""
        self._emit(self.flag_usages())

    def flag_usages(mut self) raises -> String:
        """Unwrapped usage lines (`FlagUsagesWrapped(0)`)."""
        return self.flag_usages_wrapped(0)

    def flag_usages_wrapped(mut self, cols: Int) raises -> String:
        """`FlagUsagesWrapped(cols)` (FLG-242 .. FLG-252): `cols == 0` keeps
        each description on its line; `cols > 0` wraps it (FLG-250/251)."""
        var lines = List[String]()
        var rests = List[String]()
        var maxlen: Int = 0

        @__parameter
        def build(fr: FlagRef) raises:
            if fr[].hidden:
                return
            var line: String
            if fr[].shorthand != "" and fr[].shorthand_deprecated == "":
                line = "  -" + fr[].shorthand + ", --" + fr[].name
            else:
                line = "      --" + fr[].name
            var pair = unquote_usage(fr)
            var varname = pair[0]
            var usage = pair[1]
            if fv_is_bool_flag(fr[].value) and fv_type_name(fr[].value) == "bool":
                line += "[=true|false]"
            elif varname != "":
                line += " " + varname
            if fr[].no_opt_def_val != "":
                var t = fv_type_name(fr[].value)
                if t == "string":
                    line += '[="' + fr[].no_opt_def_val + '"]'
                elif t == "bool" or t == "boolfunc":
                    if fr[].no_opt_def_val != "true":
                        line += "[=" + fr[].no_opt_def_val + "]"
                elif t == "count":
                    if fr[].no_opt_def_val != "+1":
                        line += "[=" + fr[].no_opt_def_val + "]"
                else:
                    line += "[=" + fr[].no_opt_def_val + "]"
            # \x00 marker: replaced by alignment spacing below.
            line += "\x00"
            if line.byte_length() > maxlen:
                maxlen = line.byte_length()
            var rest = usage
            if not _default_is_zero_value(fr):
                if fv_type_name(fr[].value) == "string":
                    rest += " (default " + go_quote(fr[].def_value) + ")"
                else:
                    rest += " (default " + fr[].def_value + ")"
            if fr[].deprecated != "":
                rest += " (DEPRECATED: " + fr[].deprecated + ")"
            lines.append(line^)
            rests.append(rest^)

        self.visit_all[build]()
        var out = String()
        for li in range(len(lines)):
            var line = lines[li]
            var sidx = _find_marker(line)
            var spacing = String()
            var i: Int = maxlen - sidx
            while i > 0:
                spacing += " "
                i -= 1
            # Fprintln(buf, prefix, spacing, rest) joins with single spaces.
            out += (
                String(line[byte=0:sidx])
                + " "
                + spacing
                + " "
                + _wrap_usage(maxlen + 2, cols, rests[li])
                + "\n"
            )
        return out

    # -- thin named definers (FLG-285: one generic implementation) ----------

    def bool(
        mut self, name: String, default_value: Bool, usage: String, short: String = ""
    ) raises -> Binding[Bool]:
        return self.add[KBool](name, default_value, usage, short)

    def bool_var(
        mut self,
        cell: Binding[Bool],
        name: String,
        default_value: Bool,
        usage: String,
        short: String = "",
    ) raises -> FlagRef:
        return self.add_var[KBool](cell, name, default_value, usage, short)

    def count(
        mut self, name: String, usage: String, short: String = ""
    ) raises -> Binding[Int]:
        """Count definer: no default parameter (default 0), `no_opt_def_val`
        "+1" (FLG-030)."""
        var cell = self.add[KCount](name, 0, usage, short)
        var maybe = self.lookup(name)
        if maybe != None:
            var fr = maybe[]
            fr[].no_opt_def_val = "+1"
        return cell^

    def count_var(
        mut self,
        cell: Binding[Int],
        name: String,
        usage: String,
        short: String = "",
    ) raises -> FlagRef:
        var fr = self.add_var[KCount](cell, name, 0, usage, short)
        fr[].no_opt_def_val = "+1"
        return fr

    def func(
        mut self, name: String, usage: String, short: String = ""
    ) raises -> Binding[List[String]]:
        """FLG-032/193: records each value the flag is set to; no default."""
        return self.add[KFunc](name, List[String](), usage, short)

    def func_rejecting(
        mut self, name: String, usage: String, short: String, reject: String
    ) raises -> Binding[List[String]]:
        """A `func` flag whose callback refuses `reject` after recording it
        (flag_test.go's failing callback)."""
        var cell = self.add[KFunc](name, List[String](), usage, short)
        var maybe = self.lookup(name)
        if maybe != None:
            var fr = maybe[]
            fr[].value = FlagValue(FuncValue[False](cell.copy(), reject))
        return cell^

    def custom(
        mut self,
        name: String,
        default_value: String,
        usage: String,
        short: String = "",
        allowed: List[String] = List[String](),
        bool_like: Bool = False,
        error: String = "",
        type_name: String = "custom",
        parse_int: Bool = False,
        as_list: Bool = False,
    ) raises -> Tuple[Binding[String], Binding[List[String]]]:
        """FLG-029/162..165: register a user-defined value described as
        data. Returns the value cell and the list of every `set` call."""
        var cell = Binding[String](default_value)
        var calls = Binding[List[String]](List[String]())
        var value = FlagValue(
            CustomValue(
                cell.copy(),
                calls.copy(),
                allowed,
                bool_like,
                error,
                type_name,
                parse_int,
                as_list,
            )
        )
        var def_value = fv_string(value)
        var flag = Flag(
            name,
            short,
            usage,
            value^,
            def_value,
            False,
            "",
            "",
            False,
            "",
            Dict[String, List[String]](),
        )
        if bool_like:
            flag.no_opt_def_val = "true"  # FLG-163 (FLG-027)
        _ = self.add_flag(flag^)
        return (cell^, calls^)

    def bool_func(
        mut self, name: String, usage: String, short: String = ""
    ) raises -> Binding[List[String]]:
        """FLG-032/194: bool-like callback flag (`--flag` records "true")."""
        var cell = self.add[KBoolFunc](name, List[String](), usage, short)
        var maybe = self.lookup(name)
        if maybe != None:
            var fr = maybe[]
            fr[].no_opt_def_val = "true"
        return cell^

    def string(
        mut self, name: String, default_value: String, usage: String, short: String = ""
    ) raises -> Binding[String]:
        return self.add[KString](name, default_value.copy(), usage, short)

    def string_var(
        mut self,
        cell: Binding[String],
        name: String,
        default_value: String,
        usage: String,
        short: String = "",
    ) raises -> FlagRef:
        return self.add_var[KString](cell, name, default_value^, usage, short)

    def int(
        mut self, name: String, default_value: Int, usage: String, short: String = ""
    ) raises -> Binding[Int]:
        return self.add[KInt](name, default_value, usage, short)

    def int_var(
        mut self,
        cell: Binding[Int],
        name: String,
        default_value: Int,
        usage: String,
        short: String = "",
    ) raises -> FlagRef:
        return self.add_var[KInt](cell, name, default_value, usage, short)

    def int8(
        mut self, name: String, default_value: Int8, usage: String, short: String = ""
    ) raises -> Binding[Int8]:
        return self.add[KInt8](name, default_value, usage, short)

    def int8_var(
        mut self,
        cell: Binding[Int8],
        name: String,
        default_value: Int8,
        usage: String,
        short: String = "",
    ) raises -> FlagRef:
        return self.add_var[KInt8](cell, name, default_value, usage, short)

    def int16(
        mut self, name: String, default_value: Int16, usage: String, short: String = ""
    ) raises -> Binding[Int16]:
        return self.add[KInt16](name, default_value, usage, short)

    def int16_var(
        mut self,
        cell: Binding[Int16],
        name: String,
        default_value: Int16,
        usage: String,
        short: String = "",
    ) raises -> FlagRef:
        return self.add_var[KInt16](cell, name, default_value, usage, short)

    def int32(
        mut self, name: String, default_value: Int32, usage: String, short: String = ""
    ) raises -> Binding[Int32]:
        return self.add[KInt32](name, default_value, usage, short)

    def int32_var(
        mut self,
        cell: Binding[Int32],
        name: String,
        default_value: Int32,
        usage: String,
        short: String = "",
    ) raises -> FlagRef:
        return self.add_var[KInt32](cell, name, default_value, usage, short)

    def int64(
        mut self, name: String, default_value: Int64, usage: String, short: String = ""
    ) raises -> Binding[Int64]:
        return self.add[KInt64](name, default_value, usage, short)

    def int64_var(
        mut self,
        cell: Binding[Int64],
        name: String,
        default_value: Int64,
        usage: String,
        short: String = "",
    ) raises -> FlagRef:
        return self.add_var[KInt64](cell, name, default_value, usage, short)

    def uint(
        mut self, name: String, default_value: UInt, usage: String, short: String = ""
    ) raises -> Binding[UInt]:
        return self.add[KUint](name, default_value, usage, short)

    def uint_var(
        mut self,
        cell: Binding[UInt],
        name: String,
        default_value: UInt,
        usage: String,
        short: String = "",
    ) raises -> FlagRef:
        return self.add_var[KUint](cell, name, default_value, usage, short)

    def uint8(
        mut self, name: String, default_value: UInt8, usage: String, short: String = ""
    ) raises -> Binding[UInt8]:
        return self.add[KUint8](name, default_value, usage, short)

    def uint8_var(
        mut self,
        cell: Binding[UInt8],
        name: String,
        default_value: UInt8,
        usage: String,
        short: String = "",
    ) raises -> FlagRef:
        return self.add_var[KUint8](cell, name, default_value, usage, short)

    def uint16(
        mut self, name: String, default_value: UInt16, usage: String, short: String = ""
    ) raises -> Binding[UInt16]:
        return self.add[KUint16](name, default_value, usage, short)

    def uint16_var(
        mut self,
        cell: Binding[UInt16],
        name: String,
        default_value: UInt16,
        usage: String,
        short: String = "",
    ) raises -> FlagRef:
        return self.add_var[KUint16](cell, name, default_value, usage, short)

    def uint32(
        mut self, name: String, default_value: UInt32, usage: String, short: String = ""
    ) raises -> Binding[UInt32]:
        return self.add[KUint32](name, default_value, usage, short)

    def uint32_var(
        mut self,
        cell: Binding[UInt32],
        name: String,
        default_value: UInt32,
        usage: String,
        short: String = "",
    ) raises -> FlagRef:
        return self.add_var[KUint32](cell, name, default_value, usage, short)

    def uint64(
        mut self, name: String, default_value: UInt64, usage: String, short: String = ""
    ) raises -> Binding[UInt64]:
        return self.add[KUint64](name, default_value, usage, short)

    def uint64_var(
        mut self,
        cell: Binding[UInt64],
        name: String,
        default_value: UInt64,
        usage: String,
        short: String = "",
    ) raises -> FlagRef:
        return self.add_var[KUint64](cell, name, default_value, usage, short)

    def float32(
        mut self,
        name: String,
        default_value: Float32,
        usage: String,
        short: String = "",
    ) raises -> Binding[Float32]:
        return self.add[KFloat32](name, default_value, usage, short)

    def float32_var(
        mut self,
        cell: Binding[Float32],
        name: String,
        default_value: Float32,
        usage: String,
        short: String = "",
    ) raises -> FlagRef:
        return self.add_var[KFloat32](cell, name, default_value, usage, short)

    def float64(
        mut self,
        name: String,
        default_value: Float64,
        usage: String,
        short: String = "",
    ) raises -> Binding[Float64]:
        return self.add[KFloat64](name, default_value, usage, short)

    def float64_var(
        mut self,
        cell: Binding[Float64],
        name: String,
        default_value: Float64,
        usage: String,
        short: String = "",
    ) raises -> FlagRef:
        return self.add_var[KFloat64](cell, name, default_value, usage, short)

    def duration(
        mut self,
        name: String,
        default_value: GoDuration,
        usage: String,
        short: String = "",
    ) raises -> Binding[GoDuration]:
        return self.add[KDuration](name, default_value, usage, short)

    def duration_var(
        mut self,
        cell: Binding[GoDuration],
        name: String,
        default_value: GoDuration,
        usage: String,
        short: String = "",
    ) raises -> FlagRef:
        return self.add_var[KDuration](cell, name, default_value, usage, short)

    def ip(
        mut self,
        name: String,
        default_value: IP,
        usage: String,
        short: String = "",
    ) raises -> Binding[IP]:
        return self.add[KIP](name, default_value, usage, short)

    def ip_var(
        mut self,
        cell: Binding[IP],
        name: String,
        default_value: IP,
        usage: String,
        short: String = "",
    ) raises -> FlagRef:
        return self.add_var[KIP](cell, name, default_value, usage, short)

    def ip_mask(
        mut self,
        name: String,
        default_value: IPMask,
        usage: String,
        short: String = "",
    ) raises -> Binding[IPMask]:
        return self.add[KIPMask](name, default_value, usage, short)

    def ip_mask_var(
        mut self,
        cell: Binding[IPMask],
        name: String,
        default_value: IPMask,
        usage: String,
        short: String = "",
    ) raises -> FlagRef:
        return self.add_var[KIPMask](cell, name, default_value, usage, short)

    def ip_net(
        mut self,
        name: String,
        default_value: IPNet,
        usage: String,
        short: String = "",
    ) raises -> Binding[IPNet]:
        return self.add[KIPNet](name, default_value, usage, short)

    def ip_net_var(
        mut self,
        cell: Binding[IPNet],
        name: String,
        default_value: IPNet,
        usage: String,
        short: String = "",
    ) raises -> FlagRef:
        return self.add_var[KIPNet](cell, name, default_value, usage, short)

    def bytes_hex(
        mut self,
        name: String,
        default_value: List[UInt8],
        usage: String,
        short: String = "",
    ) raises -> Binding[List[UInt8]]:
        return self.add[KBytesHex](name, default_value, usage, short)

    def bytes_hex_var(
        mut self,
        cell: Binding[List[UInt8]],
        name: String,
        default_value: List[UInt8],
        usage: String,
        short: String = "",
    ) raises -> FlagRef:
        return self.add_var[KBytesHex](cell, name, default_value, usage, short)

    def bytes_base64(
        mut self,
        name: String,
        default_value: List[UInt8],
        usage: String,
        short: String = "",
    ) raises -> Binding[List[UInt8]]:
        return self.add[KBytesBase64](name, default_value, usage, short)

    def bytes_base64_var(
        mut self,
        cell: Binding[List[UInt8]],
        name: String,
        default_value: List[UInt8],
        usage: String,
        short: String = "",
    ) raises -> FlagRef:
        return self.add_var[KBytesBase64](cell, name, default_value, usage, short)

    def time(
        mut self,
        name: String,
        default_value: GoTime,
        usage: String,
        short: String = "",
    ) raises -> Binding[GoTime]:
        return self.add[KTime](name, default_value, usage, short)

    def time_var(
        mut self,
        cell: Binding[GoTime],
        name: String,
        default_value: GoTime,
        usage: String,
        short: String = "",
    ) raises -> FlagRef:
        return self.add_var[KTime](cell, name, default_value, usage, short)

    def bool_slice(
        mut self,
        name: String,
        default_value: List[Bool],
        usage: String,
        short: String = "",
    ) raises -> Binding[List[Bool]]:
        return self.add[KBoolSlice](name, default_value, usage, short)

    def bool_slice_var(
        mut self,
        cell: Binding[List[Bool]],
        name: String,
        default_value: List[Bool],
        usage: String,
        short: String = "",
    ) raises -> FlagRef:
        return self.add_var[KBoolSlice](cell, name, default_value, usage, short)

    def int_slice(
        mut self,
        name: String,
        default_value: List[Int],
        usage: String,
        short: String = "",
    ) raises -> Binding[List[Int]]:
        return self.add[KIntSlice](name, default_value.copy(), usage, short)

    def int_slice_var(
        mut self,
        cell: Binding[List[Int]],
        name: String,
        default_value: List[Int],
        usage: String,
        short: String = "",
    ) raises -> FlagRef:
        return self.add_var[KIntSlice](cell, name, default_value, usage, short)

    def int32_slice(
        mut self,
        name: String,
        default_value: List[Int32],
        usage: String,
        short: String = "",
    ) raises -> Binding[List[Int32]]:
        return self.add[KInt32Slice](name, default_value, usage, short)

    def int32_slice_var(
        mut self,
        cell: Binding[List[Int32]],
        name: String,
        default_value: List[Int32],
        usage: String,
        short: String = "",
    ) raises -> FlagRef:
        return self.add_var[KInt32Slice](cell, name, default_value, usage, short)

    def int64_slice(
        mut self,
        name: String,
        default_value: List[Int64],
        usage: String,
        short: String = "",
    ) raises -> Binding[List[Int64]]:
        return self.add[KInt64Slice](name, default_value, usage, short)

    def int64_slice_var(
        mut self,
        cell: Binding[List[Int64]],
        name: String,
        default_value: List[Int64],
        usage: String,
        short: String = "",
    ) raises -> FlagRef:
        return self.add_var[KInt64Slice](cell, name, default_value, usage, short)

    def uint_slice(
        mut self,
        name: String,
        default_value: List[UInt],
        usage: String,
        short: String = "",
    ) raises -> Binding[List[UInt]]:
        return self.add[KUintSlice](name, default_value, usage, short)

    def uint_slice_var(
        mut self,
        cell: Binding[List[UInt]],
        name: String,
        default_value: List[UInt],
        usage: String,
        short: String = "",
    ) raises -> FlagRef:
        return self.add_var[KUintSlice](cell, name, default_value, usage, short)

    def float32_slice(
        mut self,
        name: String,
        default_value: List[Float32],
        usage: String,
        short: String = "",
    ) raises -> Binding[List[Float32]]:
        return self.add[KFloat32Slice](name, default_value, usage, short)

    def float32_slice_var(
        mut self,
        cell: Binding[List[Float32]],
        name: String,
        default_value: List[Float32],
        usage: String,
        short: String = "",
    ) raises -> FlagRef:
        return self.add_var[KFloat32Slice](cell, name, default_value, usage, short)

    def float64_slice(
        mut self,
        name: String,
        default_value: List[Float64],
        usage: String,
        short: String = "",
    ) raises -> Binding[List[Float64]]:
        return self.add[KFloat64Slice](name, default_value, usage, short)

    def float64_slice_var(
        mut self,
        cell: Binding[List[Float64]],
        name: String,
        default_value: List[Float64],
        usage: String,
        short: String = "",
    ) raises -> FlagRef:
        return self.add_var[KFloat64Slice](cell, name, default_value, usage, short)

    def duration_slice(
        mut self,
        name: String,
        default_value: List[GoDuration],
        usage: String,
        short: String = "",
    ) raises -> Binding[List[GoDuration]]:
        return self.add[KDurationSlice](name, default_value, usage, short)

    def duration_slice_var(
        mut self,
        cell: Binding[List[GoDuration]],
        name: String,
        default_value: List[GoDuration],
        usage: String,
        short: String = "",
    ) raises -> FlagRef:
        return self.add_var[KDurationSlice](cell, name, default_value, usage, short)

    def ip_slice(
        mut self,
        name: String,
        default_value: List[IP],
        usage: String,
        short: String = "",
    ) raises -> Binding[List[IP]]:
        return self.add[KIPSlice](name, default_value, usage, short)

    def ip_slice_var(
        mut self,
        cell: Binding[List[IP]],
        name: String,
        default_value: List[IP],
        usage: String,
        short: String = "",
    ) raises -> FlagRef:
        return self.add_var[KIPSlice](cell, name, default_value, usage, short)

    def ip_net_slice(
        mut self,
        name: String,
        default_value: List[IPNet],
        usage: String,
        short: String = "",
    ) raises -> Binding[List[IPNet]]:
        return self.add[KIPNetSlice](name, default_value, usage, short)

    def ip_net_slice_var(
        mut self,
        cell: Binding[List[IPNet]],
        name: String,
        default_value: List[IPNet],
        usage: String,
        short: String = "",
    ) raises -> FlagRef:
        return self.add_var[KIPNetSlice](cell, name, default_value, usage, short)

    def string_slice(
        mut self,
        name: String,
        default_value: List[String],
        usage: String,
        short: String = "",
    ) raises -> Binding[List[String]]:
        return self.add[KStringSlice](name, default_value.copy(), usage, short)

    def string_slice_var(
        mut self,
        cell: Binding[List[String]],
        name: String,
        default_value: List[String],
        usage: String,
        short: String = "",
    ) raises -> FlagRef:
        return self.add_var[KStringSlice](cell, name, default_value, usage, short)

    def string_array(
        mut self,
        name: String,
        default_value: List[String],
        usage: String,
        short: String = "",
    ) raises -> Binding[List[String]]:
        return self.add[KStringArray](name, default_value.copy(), usage, short)

    def string_array_var(
        mut self,
        cell: Binding[List[String]],
        name: String,
        default_value: List[String],
        usage: String,
        short: String = "",
    ) raises -> FlagRef:
        return self.add_var[KStringArray](cell, name, default_value, usage, short)

    def string_to_string(
        mut self,
        name: String,
        default_value: Dict[String, String],
        usage: String,
        short: String = "",
    ) raises -> Binding[Dict[String, String]]:
        return self.add[KStringToString](name, default_value.copy(), usage, short)

    def string_to_string_var(
        mut self,
        cell: Binding[Dict[String, String]],
        name: String,
        default_value: Dict[String, String],
        usage: String,
        short: String = "",
    ) raises -> FlagRef:
        return self.add_var[KStringToString](
            cell, name, default_value.copy(), usage, short
        )

    def string_to_int(
        mut self,
        name: String,
        default_value: Dict[String, Int],
        usage: String,
        short: String = "",
    ) raises -> Binding[Dict[String, Int]]:
        return self.add[KStringToInt](name, default_value.copy(), usage, short)

    def string_to_int_var(
        mut self,
        cell: Binding[Dict[String, Int]],
        name: String,
        default_value: Dict[String, Int],
        usage: String,
        short: String = "",
    ) raises -> FlagRef:
        return self.add_var[KStringToInt](
            cell, name, default_value.copy(), usage, short
        )

    def string_to_int64(
        mut self,
        name: String,
        default_value: Dict[String, Int],
        usage: String,
        short: String = "",
    ) raises -> Binding[Dict[String, Int64]]:
        return self.add[KStringToInt64](name, default_value.copy(), usage, short)

    def string_to_int64_var(
        mut self,
        cell: Binding[Dict[String, Int]],
        name: String,
        default_value: Dict[String, Int],
        usage: String,
        short: String = "",
    ) raises -> FlagRef:
        return self.add_var[KStringToInt64](
            cell, name, default_value.copy(), usage, short
        )


# ---------------------------------------------------------------------------
# Usage helpers (upstream UnquoteUsage / defaultIsZeroValue)
# ---------------------------------------------------------------------------


def _is_ws_byte(b: Int) -> Bool:
    return b == 0x20 or b == 0x09 or b == 0x0A


def _repeat_space(n: Int) -> String:
    var out = String()
    for _ in range(n):
        out += " "
    return out


def _replace_newlines(s: String, with_: String) -> String:
    var out = String()
    var start = 0
    var n = s.byte_length()
    var i = 0
    while i < n:
        if Int(s.unsafe_ptr()[unsafe_offset=i]) == 0x0A:
            out += String(s[byte=start:i]) + with_
            start = i + 1
        i += 1
    out += String(s[byte=start:n])
    return out


def _wrap_n(i: Int, slop: Int, s: String) -> Tuple[String, String]:
    """Upstream `wrapN` (FLG-251): split `s` at a break point within the first
    `i` bytes; returns (chunk, rest)."""
    var n = s.byte_length()
    if i + slop > n:
        return Tuple(s, String())
    var w = -1
    var nl = -1
    var k = i - 1
    while k >= 0:
        var b = Int(s.unsafe_ptr()[unsafe_offset=k])
        if w < 0 and _is_ws_byte(b):
            w = k
        if nl < 0 and b == 0x0A:
            nl = k
        k -= 1
    if w <= 0:
        # An over-wide word: emit up to the first whitespace, then continue.
        var j = 0
        while j < n:
            if _is_ws_byte(Int(s.unsafe_ptr()[unsafe_offset=j])):
                return Tuple(String(s[byte=0:j]), String(s[byte = j + 1 : n]))
            j += 1
        return Tuple(s, String())
    if nl > 0 and nl < w:
        return Tuple(String(s[byte=0:nl]), String(s[byte = nl + 1 : n]))
    return Tuple(String(s[byte=0:w]), String(s[byte = w + 1 : n]))


def _wrap_usage(indent: Int, cols: Int, s: String) -> String:
    """Upstream `wrap(i, w, s)` (FLG-249 .. FLG-251)."""
    var pad = _repeat_space(indent)
    if cols == 0:
        return _replace_newlines(s, "\n" + pad)
    var i = indent
    var width = cols - i
    var r = String()
    if width < 24:
        i = 16
        width = cols - i
        r += "\n" + _repeat_space(i)
    if width < 24:
        # FLG-250: still too narrow, so format as with `cols == 0`, at the
        # original indent and without moving to a new line.
        return _replace_newlines(s, "\n" + pad)
    var slop = 5
    width -= slop
    var first = _wrap_n(width, slop, s)
    var rest = first[1]
    r += _replace_newlines(first[0], "\n" + _repeat_space(i))
    while rest != "":
        var t = _wrap_n(width, slop, rest)
        rest = t[1]
        r += "\n" + _repeat_space(i) + _replace_newlines(t[0], "\n" + _repeat_space(i))
    return r


def _find_marker(line: String) -> Int:
    var n = line.byte_length()
    var i: Int = 0
    while i < n:
        if Int(line.unsafe_ptr()[unsafe_offset=i]) == 0:
            return i
        i += 1
    return n


def unquote_usage(fr: FlagRef) -> Tuple[String, String]:
    """Back-quoted placeholder extraction + type-name mapping (upstream
    `UnquoteUsage`; full FLG-240/FLG-241 coverage lands with W5.11)."""
    var usage = fr[].usage
    var n = usage.byte_length()
    var i: Int = 0
    while i < n:
        if Int(usage.unsafe_ptr()[unsafe_offset=i]) == Int(ord("`")):
            var j = i + 1
            while j < n:
                if Int(usage.unsafe_ptr()[unsafe_offset=j]) == Int(ord("`")):
                    var name = String(usage[byte = i + 1 : j])
                    return (
                        name,
                        String(usage[byte=0:i])
                        + name
                        + String(usage[byte = j + 1 : n]),
                    )
                j += 1
            break
        i += 1
    var name = fv_type_name(fr[].value)
    if fv_is_bool_flag(fr[].value):
        name = ""
    if name == "bool" or name == "boolfunc":
        name = ""
    elif name == "func":
        name = "value"
    elif name == "float64":
        name = "float"
    elif name == "int64":
        name = "int"
    elif name == "uint64":
        name = "uint"
    elif name == "stringSlice":
        name = "strings"
    elif name == "intSlice":
        name = "ints"
    elif name == "uintSlice":
        name = "uints"
    elif name == "boolSlice":
        name = "bools"
    return (name, usage)


def _default_is_zero_value(fr: FlagRef) -> Bool:
    """Upstream `Flag.defaultIsZeroValue` for this wave's kinds."""
    if fv_is_bool_flag(fr[].value):
        return fr[].def_value == "false" or fr[].def_value == ""
    var k = fv_kind(fr[].value)
    if (
        k == ValueKind.INT
        or k == ValueKind.INT8
        or k == ValueKind.INT16
        or k == ValueKind.INT32
        or k == ValueKind.INT64
        or k == ValueKind.UINT
        or k == ValueKind.UINT8
        or k == ValueKind.UINT16
        or k == ValueKind.UINT32
        or k == ValueKind.UINT64
        or k == ValueKind.COUNT
        or k == ValueKind.FLOAT32
        or k == ValueKind.FLOAT64
    ):
        return fr[].def_value == "0"
    if k == ValueKind.STRING:
        return fr[].def_value == ""
    if k == ValueKind.DURATION:
        return fr[].def_value == "0" or fr[].def_value == "0s"
    if k == ValueKind.IP or k == ValueKind.IPMASK or k == ValueKind.IPNET:
        return fr[].def_value == "<nil>"
    if (
        k == ValueKind.INT_SLICE
        or k == ValueKind.STRING_SLICE
        or k == ValueKind.STRING_ARRAY
    ):
        return fr[].def_value == "[]"
    # every other kind (int16, the other slices, maps, bytes, time, func
    # and custom values) is zero only on false/<nil>/""/0 — so e.g. an
    # empty float64Slice or stringToString default shows `(default [])`
    return (
        fr[].def_value == "false"
        or fr[].def_value == "<nil>"
        or fr[].def_value == ""
        or fr[].def_value == "0"
    )


def _exit_process(code: Int):
    """Exit the process (FLG-134/FLG-135).

    `exit(2)` never returns, so the declared `Int` return type is never
    produced (the stdlib's own `write` extern collides with a manual
    declaration but `exit` is free; see `write_stderr` for that saga)."""
    var _ = external_call["exit", Int](code)
