"""GENERATED FILE — do not edit by hand.

W2.1 generated test: every tui.tone key constant, by name, against
the palette golden (TONE-001: numeric value equals upstream iota;
TONE-003: constant name == canonical name; TONE-002: hex value;
TONE-004: Keys() is the append-only 0..78 sequence; TONE-005: the
deprecated Charcoal/Ash aliases). Generated so a typo'd constant
cannot slip through: each constant is referenced by its own name.

Regenerate with `python3 tools/tone/gen_tables.py gen` (the generator
self-validates every source row before emitting). Sources: the committed
D16 goldens under tests/goldens/tone/, generated from upstream
charm.land/tone@cebf5ba72409dd71f8507d5808a92047e591e099 by
tests/goldens/gen/cmd/tone.
"""

from std.testing import TestSuite, assert_equal, assert_true

from tui.tone import Key, keys
from tui.tone.constants import (
    Cumin,
    Tang,
    Yam,
    Paprika,
    Bengal,
    Uni,
    Sriracha,
    Coral,
    Salmon,
    Chili,
    Cherry,
    Tuna,
    Macaron,
    Pony,
    Cheeky,
    Flamingo,
    Dolly,
    Blush,
    Urchin,
    Mochi,
    Lilac,
    Prince,
    Violet,
    Mauve,
    Grape,
    Plum,
    Orchid,
    Jelly,
    Charple,
    Hazy,
    Ox,
    Sapphire,
    Guppy,
    Oceania,
    Thunder,
    Anchovy,
    Damson,
    Malibu,
    Sardine,
    Zinc,
    Turtle,
    Lichen,
    Guac,
    Julep,
    Bok,
    Mustard,
    Citron,
    Zest,
    Butter,
    Pepper,
    BBQ,
    Char,
    Iron,
    Oyster,
    Squid,
    Steam,
    Smoke,
    Steep,
    Sash,
    Salt,
    Soda,
    Darple,
    Larple,
    Pickle,
    Gator,
    Spinach,
    Pom,
    Steak,
    Toast,
    Ice,
    Pinxy,
    Minty,
    Tahini,
    Tandoor,
    Bisque,
    Mojito,
    Dew,
    Guava,
    Sakura,
    Charcoal,
    Ash,
)


def test_w02_1_tone_001_002_003_004_005_constants() raises:
    var ks = keys()
    assert_equal(len(ks), 79)
    assert_true(Cumin == Key(0))
    assert_equal(Cumin.name(), "Cumin")
    assert_equal(Cumin.hex(), "#BF976F")
    assert_true(ks[0] == Cumin)
    assert_true(Tang == Key(1))
    assert_equal(Tang.name(), "Tang")
    assert_equal(Tang.hex(), "#FF985A")
    assert_true(ks[1] == Tang)
    assert_true(Yam == Key(2))
    assert_equal(Yam.name(), "Yam")
    assert_equal(Yam.hex(), "#FFB587")
    assert_true(ks[2] == Yam)
    assert_true(Paprika == Key(3))
    assert_equal(Paprika.name(), "Paprika")
    assert_equal(Paprika.hex(), "#D36C64")
    assert_true(ks[3] == Paprika)
    assert_true(Bengal == Key(4))
    assert_equal(Bengal.name(), "Bengal")
    assert_equal(Bengal.hex(), "#FF6E63")
    assert_true(ks[4] == Bengal)
    assert_true(Uni == Key(5))
    assert_equal(Uni.name(), "Uni")
    assert_equal(Uni.hex(), "#FF937D")
    assert_true(ks[5] == Uni)
    assert_true(Sriracha == Key(6))
    assert_equal(Sriracha.name(), "Sriracha")
    assert_equal(Sriracha.hex(), "#EB4268")
    assert_true(ks[6] == Sriracha)
    assert_true(Coral == Key(7))
    assert_equal(Coral.name(), "Coral")
    assert_equal(Coral.hex(), "#FF577D")
    assert_true(ks[7] == Coral)
    assert_true(Salmon == Key(8))
    assert_equal(Salmon.name(), "Salmon")
    assert_equal(Salmon.hex(), "#FF7F90")
    assert_true(ks[8] == Salmon)
    assert_true(Chili == Key(9))
    assert_equal(Chili.name(), "Chili")
    assert_equal(Chili.hex(), "#E23080")
    assert_true(ks[9] == Chili)
    assert_true(Cherry == Key(10))
    assert_equal(Cherry.name(), "Cherry")
    assert_equal(Cherry.hex(), "#FF388B")
    assert_true(ks[10] == Cherry)
    assert_true(Tuna == Key(11))
    assert_equal(Tuna.name(), "Tuna")
    assert_equal(Tuna.hex(), "#FF6DAA")
    assert_true(ks[11] == Tuna)
    assert_true(Macaron == Key(12))
    assert_equal(Macaron.name(), "Macaron")
    assert_equal(Macaron.hex(), "#E940B0")
    assert_true(ks[12] == Macaron)
    assert_true(Pony == Key(13))
    assert_equal(Pony.name(), "Pony")
    assert_equal(Pony.hex(), "#FF4FBF")
    assert_true(ks[13] == Pony)
    assert_true(Cheeky == Key(14))
    assert_equal(Cheeky.name(), "Cheeky")
    assert_equal(Cheeky.hex(), "#FF79D0")
    assert_true(ks[14] == Cheeky)
    assert_true(Flamingo == Key(15))
    assert_equal(Flamingo.name(), "Flamingo")
    assert_equal(Flamingo.hex(), "#F947E3")
    assert_true(ks[15] == Flamingo)
    assert_true(Dolly == Key(16))
    assert_equal(Dolly.name(), "Dolly")
    assert_equal(Dolly.hex(), "#FF60FF")
    assert_true(ks[16] == Dolly)
    assert_true(Blush == Key(17))
    assert_equal(Blush.name(), "Blush")
    assert_equal(Blush.hex(), "#FF84FF")
    assert_true(ks[17] == Blush)
    assert_true(Urchin == Key(18))
    assert_equal(Urchin.name(), "Urchin")
    assert_equal(Urchin.hex(), "#C337E0")
    assert_true(ks[18] == Urchin)
    assert_true(Mochi == Key(19))
    assert_equal(Mochi.name(), "Mochi")
    assert_equal(Mochi.hex(), "#EB5DFF")
    assert_true(ks[19] == Mochi)
    assert_true(Lilac == Key(20))
    assert_equal(Lilac.name(), "Lilac")
    assert_equal(Lilac.hex(), "#F379FF")
    assert_true(ks[20] == Lilac)
    assert_true(Prince == Key(21))
    assert_equal(Prince.name(), "Prince")
    assert_equal(Prince.hex(), "#9C35E1")
    assert_true(ks[21] == Prince)
    assert_true(Violet == Key(22))
    assert_equal(Violet.name(), "Violet")
    assert_equal(Violet.hex(), "#C259FF")
    assert_true(ks[22] == Violet)
    assert_true(Mauve == Key(23))
    assert_equal(Mauve.name(), "Mauve")
    assert_equal(Mauve.hex(), "#D46EFF")
    assert_true(ks[23] == Mauve)
    assert_true(Grape == Key(24))
    assert_equal(Grape.name(), "Grape")
    assert_equal(Grape.hex(), "#7134DD")
    assert_true(ks[24] == Grape)
    assert_true(Plum == Key(25))
    assert_equal(Plum.name(), "Plum")
    assert_equal(Plum.hex(), "#9953FF")
    assert_true(ks[25] == Plum)
    assert_true(Orchid == Key(26))
    assert_equal(Orchid.name(), "Orchid")
    assert_equal(Orchid.hex(), "#AD6EFF")
    assert_true(ks[26] == Orchid)
    assert_true(Jelly == Key(27))
    assert_equal(Jelly.name(), "Jelly")
    assert_equal(Jelly.hex(), "#4A30D9")
    assert_true(ks[27] == Jelly)
    assert_true(Charple == Key(28))
    assert_equal(Charple.name(), "Charple")
    assert_equal(Charple.hex(), "#6B50FF")
    assert_true(ks[28] == Charple)
    assert_true(Hazy == Key(29))
    assert_equal(Hazy.name(), "Hazy")
    assert_equal(Hazy.hex(), "#8B75FF")
    assert_true(ks[29] == Hazy)
    assert_true(Ox == Key(30))
    assert_equal(Ox.name(), "Ox")
    assert_equal(Ox.hex(), "#3331B2")
    assert_true(ks[30] == Ox)
    assert_true(Sapphire == Key(31))
    assert_equal(Sapphire.name(), "Sapphire")
    assert_equal(Sapphire.hex(), "#4949FF")
    assert_true(ks[31] == Sapphire)
    assert_true(Guppy == Key(32))
    assert_equal(Guppy.name(), "Guppy")
    assert_equal(Guppy.hex(), "#7272FF")
    assert_true(ks[32] == Guppy)
    assert_true(Oceania == Key(33))
    assert_equal(Oceania.name(), "Oceania")
    assert_equal(Oceania.hex(), "#2B55B3")
    assert_true(ks[33] == Oceania)
    assert_true(Thunder == Key(34))
    assert_equal(Thunder.name(), "Thunder")
    assert_equal(Thunder.hex(), "#4776FF")
    assert_true(ks[34] == Thunder)
    assert_true(Anchovy == Key(35))
    assert_equal(Anchovy.name(), "Anchovy")
    assert_equal(Anchovy.hex(), "#719AFC")
    assert_true(ks[35] == Anchovy)
    assert_true(Damson == Key(36))
    assert_equal(Damson.name(), "Damson")
    assert_equal(Damson.hex(), "#007AB8")
    assert_true(ks[36] == Damson)
    assert_true(Malibu == Key(37))
    assert_equal(Malibu.name(), "Malibu")
    assert_equal(Malibu.hex(), "#00A4FF")
    assert_true(ks[37] == Malibu)
    assert_true(Sardine == Key(38))
    assert_equal(Sardine.name(), "Sardine")
    assert_equal(Sardine.hex(), "#4FBEFE")
    assert_true(ks[38] == Sardine)
    assert_true(Zinc == Key(39))
    assert_equal(Zinc.name(), "Zinc")
    assert_equal(Zinc.hex(), "#10B1AE")
    assert_true(ks[39] == Zinc)
    assert_true(Turtle == Key(40))
    assert_equal(Turtle.name(), "Turtle")
    assert_equal(Turtle.hex(), "#0ADCD9")
    assert_true(ks[40] == Turtle)
    assert_true(Lichen == Key(41))
    assert_equal(Lichen.name(), "Lichen")
    assert_equal(Lichen.hex(), "#5CDFEA")
    assert_true(ks[41] == Lichen)
    assert_true(Guac == Key(42))
    assert_equal(Guac.name(), "Guac")
    assert_equal(Guac.hex(), "#12C78F")
    assert_true(ks[42] == Guac)
    assert_true(Julep == Key(43))
    assert_equal(Julep.name(), "Julep")
    assert_equal(Julep.hex(), "#00FFB2")
    assert_true(ks[43] == Julep)
    assert_true(Bok == Key(44))
    assert_equal(Bok.name(), "Bok")
    assert_equal(Bok.hex(), "#68FFD6")
    assert_true(ks[44] == Bok)
    assert_true(Mustard == Key(45))
    assert_equal(Mustard.name(), "Mustard")
    assert_equal(Mustard.hex(), "#F5EF34")
    assert_true(ks[45] == Mustard)
    assert_true(Citron == Key(46))
    assert_equal(Citron.name(), "Citron")
    assert_equal(Citron.hex(), "#E8FF27")
    assert_true(ks[46] == Citron)
    assert_true(Zest == Key(47))
    assert_equal(Zest.name(), "Zest")
    assert_equal(Zest.hex(), "#E8FE96")
    assert_true(ks[47] == Zest)
    assert_true(Butter == Key(48))
    assert_equal(Butter.name(), "Butter")
    assert_equal(Butter.hex(), "#FFFAF1")
    assert_true(ks[48] == Butter)
    assert_true(Pepper == Key(49))
    assert_equal(Pepper.name(), "Pepper")
    assert_equal(Pepper.hex(), "#201F26")
    assert_true(ks[49] == Pepper)
    assert_true(BBQ == Key(50))
    assert_equal(BBQ.name(), "BBQ")
    assert_equal(BBQ.hex(), "#2D2C36")
    assert_true(ks[50] == BBQ)
    assert_true(Char == Key(51))
    assert_equal(Char.name(), "Char")
    assert_equal(Char.hex(), "#3A3943")
    assert_true(ks[51] == Char)
    assert_true(Iron == Key(52))
    assert_equal(Iron.name(), "Iron")
    assert_equal(Iron.hex(), "#4D4C57")
    assert_true(ks[52] == Iron)
    assert_true(Oyster == Key(53))
    assert_equal(Oyster.name(), "Oyster")
    assert_equal(Oyster.hex(), "#605F6B")
    assert_true(ks[53] == Oyster)
    assert_true(Squid == Key(54))
    assert_equal(Squid.name(), "Squid")
    assert_equal(Squid.hex(), "#858392")
    assert_true(ks[54] == Squid)
    assert_true(Steam == Key(55))
    assert_equal(Steam.name(), "Steam")
    assert_equal(Steam.hex(), "#A2A0AD")
    assert_true(ks[55] == Steam)
    assert_true(Smoke == Key(56))
    assert_equal(Smoke.name(), "Smoke")
    assert_equal(Smoke.hex(), "#BFBCC8")
    assert_true(ks[56] == Smoke)
    assert_true(Steep == Key(57))
    assert_equal(Steep.name(), "Steep")
    assert_equal(Steep.hex(), "#D6D3DC")
    assert_true(ks[57] == Steep)
    assert_true(Sash == Key(58))
    assert_equal(Sash.name(), "Sash")
    assert_equal(Sash.hex(), "#ECEBF0")
    assert_true(ks[58] == Sash)
    assert_true(Salt == Key(59))
    assert_equal(Salt.name(), "Salt")
    assert_equal(Salt.hex(), "#F7F6FB")
    assert_true(ks[59] == Salt)
    assert_true(Soda == Key(60))
    assert_equal(Soda.name(), "Soda")
    assert_equal(Soda.hex(), "#F1F0F5")
    assert_true(ks[60] == Soda)
    assert_true(Darple == Key(61))
    assert_equal(Darple.name(), "Darple")
    assert_equal(Darple.hex(), "#5B40EC")
    assert_true(ks[61] == Darple)
    assert_true(Larple == Key(62))
    assert_equal(Larple.name(), "Larple")
    assert_equal(Larple.hex(), "#7B62FF")
    assert_true(ks[62] == Larple)
    assert_true(Pickle == Key(63))
    assert_equal(Pickle.name(), "Pickle")
    assert_equal(Pickle.hex(), "#00A475")
    assert_true(ks[63] == Pickle)
    assert_true(Gator == Key(64))
    assert_equal(Gator.name(), "Gator")
    assert_equal(Gator.hex(), "#18463D")
    assert_true(ks[64] == Gator)
    assert_true(Spinach == Key(65))
    assert_equal(Spinach.name(), "Spinach")
    assert_equal(Spinach.hex(), "#1C3634")
    assert_true(ks[65] == Spinach)
    assert_true(Pom == Key(66))
    assert_equal(Pom.name(), "Pom")
    assert_equal(Pom.hex(), "#AB2454")
    assert_true(ks[66] == Pom)
    assert_true(Steak == Key(67))
    assert_equal(Steak.name(), "Steak")
    assert_equal(Steak.hex(), "#582238")
    assert_true(ks[67] == Steak)
    assert_true(Toast == Key(68))
    assert_equal(Toast.name(), "Toast")
    assert_equal(Toast.hex(), "#412130")
    assert_true(ks[68] == Toast)
    assert_true(Ice == Key(69))
    assert_equal(Ice.name(), "Ice")
    assert_equal(Ice.hex(), "#00FFFC")
    assert_true(ks[69] == Ice)
    assert_true(Pinxy == Key(70))
    assert_equal(Pinxy.name(), "Pinxy")
    assert_equal(Pinxy.hex(), "#FF73FF")
    assert_true(ks[70] == Pinxy)
    assert_true(Minty == Key(71))
    assert_equal(Minty.name(), "Minty")
    assert_equal(Minty.hex(), "#00FFD7")
    assert_true(ks[71] == Minty)
    assert_true(Tahini == Key(72))
    assert_equal(Tahini.name(), "Tahini")
    assert_equal(Tahini.hex(), "#A67F6C")
    assert_true(ks[72] == Tahini)
    assert_true(Tandoor == Key(73))
    assert_equal(Tandoor.name(), "Tandoor")
    assert_equal(Tandoor.hex(), "#D9825E")
    assert_true(ks[73] == Tandoor)
    assert_true(Bisque == Key(74))
    assert_equal(Bisque.name(), "Bisque")
    assert_equal(Bisque.hex(), "#D99A86")
    assert_true(ks[74] == Bisque)
    assert_true(Mojito == Key(75))
    assert_equal(Mojito.name(), "Mojito")
    assert_equal(Mojito.hex(), "#4EBEA0")
    assert_true(ks[75] == Mojito)
    assert_true(Dew == Key(76))
    assert_equal(Dew.name(), "Dew")
    assert_equal(Dew.hex(), "#A8DCD0")
    assert_true(ks[76] == Dew)
    assert_true(Guava == Key(77))
    assert_equal(Guava.name(), "Guava")
    assert_equal(Guava.hex(), "#C36789")
    assert_true(ks[77] == Guava)
    assert_true(Sakura == Key(78))
    assert_equal(Sakura.name(), "Sakura")
    assert_equal(Sakura.hex(), "#DFB3C6")
    assert_true(ks[78] == Sakura)
    assert_true(Charcoal == Key(51) and Charcoal.name() == "Char")
    assert_true(Ash == Key(58) and Ash.name() == "Sash")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
