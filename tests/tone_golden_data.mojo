"""GENERATED FILE — do not edit by hand.

Golden expectations for tests/test_w02_1_tone.mojo, embedded as Mojo
source because the Mojo test runner has no golden-file reader (the
w03 width suite set this precedent with tests/w03_corpus_data.mojo).
The true byte-exact golden comparison for the CLI runs in
scripts/test.sh (build/charmtone css|scss|vim | cmp goldens).

Regenerate with `python3 tools/tone/gen_tables.py gen` (the generator
self-validates every source row before emitting). Sources: the committed
D16 goldens under tests/goldens/tone/, generated from upstream
charm.land/tone@cebf5ba72409dd71f8507d5808a92047e591e099 by
tests/goldens/gen/cmd/tone.
"""

from std.collections import List


@fieldwise_init
struct GoldenKey(Copyable, Movable):
    """One palette.tsv row plus palette.json rgba16 (TONE-001..TONE-013)."""

    var value: Int
    var name: String
    var hex: String
    var r16: Int
    var g16: Int
    var b16: Int
    var a16: Int


@fieldwise_init
struct GoldenGroup(Copyable, Movable):
    """One groups.json listing: exact value sequence (TONE-020..025)."""

    var values: List[Int]
    var names: List[String]


@fieldwise_init
struct GoldenPredicates(Copyable, Movable):
    """One predicates.tsv row (TONE-030..TONE-035)."""

    var is_spectrum: Bool
    var is_neutral: Bool
    var is_charple: Bool
    var is_addition: Bool
    var is_deletion: Bool
    var is_primary: Bool
    var is_secondary: Bool
    var is_tertiary: Bool
    var value: Int
    var name: String


@fieldwise_init
struct GoldenInvalid(Copyable, Movable):
    """One invalid.json case (TONE-010..TONE-012, TONE-036)."""

    var value: Int
    var hex_panic: String


@fieldwise_init
struct GoldenHexLookup(Copyable, Movable):
    """One name_from_hex.json case (TONE-040..TONE-045)."""

    var input: String
    var output: String


@fieldwise_init
struct GoldenAlias(Copyable, Movable):
    """One aliases.json case (TONE-005, TONE-045)."""

    var alias: String
    var equals: String
    var value: Int
    var hex: String
    var name_from_hex: String


def golden_keys() -> List[GoldenKey]:
    var out = List[GoldenKey](capacity=79)
    out.append(
        GoldenKey(
            value=0,
            name="Cumin",
            hex="#BF976F",
            r16=49087,
            g16=38807,
            b16=28527,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=1,
            name="Tang",
            hex="#FF985A",
            r16=65535,
            g16=39064,
            b16=23130,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=2,
            name="Yam",
            hex="#FFB587",
            r16=65535,
            g16=46517,
            b16=34695,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=3,
            name="Paprika",
            hex="#D36C64",
            r16=54227,
            g16=27756,
            b16=25700,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=4,
            name="Bengal",
            hex="#FF6E63",
            r16=65535,
            g16=28270,
            b16=25443,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=5,
            name="Uni",
            hex="#FF937D",
            r16=65535,
            g16=37779,
            b16=32125,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=6,
            name="Sriracha",
            hex="#EB4268",
            r16=60395,
            g16=16962,
            b16=26728,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=7,
            name="Coral",
            hex="#FF577D",
            r16=65535,
            g16=22359,
            b16=32125,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=8,
            name="Salmon",
            hex="#FF7F90",
            r16=65535,
            g16=32639,
            b16=37008,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=9,
            name="Chili",
            hex="#E23080",
            r16=58082,
            g16=12336,
            b16=32896,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=10,
            name="Cherry",
            hex="#FF388B",
            r16=65535,
            g16=14392,
            b16=35723,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=11,
            name="Tuna",
            hex="#FF6DAA",
            r16=65535,
            g16=28013,
            b16=43690,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=12,
            name="Macaron",
            hex="#E940B0",
            r16=59881,
            g16=16448,
            b16=45232,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=13,
            name="Pony",
            hex="#FF4FBF",
            r16=65535,
            g16=20303,
            b16=49087,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=14,
            name="Cheeky",
            hex="#FF79D0",
            r16=65535,
            g16=31097,
            b16=53456,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=15,
            name="Flamingo",
            hex="#F947E3",
            r16=63993,
            g16=18247,
            b16=58339,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=16,
            name="Dolly",
            hex="#FF60FF",
            r16=65535,
            g16=24672,
            b16=65535,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=17,
            name="Blush",
            hex="#FF84FF",
            r16=65535,
            g16=33924,
            b16=65535,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=18,
            name="Urchin",
            hex="#C337E0",
            r16=50115,
            g16=14135,
            b16=57568,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=19,
            name="Mochi",
            hex="#EB5DFF",
            r16=60395,
            g16=23901,
            b16=65535,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=20,
            name="Lilac",
            hex="#F379FF",
            r16=62451,
            g16=31097,
            b16=65535,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=21,
            name="Prince",
            hex="#9C35E1",
            r16=40092,
            g16=13621,
            b16=57825,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=22,
            name="Violet",
            hex="#C259FF",
            r16=49858,
            g16=22873,
            b16=65535,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=23,
            name="Mauve",
            hex="#D46EFF",
            r16=54484,
            g16=28270,
            b16=65535,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=24,
            name="Grape",
            hex="#7134DD",
            r16=29041,
            g16=13364,
            b16=56797,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=25,
            name="Plum",
            hex="#9953FF",
            r16=39321,
            g16=21331,
            b16=65535,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=26,
            name="Orchid",
            hex="#AD6EFF",
            r16=44461,
            g16=28270,
            b16=65535,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=27,
            name="Jelly",
            hex="#4A30D9",
            r16=19018,
            g16=12336,
            b16=55769,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=28,
            name="Charple",
            hex="#6B50FF",
            r16=27499,
            g16=20560,
            b16=65535,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=29,
            name="Hazy",
            hex="#8B75FF",
            r16=35723,
            g16=30069,
            b16=65535,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=30,
            name="Ox",
            hex="#3331B2",
            r16=13107,
            g16=12593,
            b16=45746,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=31,
            name="Sapphire",
            hex="#4949FF",
            r16=18761,
            g16=18761,
            b16=65535,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=32,
            name="Guppy",
            hex="#7272FF",
            r16=29298,
            g16=29298,
            b16=65535,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=33,
            name="Oceania",
            hex="#2B55B3",
            r16=11051,
            g16=21845,
            b16=46003,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=34,
            name="Thunder",
            hex="#4776FF",
            r16=18247,
            g16=30326,
            b16=65535,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=35,
            name="Anchovy",
            hex="#719AFC",
            r16=29041,
            g16=39578,
            b16=64764,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=36,
            name="Damson",
            hex="#007AB8",
            r16=0,
            g16=31354,
            b16=47288,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=37,
            name="Malibu",
            hex="#00A4FF",
            r16=0,
            g16=42148,
            b16=65535,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=38,
            name="Sardine",
            hex="#4FBEFE",
            r16=20303,
            g16=48830,
            b16=65278,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=39,
            name="Zinc",
            hex="#10B1AE",
            r16=4112,
            g16=45489,
            b16=44718,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=40,
            name="Turtle",
            hex="#0ADCD9",
            r16=2570,
            g16=56540,
            b16=55769,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=41,
            name="Lichen",
            hex="#5CDFEA",
            r16=23644,
            g16=57311,
            b16=60138,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=42,
            name="Guac",
            hex="#12C78F",
            r16=4626,
            g16=51143,
            b16=36751,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=43,
            name="Julep",
            hex="#00FFB2",
            r16=0,
            g16=65535,
            b16=45746,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=44,
            name="Bok",
            hex="#68FFD6",
            r16=26728,
            g16=65535,
            b16=54998,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=45,
            name="Mustard",
            hex="#F5EF34",
            r16=62965,
            g16=61423,
            b16=13364,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=46,
            name="Citron",
            hex="#E8FF27",
            r16=59624,
            g16=65535,
            b16=10023,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=47,
            name="Zest",
            hex="#E8FE96",
            r16=59624,
            g16=65278,
            b16=38550,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=48,
            name="Butter",
            hex="#FFFAF1",
            r16=65535,
            g16=64250,
            b16=61937,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=49,
            name="Pepper",
            hex="#201F26",
            r16=8224,
            g16=7967,
            b16=9766,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=50,
            name="BBQ",
            hex="#2D2C36",
            r16=11565,
            g16=11308,
            b16=13878,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=51,
            name="Char",
            hex="#3A3943",
            r16=14906,
            g16=14649,
            b16=17219,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=52,
            name="Iron",
            hex="#4D4C57",
            r16=19789,
            g16=19532,
            b16=22359,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=53,
            name="Oyster",
            hex="#605F6B",
            r16=24672,
            g16=24415,
            b16=27499,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=54,
            name="Squid",
            hex="#858392",
            r16=34181,
            g16=33667,
            b16=37522,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=55,
            name="Steam",
            hex="#A2A0AD",
            r16=41634,
            g16=41120,
            b16=44461,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=56,
            name="Smoke",
            hex="#BFBCC8",
            r16=49087,
            g16=48316,
            b16=51400,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=57,
            name="Steep",
            hex="#D6D3DC",
            r16=54998,
            g16=54227,
            b16=56540,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=58,
            name="Sash",
            hex="#ECEBF0",
            r16=60652,
            g16=60395,
            b16=61680,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=59,
            name="Salt",
            hex="#F7F6FB",
            r16=63479,
            g16=63222,
            b16=64507,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=60,
            name="Soda",
            hex="#F1F0F5",
            r16=61937,
            g16=61680,
            b16=62965,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=61,
            name="Darple",
            hex="#5B40EC",
            r16=23387,
            g16=16448,
            b16=60652,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=62,
            name="Larple",
            hex="#7B62FF",
            r16=31611,
            g16=25186,
            b16=65535,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=63,
            name="Pickle",
            hex="#00A475",
            r16=0,
            g16=42148,
            b16=30069,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=64,
            name="Gator",
            hex="#18463D",
            r16=6168,
            g16=17990,
            b16=15677,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=65,
            name="Spinach",
            hex="#1C3634",
            r16=7196,
            g16=13878,
            b16=13364,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=66,
            name="Pom",
            hex="#AB2454",
            r16=43947,
            g16=9252,
            b16=21588,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=67,
            name="Steak",
            hex="#582238",
            r16=22616,
            g16=8738,
            b16=14392,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=68,
            name="Toast",
            hex="#412130",
            r16=16705,
            g16=8481,
            b16=12336,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=69, name="Ice", hex="#00FFFC", r16=0, g16=65535, b16=64764, a16=65535
        )
    )
    out.append(
        GoldenKey(
            value=70,
            name="Pinxy",
            hex="#FF73FF",
            r16=65535,
            g16=29555,
            b16=65535,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=71,
            name="Minty",
            hex="#00FFD7",
            r16=0,
            g16=65535,
            b16=55255,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=72,
            name="Tahini",
            hex="#A67F6C",
            r16=42662,
            g16=32639,
            b16=27756,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=73,
            name="Tandoor",
            hex="#D9825E",
            r16=55769,
            g16=33410,
            b16=24158,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=74,
            name="Bisque",
            hex="#D99A86",
            r16=55769,
            g16=39578,
            b16=34438,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=75,
            name="Mojito",
            hex="#4EBEA0",
            r16=20046,
            g16=48830,
            b16=41120,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=76,
            name="Dew",
            hex="#A8DCD0",
            r16=43176,
            g16=56540,
            b16=53456,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=77,
            name="Guava",
            hex="#C36789",
            r16=50115,
            g16=26471,
            b16=35209,
            a16=65535,
        )
    )
    out.append(
        GoldenKey(
            value=78,
            name="Sakura",
            hex="#DFB3C6",
            r16=57311,
            g16=46003,
            b16=50886,
            a16=65535,
        )
    )
    return out^


def golden_keys_group() -> GoldenGroup:
    var values = List[Int](capacity=79)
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
    values.append(48)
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
    values.append(61)
    values.append(62)
    values.append(63)
    values.append(64)
    values.append(65)
    values.append(66)
    values.append(67)
    values.append(68)
    values.append(69)
    values.append(70)
    values.append(71)
    values.append(72)
    values.append(73)
    values.append(74)
    values.append(75)
    values.append(76)
    values.append(77)
    values.append(78)
    var names = List[String](capacity=79)
    names.append("Cumin")
    names.append("Tang")
    names.append("Yam")
    names.append("Paprika")
    names.append("Bengal")
    names.append("Uni")
    names.append("Sriracha")
    names.append("Coral")
    names.append("Salmon")
    names.append("Chili")
    names.append("Cherry")
    names.append("Tuna")
    names.append("Macaron")
    names.append("Pony")
    names.append("Cheeky")
    names.append("Flamingo")
    names.append("Dolly")
    names.append("Blush")
    names.append("Urchin")
    names.append("Mochi")
    names.append("Lilac")
    names.append("Prince")
    names.append("Violet")
    names.append("Mauve")
    names.append("Grape")
    names.append("Plum")
    names.append("Orchid")
    names.append("Jelly")
    names.append("Charple")
    names.append("Hazy")
    names.append("Ox")
    names.append("Sapphire")
    names.append("Guppy")
    names.append("Oceania")
    names.append("Thunder")
    names.append("Anchovy")
    names.append("Damson")
    names.append("Malibu")
    names.append("Sardine")
    names.append("Zinc")
    names.append("Turtle")
    names.append("Lichen")
    names.append("Guac")
    names.append("Julep")
    names.append("Bok")
    names.append("Mustard")
    names.append("Citron")
    names.append("Zest")
    names.append("Butter")
    names.append("Pepper")
    names.append("BBQ")
    names.append("Char")
    names.append("Iron")
    names.append("Oyster")
    names.append("Squid")
    names.append("Steam")
    names.append("Smoke")
    names.append("Steep")
    names.append("Sash")
    names.append("Salt")
    names.append("Soda")
    names.append("Darple")
    names.append("Larple")
    names.append("Pickle")
    names.append("Gator")
    names.append("Spinach")
    names.append("Pom")
    names.append("Steak")
    names.append("Toast")
    names.append("Ice")
    names.append("Pinxy")
    names.append("Minty")
    names.append("Tahini")
    names.append("Tandoor")
    names.append("Bisque")
    names.append("Mojito")
    names.append("Dew")
    names.append("Guava")
    names.append("Sakura")
    return GoldenGroup(values=values^, names=names^)


def golden_spectrum() -> GoldenGroup:
    var values = List[Int](capacity=51)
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
    var names = List[String](capacity=51)
    names.append("Tahini")
    names.append("Tandoor")
    names.append("Bisque")
    names.append("Cumin")
    names.append("Tang")
    names.append("Yam")
    names.append("Paprika")
    names.append("Bengal")
    names.append("Uni")
    names.append("Sriracha")
    names.append("Coral")
    names.append("Salmon")
    names.append("Chili")
    names.append("Cherry")
    names.append("Tuna")
    names.append("Macaron")
    names.append("Pony")
    names.append("Cheeky")
    names.append("Flamingo")
    names.append("Dolly")
    names.append("Blush")
    names.append("Urchin")
    names.append("Mochi")
    names.append("Lilac")
    names.append("Prince")
    names.append("Violet")
    names.append("Mauve")
    names.append("Grape")
    names.append("Plum")
    names.append("Orchid")
    names.append("Jelly")
    names.append("Charple")
    names.append("Hazy")
    names.append("Ox")
    names.append("Sapphire")
    names.append("Guppy")
    names.append("Oceania")
    names.append("Thunder")
    names.append("Anchovy")
    names.append("Damson")
    names.append("Malibu")
    names.append("Sardine")
    names.append("Zinc")
    names.append("Turtle")
    names.append("Lichen")
    names.append("Guac")
    names.append("Julep")
    names.append("Bok")
    names.append("Mustard")
    names.append("Citron")
    names.append("Zest")
    return GoldenGroup(values=values^, names=names^)


def golden_neutrals() -> GoldenGroup:
    var values = List[Int](capacity=12)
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
    var names = List[String](capacity=12)
    names.append("Pepper")
    names.append("BBQ")
    names.append("Char")
    names.append("Iron")
    names.append("Oyster")
    names.append("Squid")
    names.append("Steam")
    names.append("Smoke")
    names.append("Steep")
    names.append("Sash")
    names.append("Salt")
    names.append("Soda")
    return GoldenGroup(values=values^, names=names^)


def golden_charples() -> GoldenGroup:
    var values = List[Int](capacity=5)
    values.append(27)
    values.append(61)
    values.append(28)
    values.append(62)
    values.append(29)
    var names = List[String](capacity=5)
    names.append("Jelly")
    names.append("Darple")
    names.append("Charple")
    names.append("Larple")
    names.append("Hazy")
    return GoldenGroup(values=values^, names=names^)


def golden_additions() -> GoldenGroup:
    var values = List[Int](capacity=6)
    values.append(65)
    values.append(64)
    values.append(63)
    values.append(43)
    values.append(75)
    values.append(76)
    var names = List[String](capacity=6)
    names.append("Spinach")
    names.append("Gator")
    names.append("Pickle")
    names.append("Julep")
    names.append("Mojito")
    names.append("Dew")
    return GoldenGroup(values=values^, names=names^)


def golden_deletions() -> GoldenGroup:
    var values = List[Int](capacity=6)
    values.append(68)
    values.append(67)
    values.append(66)
    values.append(10)
    values.append(77)
    values.append(78)
    var names = List[String](capacity=6)
    names.append("Toast")
    names.append("Steak")
    names.append("Pom")
    names.append("Cherry")
    names.append("Guava")
    names.append("Sakura")
    return GoldenGroup(values=values^, names=names^)


def golden_predicates() -> List[GoldenPredicates]:
    var out = List[GoldenPredicates]()
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=0,
            name="Cumin",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=1,
            name="Tang",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=2,
            name="Yam",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=3,
            name="Paprika",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=4,
            name="Bengal",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=True,
            is_tertiary=True,
            value=5,
            name="Uni",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=6,
            name="Sriracha",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=True,
            is_tertiary=True,
            value=7,
            name="Coral",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=8,
            name="Salmon",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=9,
            name="Chili",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=True,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=10,
            name="Cherry",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=True,
            is_tertiary=True,
            value=11,
            name="Tuna",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=12,
            name="Macaron",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=13,
            name="Pony",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=14,
            name="Cheeky",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=15,
            name="Flamingo",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=True,
            is_secondary=False,
            is_tertiary=False,
            value=16,
            name="Dolly",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=True,
            is_secondary=False,
            is_tertiary=False,
            value=17,
            name="Blush",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=18,
            name="Urchin",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=19,
            name="Mochi",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=20,
            name="Lilac",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=21,
            name="Prince",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=True,
            is_tertiary=True,
            value=22,
            name="Violet",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=23,
            name="Mauve",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=24,
            name="Grape",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=25,
            name="Plum",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=26,
            name="Orchid",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=True,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=27,
            name="Jelly",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=True,
            is_addition=False,
            is_deletion=False,
            is_primary=True,
            is_secondary=False,
            is_tertiary=False,
            value=28,
            name="Charple",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=True,
            is_addition=False,
            is_deletion=False,
            is_primary=True,
            is_secondary=False,
            is_tertiary=False,
            value=29,
            name="Hazy",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=30,
            name="Ox",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=31,
            name="Sapphire",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=32,
            name="Guppy",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=33,
            name="Oceania",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=34,
            name="Thunder",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=35,
            name="Anchovy",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=36,
            name="Damson",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=True,
            is_tertiary=True,
            value=37,
            name="Malibu",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=38,
            name="Sardine",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=39,
            name="Zinc",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=True,
            is_tertiary=True,
            value=40,
            name="Turtle",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=41,
            name="Lichen",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=42,
            name="Guac",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=True,
            is_deletion=False,
            is_primary=True,
            is_secondary=False,
            is_tertiary=False,
            value=43,
            name="Julep",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=True,
            is_secondary=False,
            is_tertiary=False,
            value=44,
            name="Bok",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=45,
            name="Mustard",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=46,
            name="Citron",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=True,
            is_secondary=False,
            is_tertiary=False,
            value=47,
            name="Zest",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=False,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=True,
            is_secondary=False,
            is_tertiary=False,
            value=48,
            name="Butter",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=False,
            is_neutral=True,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=49,
            name="Pepper",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=False,
            is_neutral=True,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=50,
            name="BBQ",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=False,
            is_neutral=True,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=51,
            name="Char",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=False,
            is_neutral=True,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=52,
            name="Iron",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=False,
            is_neutral=True,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=53,
            name="Oyster",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=False,
            is_neutral=True,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=54,
            name="Squid",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=False,
            is_neutral=True,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=55,
            name="Steam",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=False,
            is_neutral=True,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=56,
            name="Smoke",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=False,
            is_neutral=True,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=57,
            name="Steep",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=False,
            is_neutral=True,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=58,
            name="Sash",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=False,
            is_neutral=True,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=59,
            name="Salt",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=False,
            is_neutral=True,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=60,
            name="Soda",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=False,
            is_neutral=False,
            is_charple=True,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=61,
            name="Darple",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=False,
            is_neutral=False,
            is_charple=True,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=62,
            name="Larple",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=False,
            is_neutral=False,
            is_charple=False,
            is_addition=True,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=63,
            name="Pickle",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=False,
            is_neutral=False,
            is_charple=False,
            is_addition=True,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=64,
            name="Gator",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=False,
            is_neutral=False,
            is_charple=False,
            is_addition=True,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=65,
            name="Spinach",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=False,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=True,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=66,
            name="Pom",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=False,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=True,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=67,
            name="Steak",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=False,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=True,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=68,
            name="Toast",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=False,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=True,
            is_tertiary=True,
            value=69,
            name="Ice",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=False,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=True,
            is_tertiary=True,
            value=70,
            name="Pinxy",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=False,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=True,
            is_tertiary=True,
            value=71,
            name="Minty",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=72,
            name="Tahini",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=73,
            name="Tandoor",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=True,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=74,
            name="Bisque",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=False,
            is_neutral=False,
            is_charple=False,
            is_addition=True,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=75,
            name="Mojito",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=False,
            is_neutral=False,
            is_charple=False,
            is_addition=True,
            is_deletion=False,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=76,
            name="Dew",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=False,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=True,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=77,
            name="Guava",
        )
    )
    out.append(
        GoldenPredicates(
            is_spectrum=False,
            is_neutral=False,
            is_charple=False,
            is_addition=False,
            is_deletion=True,
            is_primary=False,
            is_secondary=False,
            is_tertiary=False,
            value=78,
            name="Sakura",
        )
    )
    return out^


def golden_invalid() -> List[GoldenInvalid]:
    var out = List[GoldenInvalid]()
    out.append(GoldenInvalid(value=-1, hex_panic="invalid color key -1"))
    out.append(GoldenInvalid(value=79, hex_panic="invalid color key 79"))
    out.append(GoldenInvalid(value=80, hex_panic="invalid color key 80"))
    out.append(GoldenInvalid(value=255, hex_panic="invalid color key 255"))
    out.append(GoldenInvalid(value=1000, hex_panic="invalid color key 1000"))
    return out^


def golden_name_from_hex() -> List[GoldenHexLookup]:
    var out = List[GoldenHexLookup]()
    out.append(GoldenHexLookup(input="#6b50ff", output="Charple"))
    out.append(GoldenHexLookup(input="#6B50FF", output="Charple"))
    out.append(GoldenHexLookup(input="#6B50Ff", output="Charple"))
    out.append(GoldenHexLookup(input="#201f26", output="Pepper"))
    out.append(GoldenHexLookup(input="#ecebf0", output="Sash"))
    out.append(GoldenHexLookup(input="#000000", output=""))
    out.append(GoldenHexLookup(input="#FFFFFF", output=""))
    out.append(GoldenHexLookup(input="", output=""))
    out.append(GoldenHexLookup(input="not-a-hex", output=""))
    out.append(GoldenHexLookup(input="#FFF", output=""))
    out.append(GoldenHexLookup(input="6B50FF", output=""))
    out.append(GoldenHexLookup(input="#6B50FF ", output=""))
    out.append(GoldenHexLookup(input=" #6B50FF", output=""))
    out.append(GoldenHexLookup(input="#6B50FF00", output=""))
    out.append(GoldenHexLookup(input="##6B50F", output=""))
    out.append(GoldenHexLookup(input="#6B50F", output=""))
    out.append(GoldenHexLookup(input="#", output=""))
    out.append(GoldenHexLookup(input="#6b50fF\n", output=""))
    out.append(GoldenHexLookup(input="#dfb3c6", output="Sakura"))
    out.append(GoldenHexLookup(input="#DFB3C6", output="Sakura"))
    out.append(GoldenHexLookup(input="#fffaf1", output="Butter"))
    out.append(GoldenHexLookup(input="#ÿ6B50F", output=""))
    out.append(GoldenHexLookup(input="#BF976F", output="Cumin"))
    out.append(GoldenHexLookup(input="#bf976f", output="Cumin"))
    out.append(GoldenHexLookup(input="#FF985A", output="Tang"))
    out.append(GoldenHexLookup(input="#ff985a", output="Tang"))
    out.append(GoldenHexLookup(input="#FFB587", output="Yam"))
    out.append(GoldenHexLookup(input="#ffb587", output="Yam"))
    out.append(GoldenHexLookup(input="#D36C64", output="Paprika"))
    out.append(GoldenHexLookup(input="#d36c64", output="Paprika"))
    out.append(GoldenHexLookup(input="#FF6E63", output="Bengal"))
    out.append(GoldenHexLookup(input="#ff6e63", output="Bengal"))
    out.append(GoldenHexLookup(input="#FF937D", output="Uni"))
    out.append(GoldenHexLookup(input="#ff937d", output="Uni"))
    out.append(GoldenHexLookup(input="#EB4268", output="Sriracha"))
    out.append(GoldenHexLookup(input="#eb4268", output="Sriracha"))
    out.append(GoldenHexLookup(input="#FF577D", output="Coral"))
    out.append(GoldenHexLookup(input="#ff577d", output="Coral"))
    out.append(GoldenHexLookup(input="#FF7F90", output="Salmon"))
    out.append(GoldenHexLookup(input="#ff7f90", output="Salmon"))
    out.append(GoldenHexLookup(input="#E23080", output="Chili"))
    out.append(GoldenHexLookup(input="#e23080", output="Chili"))
    out.append(GoldenHexLookup(input="#FF388B", output="Cherry"))
    out.append(GoldenHexLookup(input="#ff388b", output="Cherry"))
    out.append(GoldenHexLookup(input="#FF6DAA", output="Tuna"))
    out.append(GoldenHexLookup(input="#ff6daa", output="Tuna"))
    out.append(GoldenHexLookup(input="#E940B0", output="Macaron"))
    out.append(GoldenHexLookup(input="#e940b0", output="Macaron"))
    out.append(GoldenHexLookup(input="#FF4FBF", output="Pony"))
    out.append(GoldenHexLookup(input="#ff4fbf", output="Pony"))
    out.append(GoldenHexLookup(input="#FF79D0", output="Cheeky"))
    out.append(GoldenHexLookup(input="#ff79d0", output="Cheeky"))
    out.append(GoldenHexLookup(input="#F947E3", output="Flamingo"))
    out.append(GoldenHexLookup(input="#f947e3", output="Flamingo"))
    out.append(GoldenHexLookup(input="#FF60FF", output="Dolly"))
    out.append(GoldenHexLookup(input="#ff60ff", output="Dolly"))
    out.append(GoldenHexLookup(input="#FF84FF", output="Blush"))
    out.append(GoldenHexLookup(input="#ff84ff", output="Blush"))
    out.append(GoldenHexLookup(input="#C337E0", output="Urchin"))
    out.append(GoldenHexLookup(input="#c337e0", output="Urchin"))
    out.append(GoldenHexLookup(input="#EB5DFF", output="Mochi"))
    out.append(GoldenHexLookup(input="#eb5dff", output="Mochi"))
    out.append(GoldenHexLookup(input="#F379FF", output="Lilac"))
    out.append(GoldenHexLookup(input="#f379ff", output="Lilac"))
    out.append(GoldenHexLookup(input="#9C35E1", output="Prince"))
    out.append(GoldenHexLookup(input="#9c35e1", output="Prince"))
    out.append(GoldenHexLookup(input="#C259FF", output="Violet"))
    out.append(GoldenHexLookup(input="#c259ff", output="Violet"))
    out.append(GoldenHexLookup(input="#D46EFF", output="Mauve"))
    out.append(GoldenHexLookup(input="#d46eff", output="Mauve"))
    out.append(GoldenHexLookup(input="#7134DD", output="Grape"))
    out.append(GoldenHexLookup(input="#7134dd", output="Grape"))
    out.append(GoldenHexLookup(input="#9953FF", output="Plum"))
    out.append(GoldenHexLookup(input="#9953ff", output="Plum"))
    out.append(GoldenHexLookup(input="#AD6EFF", output="Orchid"))
    out.append(GoldenHexLookup(input="#ad6eff", output="Orchid"))
    out.append(GoldenHexLookup(input="#4A30D9", output="Jelly"))
    out.append(GoldenHexLookup(input="#4a30d9", output="Jelly"))
    out.append(GoldenHexLookup(input="#6B50FF", output="Charple"))
    out.append(GoldenHexLookup(input="#6b50ff", output="Charple"))
    out.append(GoldenHexLookup(input="#8B75FF", output="Hazy"))
    out.append(GoldenHexLookup(input="#8b75ff", output="Hazy"))
    out.append(GoldenHexLookup(input="#3331B2", output="Ox"))
    out.append(GoldenHexLookup(input="#3331b2", output="Ox"))
    out.append(GoldenHexLookup(input="#4949FF", output="Sapphire"))
    out.append(GoldenHexLookup(input="#4949ff", output="Sapphire"))
    out.append(GoldenHexLookup(input="#7272FF", output="Guppy"))
    out.append(GoldenHexLookup(input="#7272ff", output="Guppy"))
    out.append(GoldenHexLookup(input="#2B55B3", output="Oceania"))
    out.append(GoldenHexLookup(input="#2b55b3", output="Oceania"))
    out.append(GoldenHexLookup(input="#4776FF", output="Thunder"))
    out.append(GoldenHexLookup(input="#4776ff", output="Thunder"))
    out.append(GoldenHexLookup(input="#719AFC", output="Anchovy"))
    out.append(GoldenHexLookup(input="#719afc", output="Anchovy"))
    out.append(GoldenHexLookup(input="#007AB8", output="Damson"))
    out.append(GoldenHexLookup(input="#007ab8", output="Damson"))
    out.append(GoldenHexLookup(input="#00A4FF", output="Malibu"))
    out.append(GoldenHexLookup(input="#00a4ff", output="Malibu"))
    out.append(GoldenHexLookup(input="#4FBEFE", output="Sardine"))
    out.append(GoldenHexLookup(input="#4fbefe", output="Sardine"))
    out.append(GoldenHexLookup(input="#10B1AE", output="Zinc"))
    out.append(GoldenHexLookup(input="#10b1ae", output="Zinc"))
    out.append(GoldenHexLookup(input="#0ADCD9", output="Turtle"))
    out.append(GoldenHexLookup(input="#0adcd9", output="Turtle"))
    out.append(GoldenHexLookup(input="#5CDFEA", output="Lichen"))
    out.append(GoldenHexLookup(input="#5cdfea", output="Lichen"))
    out.append(GoldenHexLookup(input="#12C78F", output="Guac"))
    out.append(GoldenHexLookup(input="#12c78f", output="Guac"))
    out.append(GoldenHexLookup(input="#00FFB2", output="Julep"))
    out.append(GoldenHexLookup(input="#00ffb2", output="Julep"))
    out.append(GoldenHexLookup(input="#68FFD6", output="Bok"))
    out.append(GoldenHexLookup(input="#68ffd6", output="Bok"))
    out.append(GoldenHexLookup(input="#F5EF34", output="Mustard"))
    out.append(GoldenHexLookup(input="#f5ef34", output="Mustard"))
    out.append(GoldenHexLookup(input="#E8FF27", output="Citron"))
    out.append(GoldenHexLookup(input="#e8ff27", output="Citron"))
    out.append(GoldenHexLookup(input="#E8FE96", output="Zest"))
    out.append(GoldenHexLookup(input="#e8fe96", output="Zest"))
    out.append(GoldenHexLookup(input="#FFFAF1", output="Butter"))
    out.append(GoldenHexLookup(input="#fffaf1", output="Butter"))
    out.append(GoldenHexLookup(input="#201F26", output="Pepper"))
    out.append(GoldenHexLookup(input="#201f26", output="Pepper"))
    out.append(GoldenHexLookup(input="#2D2C36", output="BBQ"))
    out.append(GoldenHexLookup(input="#2d2c36", output="BBQ"))
    out.append(GoldenHexLookup(input="#3A3943", output="Char"))
    out.append(GoldenHexLookup(input="#3a3943", output="Char"))
    out.append(GoldenHexLookup(input="#4D4C57", output="Iron"))
    out.append(GoldenHexLookup(input="#4d4c57", output="Iron"))
    out.append(GoldenHexLookup(input="#605F6B", output="Oyster"))
    out.append(GoldenHexLookup(input="#605f6b", output="Oyster"))
    out.append(GoldenHexLookup(input="#858392", output="Squid"))
    out.append(GoldenHexLookup(input="#858392", output="Squid"))
    out.append(GoldenHexLookup(input="#A2A0AD", output="Steam"))
    out.append(GoldenHexLookup(input="#a2a0ad", output="Steam"))
    out.append(GoldenHexLookup(input="#BFBCC8", output="Smoke"))
    out.append(GoldenHexLookup(input="#bfbcc8", output="Smoke"))
    out.append(GoldenHexLookup(input="#D6D3DC", output="Steep"))
    out.append(GoldenHexLookup(input="#d6d3dc", output="Steep"))
    out.append(GoldenHexLookup(input="#ECEBF0", output="Sash"))
    out.append(GoldenHexLookup(input="#ecebf0", output="Sash"))
    out.append(GoldenHexLookup(input="#F7F6FB", output="Salt"))
    out.append(GoldenHexLookup(input="#f7f6fb", output="Salt"))
    out.append(GoldenHexLookup(input="#F1F0F5", output="Soda"))
    out.append(GoldenHexLookup(input="#f1f0f5", output="Soda"))
    out.append(GoldenHexLookup(input="#5B40EC", output="Darple"))
    out.append(GoldenHexLookup(input="#5b40ec", output="Darple"))
    out.append(GoldenHexLookup(input="#7B62FF", output="Larple"))
    out.append(GoldenHexLookup(input="#7b62ff", output="Larple"))
    out.append(GoldenHexLookup(input="#00A475", output="Pickle"))
    out.append(GoldenHexLookup(input="#00a475", output="Pickle"))
    out.append(GoldenHexLookup(input="#18463D", output="Gator"))
    out.append(GoldenHexLookup(input="#18463d", output="Gator"))
    out.append(GoldenHexLookup(input="#1C3634", output="Spinach"))
    out.append(GoldenHexLookup(input="#1c3634", output="Spinach"))
    out.append(GoldenHexLookup(input="#AB2454", output="Pom"))
    out.append(GoldenHexLookup(input="#ab2454", output="Pom"))
    out.append(GoldenHexLookup(input="#582238", output="Steak"))
    out.append(GoldenHexLookup(input="#582238", output="Steak"))
    out.append(GoldenHexLookup(input="#412130", output="Toast"))
    out.append(GoldenHexLookup(input="#412130", output="Toast"))
    out.append(GoldenHexLookup(input="#00FFFC", output="Ice"))
    out.append(GoldenHexLookup(input="#00fffc", output="Ice"))
    out.append(GoldenHexLookup(input="#FF73FF", output="Pinxy"))
    out.append(GoldenHexLookup(input="#ff73ff", output="Pinxy"))
    out.append(GoldenHexLookup(input="#00FFD7", output="Minty"))
    out.append(GoldenHexLookup(input="#00ffd7", output="Minty"))
    out.append(GoldenHexLookup(input="#A67F6C", output="Tahini"))
    out.append(GoldenHexLookup(input="#a67f6c", output="Tahini"))
    out.append(GoldenHexLookup(input="#D9825E", output="Tandoor"))
    out.append(GoldenHexLookup(input="#d9825e", output="Tandoor"))
    out.append(GoldenHexLookup(input="#D99A86", output="Bisque"))
    out.append(GoldenHexLookup(input="#d99a86", output="Bisque"))
    out.append(GoldenHexLookup(input="#4EBEA0", output="Mojito"))
    out.append(GoldenHexLookup(input="#4ebea0", output="Mojito"))
    out.append(GoldenHexLookup(input="#A8DCD0", output="Dew"))
    out.append(GoldenHexLookup(input="#a8dcd0", output="Dew"))
    out.append(GoldenHexLookup(input="#C36789", output="Guava"))
    out.append(GoldenHexLookup(input="#c36789", output="Guava"))
    out.append(GoldenHexLookup(input="#DFB3C6", output="Sakura"))
    out.append(GoldenHexLookup(input="#dfb3c6", output="Sakura"))
    return out^


def golden_aliases() -> List[GoldenAlias]:
    var out = List[GoldenAlias]()
    out.append(
        GoldenAlias(
            alias="Charcoal",
            equals="Char",
            value=51,
            hex="#3A3943",
            name_from_hex="Char",
        )
    )
    out.append(
        GoldenAlias(
            alias="Ash", equals="Sash", value=58, hex="#ECEBF0", name_from_hex="Sash"
        )
    )
    return out^


comptime GOLDEN_CSS = (
    "--charmtone-cumin: #BF976F;\n--charmtone-tang: #FF985A;\n--charmtone-yam:"
    " #FFB587;\n--charmtone-paprika: #D36C64;\n--charmtone-bengal:"
    " #FF6E63;\n--charmtone-uni: #FF937D;\n--charmtone-sriracha:"
    " #EB4268;\n--charmtone-coral: #FF577D;\n--charmtone-salmon:"
    " #FF7F90;\n--charmtone-chili: #E23080;\n--charmtone-cherry:"
    " #FF388B;\n--charmtone-tuna: #FF6DAA;\n--charmtone-macaron:"
    " #E940B0;\n--charmtone-pony: #FF4FBF;\n--charmtone-cheeky:"
    " #FF79D0;\n--charmtone-flamingo: #F947E3;\n--charmtone-dolly:"
    " #FF60FF;\n--charmtone-blush: #FF84FF;\n--charmtone-urchin:"
    " #C337E0;\n--charmtone-mochi: #EB5DFF;\n--charmtone-lilac:"
    " #F379FF;\n--charmtone-prince: #9C35E1;\n--charmtone-violet:"
    " #C259FF;\n--charmtone-mauve: #D46EFF;\n--charmtone-grape:"
    " #7134DD;\n--charmtone-plum: #9953FF;\n--charmtone-orchid:"
    " #AD6EFF;\n--charmtone-jelly: #4A30D9;\n--charmtone-charple:"
    " #6B50FF;\n--charmtone-hazy: #8B75FF;\n--charmtone-ox:"
    " #3331B2;\n--charmtone-sapphire: #4949FF;\n--charmtone-guppy:"
    " #7272FF;\n--charmtone-oceania: #2B55B3;\n--charmtone-thunder:"
    " #4776FF;\n--charmtone-anchovy: #719AFC;\n--charmtone-damson:"
    " #007AB8;\n--charmtone-malibu: #00A4FF;\n--charmtone-sardine:"
    " #4FBEFE;\n--charmtone-zinc: #10B1AE;\n--charmtone-turtle:"
    " #0ADCD9;\n--charmtone-lichen: #5CDFEA;\n--charmtone-guac:"
    " #12C78F;\n--charmtone-julep: #00FFB2;\n--charmtone-bok:"
    " #68FFD6;\n--charmtone-mustard: #F5EF34;\n--charmtone-citron:"
    " #E8FF27;\n--charmtone-zest: #E8FE96;\n--charmtone-butter:"
    " #FFFAF1;\n--charmtone-pepper: #201F26;\n--charmtone-bbq:"
    " #2D2C36;\n--charmtone-char: #3A3943;\n--charmtone-iron:"
    " #4D4C57;\n--charmtone-oyster: #605F6B;\n--charmtone-squid:"
    " #858392;\n--charmtone-steam: #A2A0AD;\n--charmtone-smoke:"
    " #BFBCC8;\n--charmtone-steep: #D6D3DC;\n--charmtone-sash:"
    " #ECEBF0;\n--charmtone-salt: #F7F6FB;\n--charmtone-soda:"
    " #F1F0F5;\n--charmtone-darple: #5B40EC;\n--charmtone-larple:"
    " #7B62FF;\n--charmtone-pickle: #00A475;\n--charmtone-gator:"
    " #18463D;\n--charmtone-spinach: #1C3634;\n--charmtone-pom:"
    " #AB2454;\n--charmtone-steak: #582238;\n--charmtone-toast:"
    " #412130;\n--charmtone-ice: #00FFFC;\n--charmtone-pinxy:"
    " #FF73FF;\n--charmtone-minty: #00FFD7;\n--charmtone-tahini:"
    " #A67F6C;\n--charmtone-tandoor: #D9825E;\n--charmtone-bisque:"
    " #D99A86;\n--charmtone-mojito: #4EBEA0;\n--charmtone-dew:"
    " #A8DCD0;\n--charmtone-guava: #C36789;\n--charmtone-sakura: #DFB3C6;\n"
)

comptime GOLDEN_SCSS = (
    "$cumin: #BF976F;\n$tang: #FF985A;\n$yam: #FFB587;\n$paprika: #D36C64;\n$bengal:"
    " #FF6E63;\n$uni: #FF937D;\n$sriracha: #EB4268;\n$coral: #FF577D;\n$salmon:"
    " #FF7F90;\n$chili: #E23080;\n$cherry: #FF388B;\n$tuna: #FF6DAA;\n$macaron:"
    " #E940B0;\n$pony: #FF4FBF;\n$cheeky: #FF79D0;\n$flamingo: #F947E3;\n$dolly:"
    " #FF60FF;\n$blush: #FF84FF;\n$urchin: #C337E0;\n$mochi: #EB5DFF;\n$lilac:"
    " #F379FF;\n$prince: #9C35E1;\n$violet: #C259FF;\n$mauve: #D46EFF;\n$grape:"
    " #7134DD;\n$plum: #9953FF;\n$orchid: #AD6EFF;\n$jelly: #4A30D9;\n$charple:"
    " #6B50FF;\n$hazy: #8B75FF;\n$ox: #3331B2;\n$sapphire: #4949FF;\n$guppy:"
    " #7272FF;\n$oceania: #2B55B3;\n$thunder: #4776FF;\n$anchovy: #719AFC;\n$damson:"
    " #007AB8;\n$malibu: #00A4FF;\n$sardine: #4FBEFE;\n$zinc: #10B1AE;\n$turtle:"
    " #0ADCD9;\n$lichen: #5CDFEA;\n$guac: #12C78F;\n$julep: #00FFB2;\n$bok:"
    " #68FFD6;\n$mustard: #F5EF34;\n$citron: #E8FF27;\n$zest: #E8FE96;\n$butter:"
    " #FFFAF1;\n$pepper: #201F26;\n$bbq: #2D2C36;\n$char: #3A3943;\n$iron:"
    " #4D4C57;\n$oyster: #605F6B;\n$squid: #858392;\n$steam: #A2A0AD;\n$smoke:"
    " #BFBCC8;\n$steep: #D6D3DC;\n$sash: #ECEBF0;\n$salt: #F7F6FB;\n$soda:"
    " #F1F0F5;\n$darple: #5B40EC;\n$larple: #7B62FF;\n$pickle: #00A475;\n$gator:"
    " #18463D;\n$spinach: #1C3634;\n$pom: #AB2454;\n$steak: #582238;\n$toast:"
    " #412130;\n$ice: #00FFFC;\n$pinxy: #FF73FF;\n$minty: #00FFD7;\n$tahini:"
    " #A67F6C;\n$tandoor: #D9825E;\n$bisque: #D99A86;\n$mojito: #4EBEA0;\n$dew:"
    " #A8DCD0;\n$guava: #C36789;\n$sakura: #DFB3C6;\n"
)

comptime GOLDEN_VIM = (
    "let cumin = '#BF976F'\nlet tang = '#FF985A'\nlet yam = '#FFB587'\nlet paprika ="
    " '#D36C64'\nlet bengal = '#FF6E63'\nlet uni = '#FF937D'\nlet sriracha ="
    " '#EB4268'\nlet coral = '#FF577D'\nlet salmon = '#FF7F90'\nlet chili ="
    " '#E23080'\nlet cherry = '#FF388B'\nlet tuna = '#FF6DAA'\nlet macaron ="
    " '#E940B0'\nlet pony = '#FF4FBF'\nlet cheeky = '#FF79D0'\nlet flamingo ="
    " '#F947E3'\nlet dolly = '#FF60FF'\nlet blush = '#FF84FF'\nlet urchin ="
    " '#C337E0'\nlet mochi = '#EB5DFF'\nlet lilac = '#F379FF'\nlet prince ="
    " '#9C35E1'\nlet violet = '#C259FF'\nlet mauve = '#D46EFF'\nlet grape ="
    " '#7134DD'\nlet plum = '#9953FF'\nlet orchid = '#AD6EFF'\nlet jelly ="
    " '#4A30D9'\nlet charple = '#6B50FF'\nlet hazy = '#8B75FF'\nlet ox = '#3331B2'\nlet"
    " sapphire = '#4949FF'\nlet guppy = '#7272FF'\nlet oceania = '#2B55B3'\nlet thunder"
    " = '#4776FF'\nlet anchovy = '#719AFC'\nlet damson = '#007AB8'\nlet malibu ="
    " '#00A4FF'\nlet sardine = '#4FBEFE'\nlet zinc = '#10B1AE'\nlet turtle ="
    " '#0ADCD9'\nlet lichen = '#5CDFEA'\nlet guac = '#12C78F'\nlet julep ="
    " '#00FFB2'\nlet bok = '#68FFD6'\nlet mustard = '#F5EF34'\nlet citron ="
    " '#E8FF27'\nlet zest = '#E8FE96'\nlet butter = '#FFFAF1'\nlet pepper ="
    " '#201F26'\nlet bbq = '#2D2C36'\nlet char = '#3A3943'\nlet iron = '#4D4C57'\nlet"
    " oyster = '#605F6B'\nlet squid = '#858392'\nlet steam = '#A2A0AD'\nlet smoke ="
    " '#BFBCC8'\nlet steep = '#D6D3DC'\nlet sash = '#ECEBF0'\nlet salt = '#F7F6FB'\nlet"
    " soda = '#F1F0F5'\nlet darple = '#5B40EC'\nlet larple = '#7B62FF'\nlet pickle ="
    " '#00A475'\nlet gator = '#18463D'\nlet spinach = '#1C3634'\nlet pom ="
    " '#AB2454'\nlet steak = '#582238'\nlet toast = '#412130'\nlet ice = '#00FFFC'\nlet"
    " pinxy = '#FF73FF'\nlet minty = '#00FFD7'\nlet tahini = '#A67F6C'\nlet tandoor ="
    " '#D9825E'\nlet bisque = '#D99A86'\nlet mojito = '#4EBEA0'\nlet dew ="
    " '#A8DCD0'\nlet guava = '#C36789'\nlet sakura = '#DFB3C6'\n"
)
