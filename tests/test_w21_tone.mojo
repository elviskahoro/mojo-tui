"""W2.1 tone tests (07-tone.md; TONE-001..TONE-013, TONE-020..TONE-036,
TONE-040..TONE-045, TONE-060, TONE-061, TONE-063, TONE-053).

Golden sources (byte exact, D16):
- tests/goldens/tone/palette.tsv, palette.json, groups.json, predicates.tsv,
  aliases.json, invalid.json, name_from_hex.json
- tests/goldens/tone/cli/css.golden, scss.golden, vim.golden
- tests/goldens/tone/blend/blend1d.json (keys as Blend1D stops, TONE-053)

TONE-050..TONE-052 (keys in every style colour slot, SGR output,
downsampling) and TONE-062 (the palette-guide default command) need the
style render pipeline (W2.4/W2.5/W2.10); their committed goldens
(tests/goldens/tone/style/*.golden, blend/bars.*.golden,
cli/guide.*.golden) are listed as missing coverage in the task summary.
"""

from std.testing import TestSuite, assert_equal, assert_true
from std.collections import List, Optional

from tests.goldens import Json, parse_json_file, read_file_string, read_tsv, split_lines

from tui.style.color import Color
from tui.style.blending import blend_1d
from tui.tone.cli import monokai_spectrum, render_css, render_scss, render_vim
from tui.tone.key import (
    KEY_ASH,
    KEY_BOK,
    KEY_BUTTER,
    KEY_CHAR,
    KEY_CHARCOAL,
    KEY_CHARPLE,
    KEY_CHERRY,
    KEY_CUMIN,
    KEY_JULEP,
    KEY_PEPPER,
    KEY_SAKURA,
    KEY_SASH,
    KEY_ZEST,
    Key,
    additions,
    charples,
    deletions,
    keys,
    name_from_hex,
    neutrals,
    spectrum,
)


def _hex_of(k: Key) raises -> String:
    return k.hex()


def test_w21_tone_001_003_palette_golden() raises:
    # TONE-001/002/003/011/013: value, name and hex per key, byte exact.
    var rows = read_tsv("tests/goldens/tone/palette.tsv")
    assert_equal(len(rows), 79)
    var all = keys()
    assert_equal(len(all), 79)
    var i = 0
    while i < 79:
        assert_equal(Int(all[i].value), _atoi(rows[i][0]))
        assert_equal(all[i].name(), rows[i][1])
        assert_equal(all[i].hex(), rows[i][2])
        assert_equal(all[i].hex().byte_length(), 7)
        i += 1


def test_w21_tone_012_palette_json_rgba16() raises:
    # TONE-012: Go color.Color RGBA semantics per key.
    var doc = parse_json_file("tests/goldens/tone/palette.json")
    for entry in doc.elements():
        var k = Key(entry["value"].to_int())
        var got = k.rgba16()
        var want = entry["rgba16"]
        assert_equal(Int(got[0]), want[0].to_int())
        assert_equal(Int(got[1]), want[1].to_int())
        assert_equal(Int(got[2]), want[2].to_int())
        assert_equal(Int(got[3]), want[3].to_int())


def test_w21_tone_020_025_groups_golden() raises:
    # TONE-020..TONE-025: exact listing sequences.
    var doc = parse_json_file("tests/goldens/tone/groups.json")
    _check_listing(keys(), doc, "keys")
    _check_listing(spectrum(), doc, "spectrum")
    _check_listing(neutrals(), doc, "neutrals")
    _check_listing(charples(), doc, "charples")
    _check_listing(additions(), doc, "additions")
    _check_listing(deletions(), doc, "deletions")


def _check_listing(got: List[Key], doc: Json, field: String) raises:
    var expected = doc[field]["values"]
    assert_equal(len(got), expected.len())
    var i = 0
    while i < len(got):
        assert_equal(Int(got[i].value), expected[i].to_int())
        i += 1


def test_w21_tone_030_036_predicates_golden() raises:
    # TONE-030..TONE-036: the 79 x 8 predicate matrix.
    var rows = read_tsv("tests/goldens/tone/predicates.tsv")
    assert_equal(len(rows), 80)  # header + 79
    var i = 1
    while i < 80:
        var k = Key(_atoi(rows[i][0]))
        assert_equal(k.name(), rows[i][1])
        assert_equal(k.is_spectrum(), rows[i][2] == "true")
        assert_equal(k.is_neutral(), rows[i][3] == "true")
        assert_equal(k.is_charple(), rows[i][4] == "true")
        assert_equal(k.is_addition(), rows[i][5] == "true")
        assert_equal(k.is_deletion(), rows[i][6] == "true")
        assert_equal(k.is_primary(), rows[i][7] == "true")
        assert_equal(k.is_secondary(), rows[i][8] == "true")
        assert_equal(k.is_tertiary(), rows[i][9] == "true")
        i += 1


def test_w21_tone_010_011_012_036_invalid_keys() raises:
    # TONE-010: String() of out-of-range keys is ""; TONE-011/012: Hex()
    # and RGBA() raise; TONE-036: predicates return false.
    var doc = parse_json_file("tests/goldens/tone/invalid.json")
    for entry in doc.elements():
        var v = entry["value"].to_int()
        var k = Key(v)
        assert_equal(k.name(), "")
        var raised_hex = False
        try:
            _ = k.hex()
        except e:
            raised_hex = True
            assert_equal(
                String(e), "invalid color key " + String(v)
            )
        assert_true(raised_hex)
        var raised_rgba = False
        try:
            _ = k.rgba16()
        except e:
            raised_rgba = True
        assert_true(raised_rgba)
        var predicates = entry["predicates"]
        assert_equal(
            k.is_spectrum(), predicates["IsSpectrum"].to_bool()
        )
        assert_equal(
            k.is_neutral(), predicates["IsNeutral"].to_bool()
        )
        assert_equal(
            k.is_charple(), predicates["IsCharple"].to_bool()
        )
        assert_equal(
            k.is_addition(), predicates["IsAddition"].to_bool()
        )
        assert_equal(
            k.is_deletion(), predicates["IsDeletion"].to_bool()
        )
        assert_equal(
            k.is_primary(), predicates["IsPrimary"].to_bool()
        )
        assert_equal(
            k.is_secondary(), predicates["IsSecondary"].to_bool()
        )
        assert_equal(
            k.is_tertiary(), predicates["IsTertiary"].to_bool()
        )


def test_w21_tone_005_045_aliases() raises:
    # TONE-005/TONE-045: Charcoal == Char, Ash == Sash; lookups return the
    # new names.
    assert_true(KEY_CHARCOAL == KEY_CHAR)
    assert_true(KEY_ASH == KEY_SASH)
    assert_equal(KEY_CHARCOAL.name(), "Char")
    assert_equal(KEY_ASH.name(), "Sash")
    var doc = parse_json_file("tests/goldens/tone/aliases.json")
    for entry in doc.elements():
        var alias = Key(entry["value"].to_int())
        assert_equal(alias.name(), entry["string"].to_string())
        assert_equal(alias.hex(), entry["hex"].to_string())
        assert_equal(
            name_from_hex(entry["hex"].to_string()),
            entry["name_from_hex"].to_string(),
        )


def test_w21_tone_040_044_name_from_hex_golden() raises:
    # TONE-040..TONE-044: reverse lookup pinned by the golden.
    var doc = parse_json_file("tests/goldens/tone/name_from_hex.json")
    for entry in doc.elements():
        assert_equal(
            name_from_hex(entry["input"].to_string()),
            entry["output"].to_string(),
        )


def test_w21_tone_043_round_trip() raises:
    # TONE-043: for every key, NameFromHex(k.Hex()) == k.String().
    for k in keys():
        assert_equal(name_from_hex(k.hex()), k.name())


def test_w21_tone_060_061_cli_goldens() raises:
    # TONE-060/TONE-061: css/scss/vim output, byte exact.
    _assert_bytes("tests/goldens/tone/cli/css.golden", render_css())
    _assert_bytes("tests/goldens/tone/cli/scss.golden", render_scss())
    _assert_bytes("tests/goldens/tone/cli/vim.golden", render_vim())


def _assert_bytes(path: String, got: String) raises:
    var want = read_file_string(path)
    var want_lines = split_lines(want)
    var got_lines = split_lines(got)
    assert_equal(len(got_lines), len(want_lines))
    var i = 0
    while i < len(want_lines):
        assert_equal(got_lines[i], want_lines[i])
        i += 1


def test_w21_tone_063_monokai_spectrum() raises:
    # TONE-063: the default palette role values match README D8.
    var p = monokai_spectrum()
    assert_equal(p.background, "#222222")
    assert_equal(p.foreground, "#f7f1ff")
    assert_equal(p.red, "#fc618d")
    assert_equal(p.orange, "#fd9353")
    assert_equal(p.yellow, "#fce566")
    assert_equal(p.green, "#7bd88f")
    assert_equal(p.blue, "#5ad4e6")
    assert_equal(p.purple, "#948ae3")
    assert_equal(p.dimmed, "#8b888f")
    assert_equal(p.gray, "#69676c")


def test_w21_tone_053_blend1d_with_keys() raises:
    # TONE-053: keys are usable as Blend1D stops (ColorLike); the spec's
    # example 4-step Hazy->Blush blend matches the committed blend1d golden.
    var stops = List[Optional[Key]]()
    stops.append(Optional[Key](Key(29)))  # Hazy
    stops.append(Optional[Key](Key(17)))  # Blush
    var steps = 4
    var result = blend_1d(steps, stops)
    assert_equal(len(result), 4)
    var doc = parse_json_file("tests/goldens/tone/blend/blend1d.json")
    var expected: Optional[Json] = None
    for entry in doc.elements():
        if entry["steps"].to_int() == 4:
            if entry["stops"][0].to_string() == "Hazy":
                expected = Optional[Json](entry["hex"])
                break
    assert_true(expected != None)
    var i = 0
    while i < 4:
        assert_equal(
            "#" + _upper_hex(result[i].value()),
            expected.value()[i].to_string(),
        )
        i += 1
    # key -> color is 24-bit RGB (TONE-051 conversion basis)
    var c = KEY_CHARPLE.to_color()
    assert_equal(c.kind_name(), "RGBColor")
    assert_equal(c.hex(), "#6b50ff")


def _upper_hex(c: Color) -> String:
    var rgba = c.rgba16()
    return (
        _hx(UInt8(rgba[0] >> 8)) + _hx(UInt8(rgba[1] >> 8)) + _hx(UInt8(rgba[2] >> 8))
    )


def _hx(v: UInt8) -> String:
    return _dig(Int(v >> 4)) + _dig(Int(v & 0xF))


def _dig(v: Int) -> String:
    if v < 10:
        return String(Codepoint(unsafe_unchecked_codepoint=UInt32(48 + v)))
    return String(Codepoint(unsafe_unchecked_codepoint=UInt32(55 + v)))


def _atoi(s: String) raises -> Int:
    var out = 0
    var neg = False
    var b = List[UInt8]()
    for x in s.bytes():
        b.append(x)
    var i = 0
    if len(b) > 0 and b[0] == UInt8(ord("-")):
        neg = True
        i = 1
    while i < len(b):
        out = out * 10 + Int(b[i] - UInt8(ord("0")))
        i += 1
    if neg:
        return -out
    return out


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
