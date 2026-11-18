"""GENERATED FILE — do not edit by hand.

CharmTone palette tables for tui.tone (task W2.1, spec 07-tone.md).
TONE-002: each key's sRGB value packed 0xRRGGBB (alpha 0xFF), and
TONE-003: each key's canonical name, in upstream iota order 0..78.

Regenerate with `python3 tools/tone/gen_tables.py gen` (the generator
self-validates every source row before emitting). Sources: the committed
D16 goldens under tests/goldens/tone/, generated from upstream
charm.land/tone@cebf5ba72409dd71f8507d5808a92047e591e099 by
tests/goldens/gen/cmd/tone.
"""


def _name(i: Int) -> String:
    """Canonical name of key i (TONE-003); "" outside 0..78 (TONE-010)."""
    if i == 0:
        return "Cumin"
    if i == 1:
        return "Tang"
    if i == 2:
        return "Yam"
    if i == 3:
        return "Paprika"
    if i == 4:
        return "Bengal"
    if i == 5:
        return "Uni"
    if i == 6:
        return "Sriracha"
    if i == 7:
        return "Coral"
    if i == 8:
        return "Salmon"
    if i == 9:
        return "Chili"
    if i == 10:
        return "Cherry"
    if i == 11:
        return "Tuna"
    if i == 12:
        return "Macaron"
    if i == 13:
        return "Pony"
    if i == 14:
        return "Cheeky"
    if i == 15:
        return "Flamingo"
    if i == 16:
        return "Dolly"
    if i == 17:
        return "Blush"
    if i == 18:
        return "Urchin"
    if i == 19:
        return "Mochi"
    if i == 20:
        return "Lilac"
    if i == 21:
        return "Prince"
    if i == 22:
        return "Violet"
    if i == 23:
        return "Mauve"
    if i == 24:
        return "Grape"
    if i == 25:
        return "Plum"
    if i == 26:
        return "Orchid"
    if i == 27:
        return "Jelly"
    if i == 28:
        return "Charple"
    if i == 29:
        return "Hazy"
    if i == 30:
        return "Ox"
    if i == 31:
        return "Sapphire"
    if i == 32:
        return "Guppy"
    if i == 33:
        return "Oceania"
    if i == 34:
        return "Thunder"
    if i == 35:
        return "Anchovy"
    if i == 36:
        return "Damson"
    if i == 37:
        return "Malibu"
    if i == 38:
        return "Sardine"
    if i == 39:
        return "Zinc"
    if i == 40:
        return "Turtle"
    if i == 41:
        return "Lichen"
    if i == 42:
        return "Guac"
    if i == 43:
        return "Julep"
    if i == 44:
        return "Bok"
    if i == 45:
        return "Mustard"
    if i == 46:
        return "Citron"
    if i == 47:
        return "Zest"
    if i == 48:
        return "Butter"
    if i == 49:
        return "Pepper"
    if i == 50:
        return "BBQ"
    if i == 51:
        return "Char"
    if i == 52:
        return "Iron"
    if i == 53:
        return "Oyster"
    if i == 54:
        return "Squid"
    if i == 55:
        return "Steam"
    if i == 56:
        return "Smoke"
    if i == 57:
        return "Steep"
    if i == 58:
        return "Sash"
    if i == 59:
        return "Salt"
    if i == 60:
        return "Soda"
    if i == 61:
        return "Darple"
    if i == 62:
        return "Larple"
    if i == 63:
        return "Pickle"
    if i == 64:
        return "Gator"
    if i == 65:
        return "Spinach"
    if i == 66:
        return "Pom"
    if i == 67:
        return "Steak"
    if i == 68:
        return "Toast"
    if i == 69:
        return "Ice"
    if i == 70:
        return "Pinxy"
    if i == 71:
        return "Minty"
    if i == 72:
        return "Tahini"
    if i == 73:
        return "Tandoor"
    if i == 74:
        return "Bisque"
    if i == 75:
        return "Mojito"
    if i == 76:
        return "Dew"
    if i == 77:
        return "Guava"
    if i == 78:
        return "Sakura"
    return ""


def _rgb(i: Int) -> UInt32:
    """sRGB value of key i packed 0xRRGGBB (TONE-002); 0 outside 0..78.

    Callers must reject invalid keys before use (Go panics; we raise).
    """
    if i == 0:
        return 0xBF976F
    if i == 1:
        return 0xFF985A
    if i == 2:
        return 0xFFB587
    if i == 3:
        return 0xD36C64
    if i == 4:
        return 0xFF6E63
    if i == 5:
        return 0xFF937D
    if i == 6:
        return 0xEB4268
    if i == 7:
        return 0xFF577D
    if i == 8:
        return 0xFF7F90
    if i == 9:
        return 0xE23080
    if i == 10:
        return 0xFF388B
    if i == 11:
        return 0xFF6DAA
    if i == 12:
        return 0xE940B0
    if i == 13:
        return 0xFF4FBF
    if i == 14:
        return 0xFF79D0
    if i == 15:
        return 0xF947E3
    if i == 16:
        return 0xFF60FF
    if i == 17:
        return 0xFF84FF
    if i == 18:
        return 0xC337E0
    if i == 19:
        return 0xEB5DFF
    if i == 20:
        return 0xF379FF
    if i == 21:
        return 0x9C35E1
    if i == 22:
        return 0xC259FF
    if i == 23:
        return 0xD46EFF
    if i == 24:
        return 0x7134DD
    if i == 25:
        return 0x9953FF
    if i == 26:
        return 0xAD6EFF
    if i == 27:
        return 0x4A30D9
    if i == 28:
        return 0x6B50FF
    if i == 29:
        return 0x8B75FF
    if i == 30:
        return 0x3331B2
    if i == 31:
        return 0x4949FF
    if i == 32:
        return 0x7272FF
    if i == 33:
        return 0x2B55B3
    if i == 34:
        return 0x4776FF
    if i == 35:
        return 0x719AFC
    if i == 36:
        return 0x007AB8
    if i == 37:
        return 0x00A4FF
    if i == 38:
        return 0x4FBEFE
    if i == 39:
        return 0x10B1AE
    if i == 40:
        return 0x0ADCD9
    if i == 41:
        return 0x5CDFEA
    if i == 42:
        return 0x12C78F
    if i == 43:
        return 0x00FFB2
    if i == 44:
        return 0x68FFD6
    if i == 45:
        return 0xF5EF34
    if i == 46:
        return 0xE8FF27
    if i == 47:
        return 0xE8FE96
    if i == 48:
        return 0xFFFAF1
    if i == 49:
        return 0x201F26
    if i == 50:
        return 0x2D2C36
    if i == 51:
        return 0x3A3943
    if i == 52:
        return 0x4D4C57
    if i == 53:
        return 0x605F6B
    if i == 54:
        return 0x858392
    if i == 55:
        return 0xA2A0AD
    if i == 56:
        return 0xBFBCC8
    if i == 57:
        return 0xD6D3DC
    if i == 58:
        return 0xECEBF0
    if i == 59:
        return 0xF7F6FB
    if i == 60:
        return 0xF1F0F5
    if i == 61:
        return 0x5B40EC
    if i == 62:
        return 0x7B62FF
    if i == 63:
        return 0x00A475
    if i == 64:
        return 0x18463D
    if i == 65:
        return 0x1C3634
    if i == 66:
        return 0xAB2454
    if i == 67:
        return 0x582238
    if i == 68:
        return 0x412130
    if i == 69:
        return 0x00FFFC
    if i == 70:
        return 0xFF73FF
    if i == 71:
        return 0x00FFD7
    if i == 72:
        return 0xA67F6C
    if i == 73:
        return 0xD9825E
    if i == 74:
        return 0xD99A86
    if i == 75:
        return 0x4EBEA0
    if i == 76:
        return 0xA8DCD0
    if i == 77:
        return 0xC36789
    if i == 78:
        return 0xDFB3C6
    return 0
