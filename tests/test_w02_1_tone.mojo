"""W2.1 tests — the tone palette, lookups, groups and the tone CLI
(spec 07-tone.md; upstream charm.land/tone@cebf5ba read for behaviour).

Requirement IDs covered here (each also appears in the test names below):

- TONE-001..TONE-005  palette data, append-only values, aliases
  (the per-constant checks live in the generated
  tests/test_w02_1_tone_constants.mojo)
- TONE-010..TONE-013  String/Hex/RGBA on valid and invalid keys
- TONE-020..TONE-025  Keys/Spectrum/Neutrals/Charples/Additions/Deletions
- TONE-030..TONE-036  the eight group predicates, including invalid keys
- TONE-040..TONE-045  NameFromHex reverse lookup, round trip, aliases
- TONE-060, TONE-061  charmtone css/scss/vim output

Not this task's: TONE-050..TONE-053 (Key -> style.Color wiring) and
TONE-063 (monokai_spectrum) are W2.10; TONE-062 (palette guide CLI) is
deferred to elviskahoro/tui#74, blocked on the tui.style layer. The
byte-exact CLI golden comparison runs end to end in scripts/test.sh
(build/charmtone css|scss|vim | cmp tests/goldens/tone/cli/*.golden).
"""

from std.testing import TestSuite, assert_equal, assert_true
from std.collections import List

from tui.tone import (
    Key,
    keys,
    spectrum,
    neutrals,
    charples,
    additions,
    deletions,
    name_from_hex,
    render_css,
    render_scss,
    render_vim,
)

from tests.tone_golden_data import (
    GOLDEN_CSS,
    GOLDEN_SCSS,
    GOLDEN_VIM,
    golden_additions,
    golden_aliases,
    golden_charples,
    golden_deletions,
    golden_invalid,
    golden_keys,
    golden_keys_group,
    golden_name_from_hex,
    golden_neutrals,
    golden_predicates,
    golden_spectrum,
)


def test_w02_1_tone_001_002_003_011_013_palette_matches_golden() raises:
    # TONE-001: exactly 79 keys, numeric order 0..78; TONE-002: sRGB values;
    # TONE-003: canonical names; TONE-011: Hex(); TONE-013: port of upstream
    # TestValidateHexes — every hex is '#' + six hex digits.
    var rows = golden_keys()
    var ks = keys()
    assert_equal(len(ks), 79)
    assert_equal(len(rows), 79)
    var i = 0
    while i < 79:
        var k = ks[i]
        assert_equal(k.value, rows[i].value)  # Keys() is iota order (TONE-004)
        assert_true(k.is_valid())
        assert_true(k.name() == rows[i].name, "name mismatch at " + String(i))
        assert_true(k.hex() == rows[i].hex, "hex mismatch at " + String(i))
        # TONE-013 (TestValidateHexes): len 7, leading '#', six hex digits.
        assert_equal(rows[i].hex.byte_length(), 7)
        assert_true(rows[i].hex[byte=0] == "#")
        var digits = 0
        for byte in rows[i].hex.bytes():
            var v = Int(byte)
            if (v >= 48 and v <= 57) or (v >= 65 and v <= 70):  # 0-9, A-F
                digits += 1
        assert_equal(digits, 6)
        i += 1


def test_w02_1_tone_012_rgba16_and_rgb_semantics() raises:
    # TONE-012: Go color.Color semantics — each 8-bit channel c widened to
    # c * 0x101, alpha 0xFFFF — against the palette.json golden; and the
    # 8-bit channels (TONE-002) round trip through the hex value.
    var rows = golden_keys()
    var i = 0
    while i < 79:
        var k = Key(rows[i].value)
        var rgba = k.rgba16()
        assert_equal(Int(rgba[0]), rows[i].r16)
        assert_equal(Int(rgba[1]), rows[i].g16)
        assert_equal(Int(rgba[2]), rows[i].b16)
        assert_equal(Int(rgba[3]), rows[i].a16)
        assert_equal(Int(rgba[3]), 0xFFFF)
        var rgb8 = k.rgb()
        assert_equal(Int(rgb8[0]), Int(rgba[0] // 0x101))
        assert_equal(Int(rgb8[1]), Int(rgba[1] // 0x101))
        assert_equal(Int(rgb8[2]), Int(rgba[2] // 0x101))
        i += 1


def test_w02_1_tone_010_011_012_036_invalid_keys() raises:
    # TONE-010: String() is "" (no panic); TONE-011/TONE-012: Hex()/RGBA()
    # fail with Go's panic text; TONE-036: predicates all False.
    var cases = golden_invalid()
    var i = 0
    while i < len(cases):
        var value = cases[i].value
        var k = Key(value)
        assert_true(not k.is_valid())
        assert_true(k.name() == "")
        assert_true(not k.is_spectrum())
        assert_true(not k.is_neutral())
        assert_true(not k.is_charple())
        assert_true(not k.is_addition())
        assert_true(not k.is_deletion())
        assert_true(not k.is_primary())
        assert_true(not k.is_secondary())
        assert_true(not k.is_tertiary())
        var raised_hex = False
        var hex_msg = String()
        try:
            _ = k.hex()
        except e:
            raised_hex = True
            hex_msg = String(e)
        assert_true(raised_hex, "hex() must raise for " + String(value))
        assert_true(
            hex_msg == cases[i].hex_panic,
            "hex() error text mismatch for " + String(value),
        )
        var raised_rgba = False
        var rgba_msg = String()
        try:
            _ = k.rgba16()
        except e:
            raised_rgba = True
            rgba_msg = String(e)
        assert_true(raised_rgba, "rgba16() must raise for " + String(value))
        assert_true(rgba_msg == cases[i].hex_panic, "rgba16() error text mismatch")
        i += 1


def _check_listing(
    name: String, got: List[Key], want_values: List[Int], want_names: List[String]
) raises:
    assert_equal(len(got), len(want_values), name + ": listing length")
    var i = 0
    while i < len(got):
        assert_equal(got[i].value, want_values[i], name + ": value at " + String(i))
        assert_true(got[i].name() == want_names[i], name + ": name at " + String(i))
        i += 1


def test_w02_1_tone_020_keys_listing() raises:
    # TONE-020: all 79 keys, numeric order 0..78 (append-only, TONE-004),
    # a fresh list each call.
    var want = golden_keys_group()
    var first = keys()
    _check_listing("Keys()", first, want.values, want.names)
    # A fresh list each call: mutating one result must not leak into the next.
    first.append(Key(999))
    var second = keys()
    assert_equal(len(second), 79)
    var i = 0
    while i < 79:
        assert_equal(second[i].value, i)  # 0..78, no gaps (TONE-004)
        i += 1


def test_w02_1_tone_021_spectrum_listing() raises:
    # TONE-021: Tahini, Tandoor, Bisque, then Cumin..Zest (51 keys); Butter,
    # neutrals, Darple/Larple, diff-only colors and Ice/Pinxy/Minty excluded.
    var want = golden_spectrum()
    var spec = spectrum()
    _check_listing("Spectrum()", spec, want.values, want.names)
    assert_equal(len(spec), 51)
    var saw_butter = False
    for k in spec:
        if k.value == 48:  # Butter
            saw_butter = True
    assert_true(not saw_butter, "Butter must not be in Spectrum()")


def test_w02_1_tone_022_neutrals_listing() raises:
    # TONE-022: Pepper, BBQ, Char, Iron, Oyster, Squid, Steam, Smoke, Steep,
    # Sash, Salt, Soda — in that order.
    var want = golden_neutrals()
    _check_listing("Neutrals()", neutrals(), want.values, want.names)
    assert_equal(len(neutrals()), 12)


def test_w02_1_tone_023_charples_listing() raises:
    # TONE-023: Jelly, Darple, Charple, Larple, Hazy (dark to light).
    var want = golden_charples()
    _check_listing("Charples()", charples(), want.values, want.names)
    assert_equal(len(charples()), 5)


def test_w02_1_tone_024_additions_listing() raises:
    # TONE-024: Spinach, Gator, Pickle, Julep, Mojito, Dew.
    var want = golden_additions()
    _check_listing("Additions()", additions(), want.values, want.names)
    assert_equal(len(additions()), 6)


def test_w02_1_tone_025_deletions_listing() raises:
    # TONE-025: Toast, Steak, Pom, Cherry, Guava, Sakura.
    var want = golden_deletions()
    _check_listing("Deletions()", deletions(), want.values, want.names)
    assert_equal(len(deletions()), 6)


def test_w02_1_tone_030_to_035_predicate_matrix() raises:
    # TONE-030..TONE-035: the 79 x 8 predicates.tsv golden matrix (which the
    # generator already cross-checked against the spec-pinned sets).
    var rows = golden_predicates()
    assert_equal(len(rows), 79)
    var i = 0
    while i < 79:
        var k = Key(rows[i].value)
        assert_equal(k.is_spectrum(), rows[i].is_spectrum)
        assert_equal(k.is_neutral(), rows[i].is_neutral)
        assert_equal(k.is_charple(), rows[i].is_charple)
        assert_equal(k.is_addition(), rows[i].is_addition)
        assert_equal(k.is_deletion(), rows[i].is_deletion)
        assert_equal(k.is_primary(), rows[i].is_primary)
        assert_equal(k.is_secondary(), rows[i].is_secondary)
        assert_equal(k.is_tertiary(), rows[i].is_tertiary)
        i += 1
    # TONE-035: IsTertiary == IsSecondary (deprecated), spot-checked.
    assert_true(Key(5).is_tertiary() and Key(5).is_secondary())  # Uni
    assert_true(not Key(0).is_tertiary() and not Key(0).is_secondary())


def test_w02_1_tone_040_to_045_name_from_hex() raises:
    # TONE-040, TONE-041, TONE-042, TONE-044: the 180 name_from_hex.json golden cases —
    # canonical match, case-insensitive, '#'+exactly 6 bytes required,
    # unmatched hex "".
    var cases = golden_name_from_hex()
    var i = 0
    while i < len(cases):
        var got = name_from_hex(cases[i].input)
        assert_true(
            got == cases[i].output,
            "name_from_hex("
            + cases[i].input
            + ") -> "
            + got
            + ", want "
            + cases[i].output,
        )
        i += 1
    # TONE-043: round trip for every key (needs all 79 hexes unique).
    var ks = keys()
    var j = 0
    while j < 79:
        assert_true(
            name_from_hex(ks[j].hex()) == ks[j].name(),
            "round trip failed for " + ks[j].name(),
        )
        j += 1
    # TONE-045: aliases resolve to the new names, never Charcoal/Ash.
    var aliases = golden_aliases()
    var m = 0
    while m < len(aliases):
        assert_true(
            name_from_hex(aliases[m].hex) == aliases[m].name_from_hex,
            "alias reverse lookup mismatch for " + aliases[m].alias,
        )
        m += 1
    # TONE-041 edge cases straight from the upstream test.
    assert_true(name_from_hex("#FFF") == "")
    assert_true(name_from_hex("") == "")
    assert_true(name_from_hex("not-a-hex") == "")
    assert_true(name_from_hex("#000000") == "")  # TONE-042
    assert_true(name_from_hex("#FFFFFF") == "")


def test_w02_1_tone_060_061_cli_renderers() raises:
    # TONE-060: css custom properties; TONE-061: scss variables and vim
    # colorscheme — per key in Keys() order, name lowercased. Compared to
    # the embedded goldens here; scripts/test.sh compares the built binary's
    # stdout byte for byte against tests/goldens/tone/cli/*.golden.
    assert_true(render_css() == GOLDEN_CSS, "css output mismatch")
    assert_true(render_scss() == GOLDEN_SCSS, "scss output mismatch")
    assert_true(render_vim() == GOLDEN_VIM, "vim output mismatch")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
