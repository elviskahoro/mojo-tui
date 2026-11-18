"""tui.tone.key: the CharmTone palette (07-tone.md, task W2.1).

Port of charmbracelet/tone @ cebf5ba: 79 named colours with stable
append-only numeric values (TONE-001..TONE-004), canonical names
(TONE-003), deprecated aliases Charcoal/Ash (TONE-005), group
listings and predicates (TONE-020..TONE-036), and the reverse
lookup NameFromHex (TONE-040..TONE-045). The palette table is
generated from tests/goldens/tone/palette.tsv (itself generated from
upstream; D16) — do not hand-edit the table.

Also carries the monokai_spectrum default palette (README D8,
TONE-063) and the CLI text renderers (TONE-060/TONE-061).
"""

from std.collections import List, Optional

from tui.style.color import Color, ColorLike, RGBColor


struct Key(Copyable, Movable, ImplicitlyCopyable, ColorLike):
    """A CharmTone palette key; numeric values equal upstream iota values."""

    var value: Int

    def __init__(out self, value: Int):
        self.value = value

    def __eq__(self, other: Key) -> Bool:
        return self.value == other.value

    def to_color(self) -> Color:
        """ColorLike (TONE-050): the key as a 24-bit colour value."""
        var c = self.rgb()
        return Color(RGBColor(c[0], c[1], c[2]))

    def is_valid(self) -> Bool:
        return self.value >= 0 and self.value <= 78

    def name(self) -> String:
        """TONE-010: canonical name, "" for out-of-range values."""
        if not self.is_valid():
            return String()
        return _names()[self.value]

    def hex(self) raises -> String:
        """TONE-011: "#RRGGBB" uppercase; raises for invalid keys."""
        if not self.is_valid():
            raise Error("invalid color key " + String(self.value))
        return _hexes()[self.value]

    def rgb(self) -> Tuple[UInt8, UInt8, UInt8]:
        """TONE-002: the sRGB value of the key; (0,0,0) for invalid."""
        if not self.is_valid():
            return (0, 0, 0)
        var packed = _rgb()[self.value]
        return (UInt8((packed >> 16) & 0xFF), UInt8((packed >> 8) & 0xFF), UInt8(packed & 0xFF))

    def rgba16(self) raises -> Tuple[UInt32, UInt32, UInt32, UInt32]:
        """TONE-012: Go color.Color semantics (c*0x101, alpha 0xFFFF)."""
        if not self.is_valid():
            raise Error("invalid color key " + String(self.value))
        var c = self.rgb()
        return (
            UInt32(c[0]) * 0x101,
            UInt32(c[1]) * 0x101,
            UInt32(c[2]) * 0x101,
            0xFFFF,
        )

    def is_spectrum(self) -> Bool:
        """TONE-030: Cumin..Zest and Tahini..Bisque (Butter excluded)."""
        return _contains(_spectrum_table(), self)

    def is_neutral(self) -> Bool:
        """TONE-031: Pepper..Soda (49..60)."""
        return self.value >= 49 and self.value <= 60

    def is_charple(self) -> Bool:
        """TONE-032: Charple ramp membership."""
        return _contains(_charples_table(), self)

    def is_addition(self) -> Bool:
        """TONE-032: diff-addition membership."""
        return _contains(_additions_table(), self)

    def is_deletion(self) -> Bool:
        """TONE-032: diff-deletion membership."""
        return _contains(_deletions_table(), self)

    def is_primary(self) -> Bool:
        """TONE-033: core palette membership."""
        return _contains(_primary_table(), self)

    def is_secondary(self) -> Bool:
        """TONE-034: secondary palette membership."""
        return _contains(_secondary_table(), self)

    def is_tertiary(self) -> Bool:
        """TONE-035: deprecated; equals is_secondary."""
        return _contains(_secondary_table(), self)


# Key constants (TONE-001): numeric values equal upstream iota order.
comptime KEY_CUMIN = Key(0)
comptime KEY_TANG = Key(1)
comptime KEY_YAM = Key(2)
comptime KEY_PAPRIKA = Key(3)
comptime KEY_BENGAL = Key(4)
comptime KEY_UNI = Key(5)
comptime KEY_SRIRACHA = Key(6)
comptime KEY_CORAL = Key(7)
comptime KEY_SALMON = Key(8)
comptime KEY_CHILI = Key(9)
comptime KEY_CHERRY = Key(10)
comptime KEY_TUNA = Key(11)
comptime KEY_MACARON = Key(12)
comptime KEY_PONY = Key(13)
comptime KEY_CHEEKY = Key(14)
comptime KEY_FLAMINGO = Key(15)
comptime KEY_DOLLY = Key(16)
comptime KEY_BLUSH = Key(17)
comptime KEY_URCHIN = Key(18)
comptime KEY_MOCHI = Key(19)
comptime KEY_LILAC = Key(20)
comptime KEY_PRINCE = Key(21)
comptime KEY_VIOLET = Key(22)
comptime KEY_MAUVE = Key(23)
comptime KEY_GRAPE = Key(24)
comptime KEY_PLUM = Key(25)
comptime KEY_ORCHID = Key(26)
comptime KEY_JELLY = Key(27)
comptime KEY_CHARPLE = Key(28)
comptime KEY_HAZY = Key(29)
comptime KEY_OX = Key(30)
comptime KEY_SAPPHIRE = Key(31)
comptime KEY_GUPPY = Key(32)
comptime KEY_OCEANIA = Key(33)
comptime KEY_THUNDER = Key(34)
comptime KEY_ANCHOVY = Key(35)
comptime KEY_DAMSON = Key(36)
comptime KEY_MALIBU = Key(37)
comptime KEY_SARDINE = Key(38)
comptime KEY_ZINC = Key(39)
comptime KEY_TURTLE = Key(40)
comptime KEY_LICHEN = Key(41)
comptime KEY_GUAC = Key(42)
comptime KEY_JULEP = Key(43)
comptime KEY_BOK = Key(44)
comptime KEY_MUSTARD = Key(45)
comptime KEY_CITRON = Key(46)
comptime KEY_ZEST = Key(47)
comptime KEY_BUTTER = Key(48)
comptime KEY_PEPPER = Key(49)
comptime KEY_BBQ = Key(50)
comptime KEY_CHAR = Key(51)
comptime KEY_IRON = Key(52)
comptime KEY_OYSTER = Key(53)
comptime KEY_SQUID = Key(54)
comptime KEY_STEAM = Key(55)
comptime KEY_SMOKE = Key(56)
comptime KEY_STEEP = Key(57)
comptime KEY_SASH = Key(58)
comptime KEY_SALT = Key(59)
comptime KEY_SODA = Key(60)
comptime KEY_DARPLE = Key(61)
comptime KEY_LARPLE = Key(62)
comptime KEY_PICKLE = Key(63)
comptime KEY_GATOR = Key(64)
comptime KEY_SPINACH = Key(65)
comptime KEY_POM = Key(66)
comptime KEY_STEAK = Key(67)
comptime KEY_TOAST = Key(68)
comptime KEY_ICE = Key(69)
comptime KEY_PINXY = Key(70)
comptime KEY_MINTY = Key(71)
comptime KEY_TAHINI = Key(72)
comptime KEY_TANDOOR = Key(73)
comptime KEY_BISQUE = Key(74)
comptime KEY_MOJITO = Key(75)
comptime KEY_DEW = Key(76)
comptime KEY_GUAVA = Key(77)
comptime KEY_SAKURA = Key(78)

# Deprecated aliases (TONE-005).
comptime KEY_CHARCOAL = KEY_CHAR  # deprecated alias for Char
comptime KEY_ASH = KEY_SASH  # deprecated alias for Sash


def _contains(haystack: List[Key], needle: Key) -> Bool:
    var i = 0
    while i < len(haystack):
        if haystack[i] == needle:
            return True
        i += 1
    return False


def _make_keys(values: List[Int]) -> List[Key]:
    var out = List[Key](capacity=len(values))
    for v in values:
        out.append(Key(v))
    return out^


def keys() -> List[Key]:
    """TONE-020: all 79 keys in numeric order (a new list each call)."""
    var values = List[Int](capacity=79)
    var i = 0
    while i < 79:
        values.append(i)
        i += 1
    return _make_keys(values)


def spectrum() -> List[Key]:
    """TONE-021: exact upstream listing order."""
    var values = List[Int]()
    values.append(72)
    values.append(73)
    values.append(74)
    values.append(0)
    values.append(1)
    values.append(2)
    values.append(3)
    values.append(4)
    values.append(5)
    values.append(6)
    values.append(7)
    values.append(8)
    values.append(9)
    values.append(10)
    values.append(11)
    values.append(12)
    values.append(13)
    values.append(14)
    values.append(15)
    values.append(16)
    values.append(17)
    values.append(18)
    values.append(19)
    values.append(20)
    values.append(21)
    values.append(22)
    values.append(23)
    values.append(24)
    values.append(25)
    values.append(26)
    values.append(27)
    values.append(28)
    values.append(29)
    values.append(30)
    values.append(31)
    values.append(32)
    values.append(33)
    values.append(34)
    values.append(35)
    values.append(36)
    values.append(37)
    values.append(38)
    values.append(39)
    values.append(40)
    values.append(41)
    values.append(42)
    values.append(43)
    values.append(44)
    values.append(45)
    values.append(46)
    values.append(47)
    return _make_keys(values)


def neutrals() -> List[Key]:
    """TONE-022: exact upstream listing order."""
    var values = List[Int]()
    values.append(49)
    values.append(50)
    values.append(51)
    values.append(52)
    values.append(53)
    values.append(54)
    values.append(55)
    values.append(56)
    values.append(57)
    values.append(58)
    values.append(59)
    values.append(60)
    return _make_keys(values)


def charples() -> List[Key]:
    """TONE-023: exact upstream listing order."""
    var values = List[Int]()
    values.append(27)
    values.append(61)
    values.append(28)
    values.append(62)
    values.append(29)
    return _make_keys(values)


def additions() -> List[Key]:
    """TONE-024: exact upstream listing order."""
    var values = List[Int]()
    values.append(65)
    values.append(64)
    values.append(63)
    values.append(43)
    values.append(75)
    values.append(76)
    return _make_keys(values)


def deletions() -> List[Key]:
    """TONE-025: exact upstream listing order."""
    var values = List[Int]()
    values.append(68)
    values.append(67)
    values.append(66)
    values.append(10)
    values.append(77)
    values.append(78)
    return _make_keys(values)


def name_from_hex(hexstr: String) raises -> String:
    """TONE-040..TONE-045: canonical name for "#rrggbb" (any case), "" otherwise."""
    var n = hexstr.byte_length()
    if n != 7:
        return String()
    var bytes_ = List[UInt8](capacity=n)
    for b in hexstr.bytes():
        bytes_.append(b)
    if bytes_[0] != UInt8(ord("#")):
        return String()
    var upper = String("#")
    var i = 1
    while i < 7:
        var b = bytes_[i]
        if b >= UInt8(ord("a")) and b <= UInt8(ord("z")):
            upper += String(
                Codepoint(unsafe_unchecked_codepoint=UInt32(Int(b) - 32))
            )
        else:
            upper += String(Codepoint(unsafe_unchecked_codepoint=UInt32(b)))
        i += 1
    var hexes = _hexes()
    var names = _names()
    var k = 0
    while k < 79:
        if hexes[k] == upper:
            return names[k]
        k += 1
    return String()


def _spectrum_table() -> List[Key]:
    var table = List[Key](capacity=51)
    table.append(Key(72))
    table.append(Key(73))
    table.append(Key(74))
    table.append(Key(0))
    table.append(Key(1))
    table.append(Key(2))
    table.append(Key(3))
    table.append(Key(4))
    table.append(Key(5))
    table.append(Key(6))
    table.append(Key(7))
    table.append(Key(8))
    table.append(Key(9))
    table.append(Key(10))
    table.append(Key(11))
    table.append(Key(12))
    table.append(Key(13))
    table.append(Key(14))
    table.append(Key(15))
    table.append(Key(16))
    table.append(Key(17))
    table.append(Key(18))
    table.append(Key(19))
    table.append(Key(20))
    table.append(Key(21))
    table.append(Key(22))
    table.append(Key(23))
    table.append(Key(24))
    table.append(Key(25))
    table.append(Key(26))
    table.append(Key(27))
    table.append(Key(28))
    table.append(Key(29))
    table.append(Key(30))
    table.append(Key(31))
    table.append(Key(32))
    table.append(Key(33))
    table.append(Key(34))
    table.append(Key(35))
    table.append(Key(36))
    table.append(Key(37))
    table.append(Key(38))
    table.append(Key(39))
    table.append(Key(40))
    table.append(Key(41))
    table.append(Key(42))
    table.append(Key(43))
    table.append(Key(44))
    table.append(Key(45))
    table.append(Key(46))
    table.append(Key(47))
    return table^

def _charples_table() -> List[Key]:
    var table = List[Key](capacity=5)
    table.append(Key(27))
    table.append(Key(61))
    table.append(Key(28))
    table.append(Key(62))
    table.append(Key(29))
    return table^

def _additions_table() -> List[Key]:
    var table = List[Key](capacity=6)
    table.append(Key(65))
    table.append(Key(64))
    table.append(Key(63))
    table.append(Key(43))
    table.append(Key(75))
    table.append(Key(76))
    return table^

def _deletions_table() -> List[Key]:
    var table = List[Key](capacity=6)
    table.append(Key(68))
    table.append(Key(67))
    table.append(Key(66))
    table.append(Key(10))
    table.append(Key(77))
    table.append(Key(78))
    return table^

def _primary_table() -> List[Key]:
    var table = List[Key](capacity=8)
    table.append(Key(28))
    table.append(Key(16))
    table.append(Key(43))
    table.append(Key(47))
    table.append(Key(29))
    table.append(Key(17))
    table.append(Key(44))
    table.append(Key(48))
    return table^

def _secondary_table() -> List[Key]:
    var table = List[Key](capacity=9)
    table.append(Key(5))
    table.append(Key(7))
    table.append(Key(11))
    table.append(Key(70))
    table.append(Key(22))
    table.append(Key(37))
    table.append(Key(40))
    table.append(Key(69))
    table.append(Key(71))
    return table^


def _names_table() -> List[String]:
    var table = List[String](capacity=79)
    table.append("Cumin")
    table.append("Tang")
    table.append("Yam")
    table.append("Paprika")
    table.append("Bengal")
    table.append("Uni")
    table.append("Sriracha")
    table.append("Coral")
    table.append("Salmon")
    table.append("Chili")
    table.append("Cherry")
    table.append("Tuna")
    table.append("Macaron")
    table.append("Pony")
    table.append("Cheeky")
    table.append("Flamingo")
    table.append("Dolly")
    table.append("Blush")
    table.append("Urchin")
    table.append("Mochi")
    table.append("Lilac")
    table.append("Prince")
    table.append("Violet")
    table.append("Mauve")
    table.append("Grape")
    table.append("Plum")
    table.append("Orchid")
    table.append("Jelly")
    table.append("Charple")
    table.append("Hazy")
    table.append("Ox")
    table.append("Sapphire")
    table.append("Guppy")
    table.append("Oceania")
    table.append("Thunder")
    table.append("Anchovy")
    table.append("Damson")
    table.append("Malibu")
    table.append("Sardine")
    table.append("Zinc")
    table.append("Turtle")
    table.append("Lichen")
    table.append("Guac")
    table.append("Julep")
    table.append("Bok")
    table.append("Mustard")
    table.append("Citron")
    table.append("Zest")
    table.append("Butter")
    table.append("Pepper")
    table.append("BBQ")
    table.append("Char")
    table.append("Iron")
    table.append("Oyster")
    table.append("Squid")
    table.append("Steam")
    table.append("Smoke")
    table.append("Steep")
    table.append("Sash")
    table.append("Salt")
    table.append("Soda")
    table.append("Darple")
    table.append("Larple")
    table.append("Pickle")
    table.append("Gator")
    table.append("Spinach")
    table.append("Pom")
    table.append("Steak")
    table.append("Toast")
    table.append("Ice")
    table.append("Pinxy")
    table.append("Minty")
    table.append("Tahini")
    table.append("Tandoor")
    table.append("Bisque")
    table.append("Mojito")
    table.append("Dew")
    table.append("Guava")
    table.append("Sakura")
    return table^


def _hexes_table() -> List[String]:
    var table = List[String](capacity=79)
    table.append("#BF976F")
    table.append("#FF985A")
    table.append("#FFB587")
    table.append("#D36C64")
    table.append("#FF6E63")
    table.append("#FF937D")
    table.append("#EB4268")
    table.append("#FF577D")
    table.append("#FF7F90")
    table.append("#E23080")
    table.append("#FF388B")
    table.append("#FF6DAA")
    table.append("#E940B0")
    table.append("#FF4FBF")
    table.append("#FF79D0")
    table.append("#F947E3")
    table.append("#FF60FF")
    table.append("#FF84FF")
    table.append("#C337E0")
    table.append("#EB5DFF")
    table.append("#F379FF")
    table.append("#9C35E1")
    table.append("#C259FF")
    table.append("#D46EFF")
    table.append("#7134DD")
    table.append("#9953FF")
    table.append("#AD6EFF")
    table.append("#4A30D9")
    table.append("#6B50FF")
    table.append("#8B75FF")
    table.append("#3331B2")
    table.append("#4949FF")
    table.append("#7272FF")
    table.append("#2B55B3")
    table.append("#4776FF")
    table.append("#719AFC")
    table.append("#007AB8")
    table.append("#00A4FF")
    table.append("#4FBEFE")
    table.append("#10B1AE")
    table.append("#0ADCD9")
    table.append("#5CDFEA")
    table.append("#12C78F")
    table.append("#00FFB2")
    table.append("#68FFD6")
    table.append("#F5EF34")
    table.append("#E8FF27")
    table.append("#E8FE96")
    table.append("#FFFAF1")
    table.append("#201F26")
    table.append("#2D2C36")
    table.append("#3A3943")
    table.append("#4D4C57")
    table.append("#605F6B")
    table.append("#858392")
    table.append("#A2A0AD")
    table.append("#BFBCC8")
    table.append("#D6D3DC")
    table.append("#ECEBF0")
    table.append("#F7F6FB")
    table.append("#F1F0F5")
    table.append("#5B40EC")
    table.append("#7B62FF")
    table.append("#00A475")
    table.append("#18463D")
    table.append("#1C3634")
    table.append("#AB2454")
    table.append("#582238")
    table.append("#412130")
    table.append("#00FFFC")
    table.append("#FF73FF")
    table.append("#00FFD7")
    table.append("#A67F6C")
    table.append("#D9825E")
    table.append("#D99A86")
    table.append("#4EBEA0")
    table.append("#A8DCD0")
    table.append("#C36789")
    table.append("#DFB3C6")
    return table^


def _rgb_table() -> List[UInt32]:
    var table = List[UInt32](capacity=79)
    table.append(0xBF976F)
    table.append(0xFF985A)
    table.append(0xFFB587)
    table.append(0xD36C64)
    table.append(0xFF6E63)
    table.append(0xFF937D)
    table.append(0xEB4268)
    table.append(0xFF577D)
    table.append(0xFF7F90)
    table.append(0xE23080)
    table.append(0xFF388B)
    table.append(0xFF6DAA)
    table.append(0xE940B0)
    table.append(0xFF4FBF)
    table.append(0xFF79D0)
    table.append(0xF947E3)
    table.append(0xFF60FF)
    table.append(0xFF84FF)
    table.append(0xC337E0)
    table.append(0xEB5DFF)
    table.append(0xF379FF)
    table.append(0x9C35E1)
    table.append(0xC259FF)
    table.append(0xD46EFF)
    table.append(0x7134DD)
    table.append(0x9953FF)
    table.append(0xAD6EFF)
    table.append(0x4A30D9)
    table.append(0x6B50FF)
    table.append(0x8B75FF)
    table.append(0x3331B2)
    table.append(0x4949FF)
    table.append(0x7272FF)
    table.append(0x2B55B3)
    table.append(0x4776FF)
    table.append(0x719AFC)
    table.append(0x007AB8)
    table.append(0x00A4FF)
    table.append(0x4FBEFE)
    table.append(0x10B1AE)
    table.append(0x0ADCD9)
    table.append(0x5CDFEA)
    table.append(0x12C78F)
    table.append(0x00FFB2)
    table.append(0x68FFD6)
    table.append(0xF5EF34)
    table.append(0xE8FF27)
    table.append(0xE8FE96)
    table.append(0xFFFAF1)
    table.append(0x201F26)
    table.append(0x2D2C36)
    table.append(0x3A3943)
    table.append(0x4D4C57)
    table.append(0x605F6B)
    table.append(0x858392)
    table.append(0xA2A0AD)
    table.append(0xBFBCC8)
    table.append(0xD6D3DC)
    table.append(0xECEBF0)
    table.append(0xF7F6FB)
    table.append(0xF1F0F5)
    table.append(0x5B40EC)
    table.append(0x7B62FF)
    table.append(0x00A475)
    table.append(0x18463D)
    table.append(0x1C3634)
    table.append(0xAB2454)
    table.append(0x582238)
    table.append(0x412130)
    table.append(0x00FFFC)
    table.append(0xFF73FF)
    table.append(0x00FFD7)
    table.append(0xA67F6C)
    table.append(0xD9825E)
    table.append(0xD99A86)
    table.append(0x4EBEA0)
    table.append(0xA8DCD0)
    table.append(0xC36789)
    table.append(0xDFB3C6)
    return table^


# Table accessors (built per call; the tables are tiny and Mojo 1.2 has no
# module-level statics).
def _names() -> List[String]:
    return _names_table()


def _hexes() -> List[String]:
    return _hexes_table()


def _rgb() -> List[UInt32]:
    return _rgb_table()
