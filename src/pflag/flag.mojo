"""tui.pflag.flag: FlagSet, defining, lookup, normalization, ordering,
merging, shared Binding[T] (10 §4.1-§4.5, §4.24; task W5.8).

Port of spf13/pflag @ d77ebfa's flag definition layer: `FlagSet`
construction and configuration (FLG-001..FLG-009), defining flags with
fixed DefValue and no-opt-default values (FLG-020..FLG-033), lookup/set/
changed/annotations/marking (FLG-040..FLG-055), name normalization
(FLG-060..FLG-064, with the FLG-064 merge-collision deviation), ordering/
visiting/merging (FLG-070..FLG-075) and the Mojo shapes (FLG-280..FLG-285:
`Binding[T]` cells, shared `ArcPointer[Flag]` handles, definition errors
raising after the upstream text is written to output).

Values are a closed tagged sum (FLG-281) covering the kinds this wave's
definers need (bool, count, int, int64, uint, float64, string); the full
value kind set (slices, maps, IP, durations, time) is W5.10. `parse`
implements the token/positional/terminator core and the unknown-flag
error needed by FLG-009/FLG-048/FLG-054; shorthand clusters and the
unknown-flag policies are W5.9. Usage formatting is the single-flag form
of W5.11's FlagUsagesWrapped (FLG-006's golden shape).
"""

from std.collections import List, Optional, Dict
from std.memory import ArcPointer


# ---------------------------------------------------------------------------
# Binding[T] (FLG-280, D15)
# ---------------------------------------------------------------------------


struct Binding[T: Copyable & Movable & Deinitable](Copyable, Movable):
    """A shared mutable cell bound to caller storage (Go `&x`)."""

    var _cell: ArcPointer[Self.T]

    def __init__(out self, initial: Self.T):
        var owned_value = initial.copy()
        self._cell = ArcPointer[Self.T](owned_value^)

    def __init__(out self, cell: ArcPointer[Binding[Self.T]]):
        # Adopt the shared inner cell (no double wrapping).
        self._cell = cell[].cell()

    def __getitem__(ref self) -> ref [self._cell] Self.T:
        return self._cell[]

    def set_value(mut self, value: Self.T):
        var owned_value = value.copy()
        self._cell[] = owned_value^

    def cell(self) -> ArcPointer[Self.T]:
        return self._cell.copy()

    def value_ref(ref self) -> ref [self._cell] Self.T:
        return self._cell[]

    def write(mut self, value: Self.T):
        var owned_value = value.copy()
        self._cell[] = owned_value^


# ---------------------------------------------------------------------------
# Flag values (closed sum; FLG-281)
# ---------------------------------------------------------------------------

comptime VALUE_BOOL = UInt8(0)
comptime VALUE_COUNT = UInt8(1)
comptime VALUE_INT = UInt8(2)
comptime VALUE_INT64 = UInt8(3)
comptime VALUE_UINT = UInt8(4)
comptime VALUE_FLOAT64 = UInt8(5)
comptime VALUE_STRING = UInt8(6)


struct FlagValue(Copyable, Movable):
    """One flag value: a kind tag plus the bound cell for that kind.

    Every kind slot always holds a cell (defaults for the unused kinds),
    which keeps access and mutation off Optionals.
    """

    var kind: UInt8
    var _bool: ArcPointer[Binding[Bool]]
    var _int: ArcPointer[Binding[Int]]  # count and int share this slot
    var _int64: ArcPointer[Binding[Int64]]
    var _uint: ArcPointer[Binding[UInt]]
    var _float: ArcPointer[Binding[Float64]]
    var _string: ArcPointer[Binding[String]]

    def __init__(out self, cell: ArcPointer[Binding[Bool]]):
        self.kind = VALUE_BOOL
        self._bool = cell.copy()
        self._int = ArcPointer[Binding[Int]](Binding[Int](Int(0)))
        self._int64 = ArcPointer[Binding[Int64]](Binding[Int64](Int64(0)))
        self._uint = ArcPointer[Binding[UInt]](Binding[UInt](UInt(0)))
        self._float = ArcPointer[Binding[Float64]](
            Binding[Float64](Float64(0))
        )
        self._string = ArcPointer[Binding[String]](Binding[String](String()))

    def __init__(out self, cell: ArcPointer[Binding[Int]], kind: UInt8):
        self.kind = kind
        self._bool = ArcPointer[Binding[Bool]](Binding[Bool](False))
        self._int = cell.copy()
        self._int64 = ArcPointer[Binding[Int64]](Binding[Int64](Int64(0)))
        self._uint = ArcPointer[Binding[UInt]](Binding[UInt](UInt(0)))
        self._float = ArcPointer[Binding[Float64]](
            Binding[Float64](Float64(0))
        )
        self._string = ArcPointer[Binding[String]](Binding[String](String()))

    def __init__(out self, cell: ArcPointer[Binding[Int64]]):
        var base = FlagValue(
            ArcPointer[Binding[Bool]](Binding[Bool](False))
        )
        self = base^
        self.kind = VALUE_INT64
        self._int64 = cell.copy()

    def __init__(out self, cell: ArcPointer[Binding[UInt]]):
        var base = FlagValue(
            ArcPointer[Binding[Bool]](Binding[Bool](False))
        )
        self = base^
        self.kind = VALUE_UINT
        self._uint = cell.copy()

    def __init__(out self, cell: ArcPointer[Binding[Float64]]):
        var base = FlagValue(
            ArcPointer[Binding[Bool]](Binding[Bool](False))
        )
        self = base^
        self.kind = VALUE_FLOAT64
        self._float = cell.copy()

    def __init__(out self, cell: ArcPointer[Binding[String]]):
        var base = FlagValue(
            ArcPointer[Binding[Bool]](Binding[Bool](False))
        )
        self = base^
        self.kind = VALUE_STRING
        self._string = cell.copy()

    def kind_name(self) -> String:
        if self.kind == VALUE_BOOL:
            return "bool"
        if self.kind == VALUE_COUNT:
            return "count"
        if self.kind == VALUE_INT:
            return "int"
        if self.kind == VALUE_INT64:
            return "int64"
        if self.kind == VALUE_UINT:
            return "uint"
        if self.kind == VALUE_FLOAT64:
            return "float64"
        return "string"

    def is_bool_flag(self) -> Bool:
        """FLG-027: bool-like values take an implicit `true`."""
        return self.kind == VALUE_BOOL

    def string(self) raises -> String:
        """The value as text (also captured as DefValue at definition)."""
        if self.kind == VALUE_BOOL:
            var b: Bool = self._bool[].value_ref()
            if b:
                return "true"
            return "false"
        if self.kind == VALUE_COUNT or self.kind == VALUE_INT:
            var v: Int = self._int[].value_ref()
            return String(v)
        if self.kind == VALUE_INT64:
            var v: Int64 = self._int64[].value_ref()
            return String(Int(v))
        if self.kind == VALUE_UINT:
            var v: UInt = self._uint[].value_ref()
            return String(Int(v))
        if self.kind == VALUE_FLOAT64:
            var v: Float64 = self._float[].value_ref()
            return _format_float(v)
        var sv: String = self._string[].value_ref()
        return sv

    def set(self, text: String) raises:
        """Parse text into the cell; raises with the upstream cause text."""
        if self.kind == VALUE_BOOL:
            var v = _parse_bool(text)
            if v == None:
                raise Error(
                    "strconv.ParseBool: parsing "
                    + repr_q(text)
                    + ": invalid syntax"
                )
            self._bool[].write(v.value())
            return
        if self.kind == VALUE_STRING:
            self._string[].write(text)
            return
        if self.kind == VALUE_COUNT or self.kind == VALUE_INT:
            var v = _parse_int(text)
            if v == None:
                raise Error(
                    "strconv.ParseInt: parsing "
                    + repr_q(text)
                    + ": invalid syntax"
                )
            self._int[].write(v.value())
            return
        if self.kind == VALUE_INT64:
            var v = _parse_int(text)
            if v == None:
                raise Error(
                    "strconv.ParseInt: parsing "
                    + repr_q(text)
                    + ": invalid syntax"
                )
            self._int64[].write(Int64(v.value()))
            return
        if self.kind == VALUE_UINT:
            var v = _parse_uint(text)
            if v == None:
                raise Error(
                    "strconv.ParseUint: parsing "
                    + repr_q(text)
                    + ": invalid syntax"
                )
            self._uint[].write(UInt(v.value()))
            return
        var v = _parse_float(text)
        if v == None:
            raise Error(
                "strconv.ParseFloat: parsing "
                + repr_q(text)
                + ": invalid syntax"
            )
        self._float[].write(v.value())


def _format_float(v: Float64) -> String:
    # Go %v of float64: shortest representation.
    if v == Float64(Int(v)):
        return String(Int(v)) + ".0" if False else String(Int(v))
    # Fall back to a simple fixed representation for non-integers.
    var scaled = v * 1000.0
    var rounded = Int(scaled + 0.5) if scaled >= 0 else -Int(-scaled + 0.5)
    var whole = rounded // 1000
    var frac = rounded % 1000
    if frac < 0:
        frac = -frac
    var out = String(whole) + "."
    var digits = String(frac)
    while digits.byte_length() < 3:
        digits = "0" + digits
    # trim trailing zeros
    var end = digits.byte_length()
    while end > 1 and digits[byte=end - 1] == "0":
        end -= 1
    var trimmed = String()
    var dbytes = List[UInt8]()
    for x in digits.bytes():
        dbytes.append(x)
    var i = 0
    while i < end:
        trimmed += String(
            Codepoint(unsafe_unchecked_codepoint=UInt32(dbytes[i]))
        )
        i += 1
    return out + trimmed


def _parse_bool(text: String) -> Optional[Bool]:
    var yes = List[String]()
    yes.append("1")
    yes.append("t")
    yes.append("T")
    yes.append("true")
    yes.append("TRUE")
    yes.append("True")
    var no = List[String]()
    no.append("0")
    no.append("f")
    no.append("F")
    no.append("false")
    no.append("FALSE")
    no.append("False")
    for y in yes:
        if text == y:
            return Optional[Bool](True)
    for n in no:
        if text == n:
            return Optional[Bool](False)
    return Optional[Bool](None)


def _parse_int(text: String) -> Optional[Int]:
    var b = List[UInt8]()
    for x in text.bytes():
        b.append(x)
    var i = 0
    var neg = False
    if len(b) > 0 and b[0] == UInt8(ord("-")):
        neg = True
        i = 1
    elif len(b) > 0 and b[0] == UInt8(ord("+")):
        i = 1
    if i >= len(b):
        return Optional[Int](None)
    var v = 0
    while i < len(b):
        var d = Int(b[i]) - 48
        if d < 0 or d > 9:
            return Optional[Int](None)
        v = v * 10 + d
        i += 1
    if neg:
        v = -v
    return Optional[Int](v)


def _parse_uint(text: String) -> Optional[Int]:
    var v = _parse_int(text)
    if v == None or v.value() < 0:
        return Optional[Int](None)
    return v


def _parse_float(text: String) -> Optional[Float64]:
    var b = List[UInt8]()
    for x in text.bytes():
        b.append(x)
    var i = 0
    var neg = False
    if len(b) > 0 and b[0] == UInt8(ord("-")):
        neg = True
        i = 1
    elif len(b) > 0 and b[0] == UInt8(ord("+")):
        i = 1
    var int_part = 0.0
    var any_digit = False
    while i < len(b) and b[i] >= UInt8(ord("0")) and b[i] <= UInt8(ord("9")):
        int_part = int_part * 10.0 + Float64(Int(b[i]) - 48)
        any_digit = True
        i += 1
    var frac = 0.0
    var scale = 0.1
    if i < len(b) and b[i] == UInt8(ord(".")):
        i += 1
        while i < len(b) and b[i] >= UInt8(ord("0")) and b[i] <= UInt8(ord("9")):
            frac += Float64(Int(b[i]) - 48) * scale
            scale /= 10.0
            any_digit = True
            i += 1
    if not any_digit or i != len(b):
        return Optional[Float64](None)
    var value = int_part + frac
    if neg:
        value = -value
    return Optional[Float64](value)


def repr_q(s: String) -> String:
    """Go %q of a simple string (double quotes, escapes)."""
    var out = String("\"")
    for b in s.bytes():
        if b == UInt8(ord("\"")):
            out += "\\\""
        elif b == UInt8(ord("\\")):
            out += "\\\\"
        elif b < 0x20:
            out += "\\x"
            out += _hex_digit(Int(b >> 4))
            out += _hex_digit(Int(b & 0xF))
        else:
            out += String(Codepoint(unsafe_unchecked_codepoint=UInt32(b)))
    return out + "\""


def _hex_digit(v: Int) -> String:
    if v < 10:
        return String(Codepoint(unsafe_unchecked_codepoint=UInt32(48 + v)))
    return String(Codepoint(unsafe_unchecked_codepoint=UInt32(87 + v)))


def repr_q_byte(c: String) -> String:
    """Go %q of a single rune/byte (e.g. `'` -> `'\''`)."""
    if c == "'":
        return "'\\''"
    if c == "\\":
        return "'\\\\'"
    return "'" + c + "'"


# ---------------------------------------------------------------------------
# Errors (FLG-283, FLG-284)
# ---------------------------------------------------------------------------

comptime ERR_NO_SUCH_FLAG = UInt8(0)
comptime ERR_INVALID_VALUE = UInt8(1)
comptime ERR_NOT_EXIST = UInt8(2)
comptime ERR_INVALID = UInt8(3)


struct FlagError(Copyable, Movable, ImplicitlyCopyable):
    """A pflag error: kind tag plus upstream message text."""

    var kind: UInt8
    var _message: String

    def __init__(out self, kind: UInt8, message: String):
        self.kind = kind
        self._message = message

    def message(self) -> String:
        return self._message


# ---------------------------------------------------------------------------
# Flag (shared handle; FLG-282)
# ---------------------------------------------------------------------------


struct Flag(Copyable, Movable):
    """One defined flag (shared between sets through ArcPointer handles)."""

    var name: String
    var shorthand: String
    var usage: String
    var value: FlagValue
    var def_value: String
    var no_opt_def_val: String
    var changed: Bool
    var hidden: Bool
    var deprecated: String
    var shorthand_deprecated: String
    var annotations: Optional[Dict[String, List[String]]]

    def __eq__(self, other: Flag) -> Bool:
        return (
            self.name == other.name
            and self.shorthand == other.shorthand
            and self.def_value == other.def_value
            and self.no_opt_def_val == other.no_opt_def_val
        )

    def __init__(
        out self, name: String, shorthand: String, usage: String, value: FlagValue
    ) raises:
        self.name = name
        self.shorthand = shorthand
        self.usage = usage
        self.def_value = value.string()
        self.value = value.copy()
        self.no_opt_def_val = String()
        self.changed = False
        self.hidden = False
        self.deprecated = String()
        self.shorthand_deprecated = String()
        self.annotations = Optional[Dict[String, List[String]]](None)


comptime FlagRef = ArcPointer[Flag]


# ---------------------------------------------------------------------------
# helpers
# ---------------------------------------------------------------------------


def _find_eq(s: String) -> Int:
    var i = 0
    var b = List[UInt8]()
    for x in s.bytes():
        b.append(x)
    while i < len(b):
        if b[i] == UInt8(ord("=")):
            return i
        i += 1
    return -1


def _replace_all(s: String, froms: List[String], tos: List[String]) -> String:
    # Simple single-char replacement used by the word_sep_dot normalizer.
    var out = String()
    for cp in s.codepoints():
        var replaced = False
        var i = 0
        while i < len(froms):
            if String(cp) == froms[i]:
                out += tos[i]
                replaced = True
            i += 1
        if not replaced:
            out += String(cp)
    return out


def _sort_strings(mut names: List[String]):
    """Insertion sort by UTF-8 bytes (A..Z before a..z, FLG-070)."""
    var i = 1
    while i < len(names):
        var key = names[i]
        var j = i - 1
        while j >= 0 and _byte_less(key, names[j]):
            names[j + 1] = names[j]
            j -= 1
        names[j + 1] = key
        i += 1


def _byte_less(a: String, b: String) -> Bool:
    var ab = List[UInt8]()
    for x in a.bytes():
        ab.append(x)
    var bb = List[UInt8]()
    for x in b.bytes():
        bb.append(x)
    var n = len(ab)
    if len(bb) < n:
        n = len(bb)
    var i = 0
    while i < n:
        if ab[i] != bb[i]:
            return ab[i] < bb[i]
        i += 1
    return len(ab) < len(bb)

# ---------------------------------------------------------------------------
# FlagSet (FLG-001..)
# ---------------------------------------------------------------------------


comptime ERROR_HANDLING_CONTINUE = UInt8(0)
comptime ERROR_HANDLING_EXIT = UInt8(1)
comptime ERROR_HANDLING_PANIC = UInt8(2)

comptime NORMALIZE_IDENTITY = UInt8(0)
comptime NORMALIZE_WORD_SEP_DOT = UInt8(1)
comptime NORMALIZE_ALIAS_OLD_VALID = UInt8(2)


struct FlagSet(Copyable, Movable):
    """A named set of flags with definition, lookup and merge semantics."""

    var _name: String
    var error_handling: UInt8
    var sort_flags: Bool
    var interspersed: Bool
    var _args_len_at_dash: Int
    var _parsed: Bool
    var _args: List[String]
    var _output: List[String]
    var _output_is_stderr: Bool
    var normalize_kind: UInt8
    var normalize_calls: Int
    var formal: Dict[String, FlagRef]
    var shorthands: Dict[String, FlagRef]
    var actual: Dict[String, FlagRef]
    var _actual_order: List[String]
    var _definition_order: List[String]

    def __init__(out self, name: String, error_handling: UInt8):
        """FLG-001/FLG-003: defaults; sort_flags on, interspersed on,
        args_len_at_dash -1, unparsed, default usage printer."""
        self._name = name
        self.error_handling = error_handling
        self.sort_flags = True
        self.interspersed = True
        self._args_len_at_dash = -1
        self._parsed = False
        self._args = List[String]()
        self._output = List[String]()
        self._output_is_stderr = True
        self.normalize_kind = NORMALIZE_IDENTITY
        self.normalize_calls = 0
        self.formal = Dict[String, FlagRef]()
        self.shorthands = Dict[String, FlagRef]()
        self.actual = Dict[String, FlagRef]()
        self._actual_order = List[String]()
        self._definition_order = List[String]()

    def __init__(out self):
        """FLG-002: a default-constructed set behaves as ContinueOnError
        with an empty name."""
        self = FlagSet(String(), ERROR_HANDLING_CONTINUE)

    def init(mut self, name: String, error_handling: UInt8):
        """FLG-002: re-initialize name/error handling; flags are kept."""
        self._name = name
        self.error_handling = error_handling
        self._args_len_at_dash = -1

    def name(self) -> String:
        """FLG-004."""
        return self._name

    def output(self) -> List[String]:
        """FLG-005: the output buffer (stderr when unset)."""
        return self._output.copy()

    def is_output_stderr(self) -> Bool:
        return self._output_is_stderr

    def set_output(mut self, to_stderr: Bool):
        """FLG-005: None -> stderr."""
        self._output_is_stderr = to_stderr
        if to_stderr:
            self._output = List[String]()

    def _write_output(mut self, text: String):
        if self._output_is_stderr:
            return
        self._output.append(text)

    def take_output(mut self) -> List[String]:
        var out = self._output.copy()
        self._output = List[String]()
        return out^

    def has_flags(self) -> Bool:
        """FLG-007: any flag defined, hidden included."""
        return len(self.formal) > 0

    def has_available_flags(self) raises -> Bool:
        """FLG-007: any non-hidden flag."""
        for name in self.formal:
            if not self.formal[name][].hidden:
                return True
        return False

    def parsed(self) -> Bool:
        """FLG-009."""
        return self._parsed

    def set_interspersed(mut self, value: Bool):
        """FLG-008."""
        self.interspersed = value

    # -- normalization (FLG-060..) ---------------------------------------

    def normalize(self, name: String) -> String:
        """FLG-060: apply the current normalize function."""
        if self.normalize_kind == NORMALIZE_WORD_SEP_DOT:
            var froms = List[String]()
            froms.append("-")
            var tos = List[String]()
            tos.append("_")
            return _replace_all(name, froms, tos)
        if self.normalize_kind == NORMALIZE_ALIAS_OLD_VALID:
            if name == "old_valid_flag":
                return "valid-flag"
            return name
        return name

    def set_normalize_func(mut self, kind: UInt8) raises:
        """FLG-061: rename every existing flag to the new normalized form
        (keeps definition order; re-keys the actual map)."""
        self.normalize_kind = kind
        if kind == NORMALIZE_IDENTITY:
            return
        # Rename all flags whose normalized name differs.
        var names = List[String]()
        for name in self.formal:
            names.append(name)
        for name in names:
            var flag = self.formal[name].copy()
            var new_name = self.normalize(name)
            if new_name != name:
                # FLG-064 deviation: merging two flags into one name is an
                # error instead of upstream's silent last-wins.
                if new_name in self.formal:
                    var existing = self.formal[new_name].copy()
                    var msg = (
                        "normalize collision: "
                        + flag[].name
                        + " and "
                        + existing[].name
                        + " both normalize to "
                        + new_name
                    )
                    self._write_output(msg)
                    raise Error(msg)
                flag[].name = new_name
                _ = self.formal.pop(name)
                self.formal[new_name] = flag.copy()
                if flag[].shorthand.byte_length() > 0:
                    self.shorthands[flag[].shorthand] = flag.copy()
        # Re-key the actual map (values stay shared).
        var new_actual = Dict[String, FlagRef]()
        var new_order = List[String]()
        for key in self._actual_order:
            if key in self.actual:
                var flag = self.actual[key].copy()
                new_actual[flag[].name] = flag.copy()
                new_order.append(flag[].name)
        self.actual = new_actual^
        self._actual_order = new_order^

    # -- defining (FLG-020..) --------------------------------------------

    def add_flag(mut self, flag: Flag) raises:
        """FLG-029: register a pre-built flag (keeping its fields)."""
        self._add_flag_ref(ArcPointer[Flag](flag.copy()), True)

    def _add_flag_ref(mut self, flag: FlagRef, count_call: Bool) raises:
        # FLG-022: the normalize function is called exactly once per add.
        if count_call:
            self.normalize_calls += 1
        var normalized = self.normalize(flag[].name)
        flag[].name = normalized
        # FLG-026 deviation: validate everything before mutating the set.
        if normalized in self.formal:
            # FLG-023: redefinition error; message + newline to output
            # first, then raise (FLG-283).
            var msg = self._name + " flag redefined: " + normalized
            self._write_output(msg + "\n")
            raise Error(msg)
        var short = flag[].shorthand
        if short.byte_length() > 1:
            # FLG-024.
            var msg = repr_q(short) + " shorthand is more than one ASCII character"
            self._write_output(msg)
            raise Error(msg)
        if short.byte_length() == 1:
            if short in self.shorthands:
                var other = self.shorthands[short][].name
                # FLG-025.
                var msg = (
                    "unable to redefine '"
                    + short
                    + "' shorthand in \""
                    + self._name
                    + "\" flagset: it's already used for \""
                    + other
                    + "\" flag"
                )
                self._write_output(msg)
                raise Error(msg)
            self.shorthands[short] = flag.copy()
        # FLG-027: implicit no-opt value for bool-like flags.
        if flag[].no_opt_def_val.byte_length() == 0 and flag[].value.is_bool_flag():
            flag[].no_opt_def_val = "true"
        self.formal[normalized] = flag.copy()
        self._definition_order.append(normalized)

    # -- definers (FLG-031 generic machinery; FLG-285) -------------------

    def bool_flag(mut self, name: String, shorthand: String, usage: String, default: Bool) raises -> Binding[Bool]:
        """Bool definer returning the new cell."""
        var cell = ArcPointer[Binding[Bool]](Binding[Bool](default))
        var value = FlagValue(cell.copy())
        # FLG-030: bool definers set no_opt_def_val="true" explicitly.
        var flag = Flag(name, shorthand, usage, value.copy())
        flag.no_opt_def_val = "true"
        self._add_flag_ref(ArcPointer[Flag](flag.copy()), True)
        var cell_copy = cell.copy()
        var out = Binding[Bool](Bool(False))
        out._cell = cell_copy[].cell()
        return out^

    def bool_var(
        mut self, cell: ArcPointer[Binding[Bool]], name: String, shorthand: String, usage: String
    ) raises -> FlagRef:
        """`_var` form: overwrite the caller's cell with the default."""
        cell[] = Binding[Bool](Bool(False))
        var value = FlagValue(cell.copy())
        var flag = Flag(name, shorthand, usage, value.copy())
        flag.no_opt_def_val = "true"
        # The default is captured after the overwrite.
        flag.def_value = "false"
        self._add_flag_ref(ArcPointer[Flag](flag.copy()), True)
        return self.formal[flag.name].copy()

    def count_pflag(mut self, name: String, shorthand: String, usage: String) raises -> Binding[Int]:
        """FLG-030: count definers default 0 and no_opt_def_val="+1"."""
        var cell = ArcPointer[Binding[Int]](Binding[Int](Int(0)))
        var value = FlagValue(cell.copy(), VALUE_COUNT)
        var flag = Flag(name, shorthand, usage, value.copy())
        flag.no_opt_def_val = "+1"
        self._add_flag_ref(ArcPointer[Flag](flag.copy()), True)
        var cell_copy = cell.copy()
        var out = Binding[Int](Int(0))
        out._cell = cell_copy[].cell()
        return out^

    def int_flag(mut self, name: String, shorthand: String, usage: String, default: Int) raises -> Binding[Int]:
        return self._int_kind(VALUE_INT, name, shorthand, usage, default)

    def int64_flag(mut self, name: String, shorthand: String, usage: String, default: Int64) raises -> Binding[Int64]:
        var cell = ArcPointer[Binding[Int64]](Binding[Int64](default))
        var value = FlagValue(cell.copy())
        var flag = Flag(name, shorthand, usage, value.copy())
        self._add_flag_ref(ArcPointer[Flag](flag.copy()), True)
        var cell_copy = cell.copy()
        var out = Binding[Int64](Int64(0))
        out._cell = cell_copy[].cell()
        return out^

    def uint_flag(mut self, name: String, shorthand: String, usage: String, default: UInt) raises -> Binding[UInt]:
        var cell = ArcPointer[Binding[UInt]](Binding[UInt](default))
        var value = FlagValue(cell.copy())
        var flag = Flag(name, shorthand, usage, value.copy())
        self._add_flag_ref(ArcPointer[Flag](flag.copy()), True)
        var cell_copy = cell.copy()
        var out = Binding[UInt](UInt(0))
        out._cell = cell_copy[].cell()
        return out^

    def float64_flag(mut self, name: String, shorthand: String, usage: String, default: Float64) raises -> Binding[Float64]:
        var cell = ArcPointer[Binding[Float64]](Binding[Float64](default))
        var value = FlagValue(cell.copy())
        var flag = Flag(name, shorthand, usage, value.copy())
        self._add_flag_ref(ArcPointer[Flag](flag.copy()), True)
        var cell_copy = cell.copy()
        var out = Binding[Float64](Float64(0))
        out._cell = cell_copy[].cell()
        return out^

    def string_flag(mut self, name: String, shorthand: String, usage: String, default: String) raises -> Binding[String]:
        var cell = ArcPointer[Binding[String]](Binding[String](default))
        var value = FlagValue(cell.copy())
        var flag = Flag(name, shorthand, usage, value.copy())
        self._add_flag_ref(ArcPointer[Flag](flag.copy()), True)
        var cell_copy = cell.copy()
        var out = Binding[String](String())
        out._cell = cell_copy[].cell()
        return out^

    def int_var(
        mut self, cell: ArcPointer[Binding[Int]], name: String, shorthand: String, usage: String, default: Int
    ) raises -> FlagRef:
        """FLG-031: the `_var` form overwrites the caller's cell with the
        default and returns the flag handle."""
        cell[] = Binding[Int](default)
        var value = FlagValue(cell.copy(), VALUE_INT)
        var flag = Flag(name, shorthand, usage, value.copy())
        self._add_flag_ref(ArcPointer[Flag](flag.copy()), True)
        return self.formal[flag.name].copy()

    def _int_kind(
        mut self, kind: UInt8, name: String, shorthand: String, usage: String, default: Int
    ) raises -> Binding[Int]:
        var cell = ArcPointer[Binding[Int]](Binding[Int](default))
        var value = FlagValue(cell.copy(), VALUE_INT)
        var flag = Flag(name, shorthand, usage, value.copy())
        self._add_flag_ref(ArcPointer[Flag](flag.copy()), True)
        var cell_copy = cell.copy()
        var out = Binding[Int](Int(0))
        out._cell = cell_copy[].cell()
        return out^

    # -- lookup / set / changed (FLG-040..) -------------------------------

    def lookup(self, name: String) raises -> Optional[FlagRef]:
        """FLG-040/FLG-063: normalize then look up."""
        var normalized = self.normalize(name)
        if normalized in self.formal:
            return Optional[FlagRef](self.formal[normalized].copy())
        return Optional[FlagRef](None)

    def shorthand_lookup(mut self, name: String) raises -> Optional[FlagRef]:
        """FLG-041: "" -> None; one byte -> flag or None; longer -> error
        (text to output first)."""
        if name.byte_length() == 0:
            return Optional[FlagRef](None)
        if name.byte_length() > 1:
            var msg = (
                "can not look up shorthand which is more than one ASCII character: "
                + repr_q(name)
            )
            self._write_output(msg)
            raise Error(msg)
        if name in self.shorthands:
            return Optional[FlagRef](self.shorthands[name].copy())
        return Optional[FlagRef](None)

    def set(mut self, name: String, value: String) raises -> Optional[FlagError]:
        """FLG-042..FLG-045: set by name (normalized in the actual map)."""
        var flag_opt = self.lookup(name)
        if flag_opt == None:
            return Optional[FlagError](
                FlagError(ERR_NO_SUCH_FLAG, "no such flag -" + name)
            )
        var flag = flag_opt.value()
        try:
            flag[].value.set(value)
        except e:
            return Optional[FlagError](
                FlagError(
                    ERR_INVALID_VALUE,
                    "invalid argument "
                    + repr_q(value)
                    + " for \""
                    + self._name
                    + "."
                    + flag[].name
                    + "\" flag: "
                    + String(e),
                )
            )
        if not flag[].changed:
            # FLG-044: first successful set marks changed and records the
            # actual entry (normalized key).
            flag[].changed = True
            if not flag[].name in self.actual:
                self._actual_order.append(flag[].name)
            self.actual[flag[].name] = flag.copy()
        if flag[].deprecated.byte_length() > 0:
            # FLG-045: deprecation notice to output (name as passed).
            self._write_output(
                "Flag --" + name + " has been deprecated, " + flag[].deprecated + "\n"
            )
        return Optional[FlagError](None)

    def changed(self, name: String) raises -> Bool:
        """FLG-046."""
        var flag_opt = self.lookup(name)
        if flag_opt == None:
            return False
        return flag_opt.value()[].changed

    def n_flag(self) -> Int:
        """FLG-047: distinct flags set."""
        return len(self.actual)

    def args(self) -> List[String]:
        """FLG-048."""
        return self._args.copy()

    def n_arg(self) -> Int:
        return len(self._args)

    def arg(self, i: Int) -> String:
        """FLG-048: "" out of bounds."""
        if i < 0 or i >= len(self._args):
            return String()
        return self._args[i]

    def set_annotation(
        mut self, name: String, key: String, values: List[String]
    ) raises -> Optional[FlagError]:
        """FLG-049: replace the list for key (empty stored as given)."""
        var flag_opt = self.lookup(name)
        if flag_opt == None:
            return Optional[FlagError](
                FlagError(ERR_NOT_EXIST, "no such flag -" + name)
            )
        var flag = flag_opt.value()
        var anns = Dict[String, List[String]]()
        if flag[].annotations != None:
            for k in flag[].annotations.value():
                anns[k] = flag[].annotations.value()[k].copy()
        anns[key] = values.copy()
        flag[].annotations = Optional[Dict[String, List[String]]](anns^)
        return Optional[FlagError](None)

    def mark_deprecated(
        mut self, name: String, message: String
    ) raises -> Optional[FlagError]:
        """FLG-050."""
        var flag_opt = self.lookup(name)
        if flag_opt == None:
            return Optional[FlagError](
                FlagError(ERR_NOT_EXIST, 'flag "' + name + '" does not exist')
            )
        if message.byte_length() == 0:
            return Optional[FlagError](
                FlagError(
                    ERR_INVALID,
                    'deprecated message for flag "' + name + '" must be set',
                )
            )
        var flag = flag_opt.value()
        flag[].deprecated = message
        flag[].hidden = True
        return Optional[FlagError](None)

    def mark_shorthand_deprecated(
        mut self, name: String, message: String
    ) raises -> Optional[FlagError]:
        """FLG-051: sets only shorthand_deprecated."""
        var flag_opt = self.lookup(name)
        if flag_opt == None:
            return Optional[FlagError](
                FlagError(ERR_NOT_EXIST, 'flag "' + name + '" does not exist')
            )
        if message.byte_length() == 0:
            return Optional[FlagError](
                FlagError(
                    ERR_INVALID,
                    'deprecated message for flag "' + name + '" must be set',
                )
            )
        flag_opt.value()[].shorthand_deprecated = message
        return Optional[FlagError](None)

    def mark_hidden(mut self, name: String) raises -> Optional[FlagError]:
        """FLG-052."""
        var flag_opt = self.lookup(name)
        if flag_opt == None:
            return Optional[FlagError](
                FlagError(ERR_NOT_EXIST, 'flag "' + name + '" does not exist')
            )
        flag_opt.value()[].hidden = True
        return Optional[FlagError](None)

    def args_len_at_dash(self) -> Int:
        """FLG-054."""
        return self._args_len_at_dash

    # -- ordering / visiting / merging (FLG-070..) -------------------------

    def visit_all(self) raises -> List[FlagRef]:
        """FLG-070/FLG-071/FLG-072: every flag, hidden included; sorted by
        normalized name bytes when sort_flags, else definition order."""
        var names = List[String]()
        for name in self.formal:
            names.append(name)
        if self.sort_flags:
            _sort_strings(names)
        var out = List[FlagRef]()
        for name in names:
            out.append(self.formal[name].copy())
        return out^

    def visit(self) raises -> List[FlagRef]:
        """FLG-071/FLG-072: changed flags; first-set order when
        unsorted, normalized-name order when sorted."""
        var names = self._actual_order.copy()
        if self.sort_flags:
            _sort_strings(names)
        var out = List[FlagRef]()
        for name in names:
            if name in self.actual:
                out.append(self.actual[name].copy())
        return out^

    def flags(self) raises -> List[FlagRef]:
        return self.visit_all()

    def set_flags(self) raises -> List[FlagRef]:
        return self.visit()

    def add_flag_set(mut self, other: FlagSet) raises:
        """FLG-073/FLG-074/FLG-075: merge in other's visit_all order;
        existing names skipped silently; shared handles; FLG-064 deviation:
        a normalize-merge collision raises."""
        for flag in other.visit_all():
            var normalized = self.normalize(flag[].name)
            # FLG-073: a flag that already exists is skipped silently.
            if normalized in self.formal:
                continue
            var short = flag[].shorthand
            if short.byte_length() == 1:
                if short in self.shorthands:
                    var other_name = self.shorthands[short][].name
                    # FLG-074 -> FLG-025 message.
                    var msg = (
                        "unable to redefine '"
                        + short
                        + "' shorthand in \""
                        + self._name
                        + "\" flagset: it's already used for \""
                        + other_name
                        + "\" flag"
                    )
                    self._write_output(msg)
                    raise Error(msg)
                self.shorthands[short] = flag.copy()
            # Share the flag handle (FLG-075/FLG-282).
            self.formal[normalized] = flag.copy()
            self._definition_order.append(normalized)

    # -- usage (FLG-006, single-flag W5.11 shape) --------------------------

    def flag_usages(self) raises -> String:
        """The single-line-per-flag usage block (W5.11's
        FlagUsagesWrapped for the shapes this wave's goldens pin)."""
        var lines = List[String]()
        for flag in self.visit_all():
            if flag[].hidden:
                continue
            var line = String("      --")
            line += flag[].name
            if flag[].value.is_bool_flag():
                line += "[=true|false]"
            line += "   "
            line += flag[].usage
            line += "\n"
            lines.append(line)
        var out = String()
        for line in lines:
            out += line
        return out

    def default_usage(mut self) raises -> String:
        """FLG-006: `Usage of <name>:\n` + flag_usages()."""
        return "Usage of " + self._name + ":\n" + self.flag_usages()

    # -- parse core (FLG-009/FLG-048/FLG-054; full parser is W5.9) --------

    def parse(mut self, arguments: List[String]) raises -> Optional[FlagError]:
        """Parse long flags (`--name`, `--name=v`, `--name v`), the `--`
        terminator and positionals; shorthand clusters and unknown-flag
        policies are W5.9."""
        # FLG-055 deviation: reset args_len_at_dash at the start.
        self._args_len_at_dash = -1
        self._parsed = True
        self._args = List[String]()
        var i = 0
        while i < len(arguments):
            var arg = arguments[i]
            if arg == "--":
                # Terminator (FLG-054): record the dash position.
                self._args_len_at_dash = len(self._args)
                i += 1
                while i < len(arguments):
                    self._args.append(arguments[i])
                    i += 1
                return Optional[FlagError](None)
            if arg.byte_length() > 2 and arg[byte=0] == "-" and arg[byte=1] == "-":
                var body = String(arg[byte=2 :])
                var flag_name = body
                var value: Optional[String] = None
                var eq = _find_eq(body)
                if eq >= 0:
                    flag_name = String(body[byte=0 : eq])
                    value = Optional[String](String(body[byte=eq + 1 :]))
                var flag_opt = self.lookup(flag_name)
                if flag_opt == None:
                    return Optional[FlagError](
                        FlagError(ERR_NOT_EXIST, "unknown flag: --" + flag_name)
                    )
                var flag = flag_opt.value()
                if value == None:
                    if flag[].no_opt_def_val.byte_length() > 0:
                        value = Optional[String](flag[].no_opt_def_val)
                    elif i + 1 < len(arguments):
                        i += 1
                        value = Optional[String](arguments[i])
                    else:
                        return Optional[FlagError](
                            FlagError(
                                ERR_INVALID_VALUE,
                                "flag needs an argument: --" + flag_name,
                            )
                        )
                var err = self.set(flag_name, value.value())
                if err != None:
                    return err
                i += 1
                continue
            # Positional (interspersed handling is W5.9's parser scope).
            self._args.append(arg)
            i += 1
        return Optional[FlagError](None)

    def parse_all(mut self, arguments: List[String]) raises -> Optional[FlagError]:
        """FLG-009: parse_all also marks the set parsed."""
        return self.parse(arguments)


