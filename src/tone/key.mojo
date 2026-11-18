"""tui.tone.key: the CharmTone Key type (task W2.1, spec 07-tone.md).

Upstream: charm.land/tone@cebf5ba72409dd71f8507d5808a92047e591e099
(charmtone.go), read for behaviour only; no upstream code is copied.
Companion spec: 01-style.md defines the Color type tone plugs into — that
wiring (TONE-050..TONE-053) is task W2.10, once the style layer exists;
tone itself stays dependency-free, like upstream.

Settled open questions (spec 07 §6):

- Q1 (invalid keys): Go panics in RGBA()/Hex() with "invalid color key N"
  and returns "" from String(). Here invalid values construct fine (the
  goldens exercise Key(-1) and Key(1000)), `hex` and `rgba16` raise
  `Error("invalid color key N")` — the exact Go panic text, recorded in
  tests/goldens/tone/invalid.json — while `name` returns "" (TONE-010) and
  every predicate returns False (TONE-036), neither raising.
- Q2 (Key -> style.Color): resolved by W2.10 as concrete overloads in
  tui.style.color (which imports this module for Key) rather than a
  ColorLike trait implemented here — cross-module trait dispatch through
  a generic function crashes at runtime in Mojo 1.2 (W0.2 spike). This
  module therefore still imports nothing from tui.style; see
  docs/decisions/w2-10-tone-style.md.
- Q4 (#RGB shorthand): rejected, matching upstream (TONE-041).
- The spec sketch proposed a UInt8 payload; Key stores Int so the golden
  invalid cases -1 and 1000 are representable.

Mojo 1.2 notes: `alias` is `comptime`, `fn` is `def`, there is no
Stringable trait — printing goes through Writable.write_to, which emits
the canonical name (Go's fmt.Stringer), and `name` is the programmatic
accessor.
"""

from std.collections import List
from std.io import Writer

from tui.tone.tables import _name, _rgb

# Palette extent (TONE-001): 79 keys, numeric values 0..78.
comptime NUM_KEYS = 79
comptime LAST_KEY = 78

# Listing orders (upstream charmtone.go, TONE-021..TONE-025). Numeric
# references: 72 Tahini, 73 Tandoor, 74 Bisque, 0 Cumin .. 47 Zest,
# 49 Pepper .. 60 Soda, 27 Jelly, 61 Darple, 28 Charple, 62 Larple,
# 29 Hazy, 65 Spinach, 64 Gator, 63 Pickle, 43 Julep, 75 Mojito, 76 Dew,
# 68 Toast, 67 Steak, 66 Pom, 10 Cherry, 77 Guava, 78 Sakura.
# (Charples/Additions/Deletions spell their members out in the functions
# below: comptime List[Int] values cannot be materialized at runtime.)


struct Key(Equatable, ImplicitlyCopyable, Movable, Writable):
    """A CharmTone palette key (Go `tone.Key`; spec 07 §2).

    The 79 constants (Cumin .. Sakura, plus deprecated Charcoal/Ash) live
    in tui.tone.constants, generated from the palette golden. Numeric
    values are upstream's iota and append-only (TONE-001, TONE-004).
    """

    var value: Int

    def __init__(out self, value: Int):
        self.value = value

    def __eq__(self, other: Key) -> Bool:
        return self.value == other.value

    def is_valid(self) -> Bool:
        """True for the 79 defined keys, 0..78 (TONE-001)."""
        return self.value >= 0 and self.value <= LAST_KEY

    def name(self) -> String:
        """Canonical name; "" for invalid keys, no raise (TONE-003, TONE-010)."""
        return _name(self.value)

    def write_to[W: Writer](self, mut w: W):
        """Prints the canonical name (Go fmt.Stringer; TONE-003)."""
        w.write(self.name())

    def hex(self) raises -> String:
        """Uppercase "#RRGGBB" (TONE-011); raises on invalid keys."""
        if not self.is_valid():
            raise Error("invalid color key " + String(self.value))
        return _hex_str(self.value)

    def rgb(self) raises -> Tuple[UInt8, UInt8, UInt8]:
        """sRGB channels, alpha always 0xFF upstream (TONE-002); raises on invalid."""
        if not self.is_valid():
            raise Error("invalid color key " + String(self.value))
        var c = _rgb(self.value)
        return (
            UInt8((c >> 16) & 0xFF),
            UInt8((c >> 8) & 0xFF),
            UInt8(c & 0xFF),
        )

    def rgba16(self) raises -> Tuple[UInt32, UInt32, UInt32, UInt32]:
        """Go color.Color semantics (TONE-012): each 8-bit channel widened
        to c * 0x101 (0xFF -> 0xFFFF), alpha 0xFFFF; raises on invalid keys.
        """
        if not self.is_valid():
            raise Error("invalid color key " + String(self.value))
        var c = _rgb(self.value)
        var r = UInt32((c >> 16) & 0xFF)
        var g = UInt32((c >> 8) & 0xFF)
        var b = UInt32(c & 0xFF)
        return (r * 0x101, g * 0x101, b * 0x101, 0xFFFF)

    # ---- predicates (TONE-030..TONE-036) ---------------------------------

    def is_spectrum(self) -> Bool:
        """Cumin..Zest plus Tahini..Bisque; Butter excluded (TONE-030)."""
        var i = self.value
        return (i >= 0 and i <= 47) or (i >= 72 and i <= 74)

    def is_neutral(self) -> Bool:
        """Pepper..Soda, numeric 49..60 (TONE-031)."""
        var i = self.value
        return i >= 49 and i <= 60

    def is_charple(self) -> Bool:
        """Member of the Charple ramp (TONE-032): Jelly, Darple, Charple,
        Larple, Hazy."""
        var i = self.value
        return i == 27 or i == 61 or i == 28 or i == 62 or i == 29

    def is_addition(self) -> Bool:
        """Member of Additions (TONE-032): Spinach, Gator, Pickle, Julep,
        Mojito, Dew."""
        var i = self.value
        return i == 65 or i == 64 or i == 63 or i == 43 or i == 75 or i == 76

    def is_deletion(self) -> Bool:
        """Member of Deletions (TONE-032): Toast, Steak, Pom, Cherry, Guava,
        Sakura."""
        var i = self.value
        return i == 68 or i == 67 or i == 66 or i == 10 or i == 77 or i == 78

    def is_primary(self) -> Bool:
        """Core palette (TONE-033): Charple, Dolly, Julep, Zest, Hazy, Blush,
        Bok, Butter."""
        var i = self.value
        return (
            i == 28
            or i == 16
            or i == 43
            or i == 47
            or i == 29
            or i == 17
            or i == 44
            or i == 48
        )

    def is_secondary(self) -> Bool:
        """Secondary palette (TONE-034): Uni, Coral, Tuna, Pinxy, Violet,
        Malibu, Turtle, Ice, Minty."""
        var i = self.value
        return (
            i == 5
            or i == 7
            or i == 11
            or i == 70
            or i == 22
            or i == 37
            or i == 40
            or i == 69
            or i == 71
        )

    def is_tertiary(self) -> Bool:
        """Deprecated: equals is_secondary (TONE-035)."""
        return self.is_secondary()


def _nibble(d: Int) -> String:
    """One uppercase hex digit (TONE-011: %02X per channel)."""
    if d < 10:
        return String(d)
    if d == 10:
        return "A"
    if d == 11:
        return "B"
    if d == 12:
        return "C"
    if d == 13:
        return "D"
    if d == 14:
        return "E"
    return "F"


def _hex_str(i: Int) -> String:
    """Uppercase "#RRGGBB" for valid key i; caller rejects invalid keys."""
    var c = _rgb(i)
    var r = Int((c >> 16) & 0xFF)
    var g = Int((c >> 8) & 0xFF)
    var b = Int(c & 0xFF)
    var s = String("#")
    s += _nibble(r >> 4)
    s += _nibble(r & 0xF)
    s += _nibble(g >> 4)
    s += _nibble(g & 0xF)
    s += _nibble(b >> 4)
    s += _nibble(b & 0xF)
    return s


def keys() -> List[Key]:
    """All 79 keys in numeric order 0..78, a new list each call (TONE-020)."""
    var out = List[Key]()
    for i in range(NUM_KEYS):
        out.append(Key(i))
    return out^


def spectrum() -> List[Key]:
    """Tahini, Tandoor, Bisque, then Cumin..Zest (TONE-021)."""
    var out = List[Key]()
    out.append(Key(72))  # Tahini
    out.append(Key(73))  # Tandoor
    out.append(Key(74))  # Bisque
    for i in range(48):  # Cumin..Zest
        out.append(Key(i))
    return out^


def neutrals() -> List[Key]:
    """Pepper..Soda, dark to light (TONE-022)."""
    var out = List[Key]()
    for i in range(49, 61):
        out.append(Key(i))
    return out^


def charples() -> List[Key]:
    """The Charple ramp, dark to light (TONE-023)."""
    var out = List[Key]()
    out.append(Key(27))  # Jelly
    out.append(Key(61))  # Darple
    out.append(Key(28))  # Charple
    out.append(Key(62))  # Larple
    out.append(Key(29))  # Hazy
    return out^


def additions() -> List[Key]:
    """Diff-addition colors, dark to brightest, then lighter tints (TONE-024)."""
    var out = List[Key]()
    out.append(Key(65))  # Spinach
    out.append(Key(64))  # Gator
    out.append(Key(63))  # Pickle
    out.append(Key(43))  # Julep
    out.append(Key(75))  # Mojito
    out.append(Key(76))  # Dew
    return out^


def deletions() -> List[Key]:
    """Diff-deletion colors, dark to brightest, then lighter tints (TONE-025)."""
    var out = List[Key]()
    out.append(Key(68))  # Toast
    out.append(Key(67))  # Steak
    out.append(Key(66))  # Pom
    out.append(Key(10))  # Cherry
    out.append(Key(77))  # Guava
    out.append(Key(78))  # Sakura
    return out^


def name_from_hex(hex: String) -> String:
    """Canonical name for "#rrggbb" (any letter case), "" otherwise
    (TONE-040..TONE-045): requires a leading # and exactly 6 bytes after
    it; never raises.
    """
    if hex.byte_length() != 7:
        return ""
    if not (hex[byte=0] == "#"):
        return ""
    var target = hex.upper()
    for i in range(NUM_KEYS):
        if _hex_str(i) == target:
            return _name(i)
    return ""
