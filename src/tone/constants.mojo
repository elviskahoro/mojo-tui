"""GENERATED FILE — do not edit by hand.

The 79 CharmTone key constants for tui.tone (task W2.1, spec 07-tone.md).
TONE-001: numeric values equal upstream's iota, 0 (Cumin) .. 78 (Sakura),
append-only for stability (TONE-004). TONE-005: deprecated aliases
Charcoal == Char and Ash == Sash (same numeric value, so name() and
NameFromHex resolve to the new names).

Regenerate with `python3 tools/tone/gen_tables.py gen` (the generator
self-validates every source row before emitting). Sources: the committed
D16 goldens under tests/goldens/tone/, generated from upstream
charm.land/tone@cebf5ba72409dd71f8507d5808a92047e591e099 by
tests/goldens/gen/cmd/tone.
"""

from tui.tone.key import Key

comptime Cumin = Key(0)
comptime Tang = Key(1)
comptime Yam = Key(2)
comptime Paprika = Key(3)
comptime Bengal = Key(4)
comptime Uni = Key(5)
comptime Sriracha = Key(6)
comptime Coral = Key(7)
comptime Salmon = Key(8)
comptime Chili = Key(9)
comptime Cherry = Key(10)
comptime Tuna = Key(11)
comptime Macaron = Key(12)
comptime Pony = Key(13)
comptime Cheeky = Key(14)
comptime Flamingo = Key(15)
comptime Dolly = Key(16)
comptime Blush = Key(17)
comptime Urchin = Key(18)
comptime Mochi = Key(19)
comptime Lilac = Key(20)
comptime Prince = Key(21)
comptime Violet = Key(22)
comptime Mauve = Key(23)
comptime Grape = Key(24)
comptime Plum = Key(25)
comptime Orchid = Key(26)
comptime Jelly = Key(27)
comptime Charple = Key(28)
comptime Hazy = Key(29)
comptime Ox = Key(30)
comptime Sapphire = Key(31)
comptime Guppy = Key(32)
comptime Oceania = Key(33)
comptime Thunder = Key(34)
comptime Anchovy = Key(35)
comptime Damson = Key(36)
comptime Malibu = Key(37)
comptime Sardine = Key(38)
comptime Zinc = Key(39)
comptime Turtle = Key(40)
comptime Lichen = Key(41)
comptime Guac = Key(42)
comptime Julep = Key(43)
comptime Bok = Key(44)
comptime Mustard = Key(45)
comptime Citron = Key(46)
comptime Zest = Key(47)
comptime Butter = Key(48)
comptime Pepper = Key(49)
comptime BBQ = Key(50)
comptime Char = Key(51)
comptime Iron = Key(52)
comptime Oyster = Key(53)
comptime Squid = Key(54)
comptime Steam = Key(55)
comptime Smoke = Key(56)
comptime Steep = Key(57)
comptime Sash = Key(58)
comptime Salt = Key(59)
comptime Soda = Key(60)
comptime Darple = Key(61)
comptime Larple = Key(62)
comptime Pickle = Key(63)
comptime Gator = Key(64)
comptime Spinach = Key(65)
comptime Pom = Key(66)
comptime Steak = Key(67)
comptime Toast = Key(68)
comptime Ice = Key(69)
comptime Pinxy = Key(70)
comptime Minty = Key(71)
comptime Tahini = Key(72)
comptime Tandoor = Key(73)
comptime Bisque = Key(74)
comptime Mojito = Key(75)
comptime Dew = Key(76)
comptime Guava = Key(77)
comptime Sakura = Key(78)

# Deprecated aliases (TONE-005): Charcoal was renamed to Char, Ash to Sash.
comptime Charcoal = Char
comptime Ash = Sash
