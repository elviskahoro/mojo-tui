"""W2.10 tests — tone keys wired into style.Color, and monokai_spectrum
(spec 07-tone.md §4 "Integration with styles" and TONE-063). Upstream
charm.land/tone@cebf5ba and lipgloss v2 colour.go/blending.go are read
for behaviour only.

Requirement IDs covered here (each also appears in the test names):

- TONE-050  keys accepted wherever the style layer takes a colour
  without call-site conversion: blend stops and the W2.2 utilities
  today; the Style setter slots named by TONE-050 (foreground,
  background, underline colour, border colours, margin background) get
  the same overload pattern when they land (W2.4/W2.6).
- TONE-051  Key -> Color == Color("#RRGGBB") of the key's hex, pinned at
  the value level for all 79 keys plus the spec's Charple example; the
  SGR byte goldens (tests/goldens/tone/style/fg_charple.*,
  all_keys.*, all_slots.*) run with the W2.5 render pipeline.
- TONE-052  downsampling stays in the style/output layer (W2.3): tone
  carries no per-profile fallbacks — a key converts to exactly one
  straight RGB colour, the same one both hex spellings parse to.
- TONE-053  keys usable as Blend1D/Blend2D stops, byte-exact against
  tests/goldens/tone/blend/blend1d.json (the bars.* goldens need the
  W2.3/W2.5 profile-aware rendering).
- TONE-063  monokai_spectrum provides the ten README D8 roles and hexes;
  the default themes resolve their colours from it in W5.7/W5.9/W5.1
  (README D8), and the CharmTone keys stay available.

Invalid keys raise the Go panic text everywhere a key turns into a
colour (spec 07 Q1, recorded in tests/goldens/tone/invalid.json).
"""

from std.testing import TestSuite, assert_equal, assert_true
from std.collections import List

from tui.tone import (
    Blush,
    Charple,
    Hazy,
    Key,
    Sash,
    keys,
    monokai_spectrum,
)
from tui.style.color import (
    Color,
    alpha,
    blend_1d,
    blend_2d,
    color,
    complementary,
    darken,
    is_dark_color,
    lighten,
    to_color,
)
from tests.w02_10_tone_style_data import golden_blend1d, golden_monokai_roles


def _same_optional_color(a: Optional[Color], b: Optional[Color]) raises -> Bool:
    """Both None, or both colours and equal."""
    if a is None:
        return b is None
    if b is None:
        return False
    return a[] == b[]


def _same_optional_list(
    a: List[Optional[Color]], b: List[Optional[Color]]
) raises -> Bool:
    if len(a) != len(b):
        return False
    var i = 0
    while i < len(a):
        if not _same_optional_color(a[i], b[i]):
            return False
        i += 1
    return True


def test_w02_10_tone_051_key_to_color_equals_color_of_hex() raises:
    # TONE-051: converting a Key to a style colour yields exactly the
    # colour its hex parses to — same value, same rgba16 — for every key;
    # the spec's example pins Charple to (107, 80, 255).
    var ks = keys()
    for i in range(len(ks)):
        var k = ks[i]
        var got = to_color(k)
        var expect = color(k.hex())
        assert_true(got == expect, "to_color != color(hex) for " + k.name())
        var q = k.rgba16()
        var r = got.rgba16()
        assert_equal(r[0], q[0])
        assert_equal(r[1], q[1])
        assert_equal(r[2], q[2])
        assert_equal(r[3], q[3])
    var c = to_color(Charple)
    assert_equal(Int(c.rgb.r), 107)
    assert_equal(Int(c.rgb.g), 80)
    assert_equal(Int(c.rgb.b), 255)
    assert_equal(Int(c.rgb.a), 255)
    # the parser is case-insensitive, so both spellings agree (TONE-051)
    assert_true(to_color(Charple) == color("#6b50ff"))


def test_w02_10_tone_052_no_per_profile_fallbacks_in_tone() raises:
    # TONE-052: a key converts to exactly one straight RGB colour — the
    # same value its uppercase and lowercase hex spellings parse to — so
    # 256/16-colour downsampling is the style/output layer's generic RGB
    # path (W2.3/W2.5), applied to keys just like any hex colour. Tone
    # itself carries no per-profile fallback data: Key exposes only
    # name/hex/rgb/rgba16 and tui.tone defines nothing profile-shaped.
    var ks = keys()
    for i in range(len(ks)):
        var k = ks[i]
        var h = k.hex()
        assert_true(
            to_color(k) == color(h),
            "to_color != color(hex) for " + k.name(),
        )
        assert_true(
            color(h) == color(h.lower()),
            "hex case changes the parsed colour for " + k.name(),
        )


def test_w02_10_tone_050_keys_accepted_without_conversion() raises:
    # TONE-050: keys are accepted wherever the style layer takes a colour
    # today — Blend1D/Blend2D stops and the W2.2 utilities — with no
    # to_color at the call site, and the results equal the explicitly
    # converted colour calls.
    var key_stops = List[Optional[Key]]()
    key_stops.append(Optional[Key](Hazy))
    key_stops.append(Optional[Key](Blush))
    var color_stops = List[Optional[Color]]()
    color_stops.append(Optional[Color](color("#8B75FF")))
    color_stops.append(Optional[Color](color("#FF84FF")))

    var g_keys = blend_1d(4, key_stops)
    var g_colors = blend_1d(4, color_stops)
    assert_true(g_keys is not None and g_colors is not None)
    assert_true(_same_optional_list(g_keys[], g_colors[]))

    var w_keys = blend_2d(4, 3, 45.0, key_stops)
    var w_colors = blend_2d(4, 3, 45.0, color_stops)
    assert_true(w_keys is not None and w_colors is not None)
    assert_equal(len(w_keys[]), len(w_colors[]))
    var i = 0
    while i < len(w_keys[]):
        assert_true(w_keys[][i] == w_colors[][i])
        i += 1

    # utilities take keys like any colour (nil passthrough included)
    var a_keys = alpha(Optional[Key](Charple), 0.5)
    var a_colors = alpha(Optional[Color](color("#6B50FF")), 0.5)
    assert_true(_same_optional_color(a_keys, a_colors))
    var nil_key = alpha(Optional[Key](None), 0.5)
    assert_true(nil_key is None)

    var d_keys = darken(Optional[Key](Hazy), 0.25)
    var d_colors = darken(Optional[Color](color("#8B75FF")), 0.25)
    assert_true(_same_optional_color(d_keys, d_colors))

    var l_keys = lighten(Optional[Key](Sash), 0.25)
    var l_colors = lighten(Optional[Color](color("#ECEBF0")), 0.25)
    assert_true(_same_optional_color(l_keys, l_colors))

    var c_keys = complementary(Optional[Key](Charple))
    var c_colors = complementary(Optional[Color](color("#6B50FF")))
    assert_true(_same_optional_color(c_keys, c_colors))

    assert_equal(is_dark_color(Hazy), is_dark_color(color("#8B75FF")))


def test_w02_10_tone_053_blend1d_keys_match_golden() raises:
    # TONE-053: Blend1D over key stops matches the upstream-generated
    # blend1d.json byte for byte (each step equals the colour its
    # expected hex parses to), including spec §5 item 7 — 4 steps
    # Hazy->Blush, case 0 — and the CLI's Bok->Zest blend.
    var cases = golden_blend1d()
    assert_true(len(cases) > 0)
    for i in range(len(cases)):
        var stops = List[Optional[Key]]()
        for j in range(len(cases[i].stops)):
            stops.append(Optional[Key](Key(cases[i].stops[j])))
        var got = blend_1d(cases[i].steps, stops)
        assert_true(got is not None, "blend case " + String(i) + " returned None")
        assert_equal(len(got[]), len(cases[i].hex))
        for j in range(len(cases[i].hex)):
            assert_true(
                got[][j] is not None,
                "blend case " + String(i) + " step " + String(j) + " is nil",
            )
            var expect = color(cases[i].hex[j])
            assert_true(
                got[][j][] == expect,
                "blend case " + String(i) + " step " + String(j) + " mismatch",
            )


def test_w02_10_tone_063_monokai_spectrum_matches_readme_d8() raises:
    # TONE-063: the palette provides the ten README D8 roles, in table
    # order, with the decided hexes (each field == color("#rrggbb")); the
    # default themes resolve their colours from it in W5.7/W5.9/W5.1.
    # CharmTone keys stay available (palette untouched).
    var roles = golden_monokai_roles()
    assert_equal(len(roles), 10)
    var p = monokai_spectrum()
    assert_equal(roles[0].role, "background")
    assert_true(p.background == color(roles[0].hex))
    assert_equal(roles[1].role, "foreground")
    assert_true(p.foreground == color(roles[1].hex))
    assert_equal(roles[2].role, "red")
    assert_true(p.red == color(roles[2].hex))
    assert_equal(roles[3].role, "orange")
    assert_true(p.orange == color(roles[3].hex))
    assert_equal(roles[4].role, "yellow")
    assert_true(p.yellow == color(roles[4].hex))
    assert_equal(roles[5].role, "green")
    assert_true(p.green == color(roles[5].hex))
    assert_equal(roles[6].role, "blue")
    assert_true(p.blue == color(roles[6].hex))
    assert_equal(roles[7].role, "purple")
    assert_true(p.purple == color(roles[7].hex))
    assert_equal(roles[8].role, "dimmed")
    assert_true(p.dimmed == color(roles[8].hex))
    assert_equal(roles[9].role, "gray")
    assert_true(p.gray == color(roles[9].hex))
    # D8 closing clause: charmtone keys stay available (TONE-001).
    assert_equal(len(keys()), 79)
    assert_equal(Charple.hex(), "#6B50FF")
    assert_equal(Hazy.hex(), "#8B75FF")
    assert_equal(Blush.hex(), "#FF84FF")


def test_w02_10_tone_050_051_invalid_keys_raise() raises:
    # Spec 07 Q1 (recorded in tests/goldens/tone/invalid.json): invalid
    # keys raise the exact Go panic text everywhere a key turns into a
    # colour — to_color, blend stops, the utilities.
    var raised_to_color = False
    var msg = String()
    try:
        _ = to_color(Key(79))
    except e:
        raised_to_color = True
        msg = String(e)
    assert_true(raised_to_color, "to_color must raise for Key(79)")
    assert_equal(msg, "invalid color key 79")

    var stops = List[Optional[Key]]()
    stops.append(Optional[Key](Key(79)))
    var raised_blend = False
    var blend_msg = String()
    try:
        _ = blend_1d(4, stops)
    except e:
        raised_blend = True
        blend_msg = String(e)
    assert_true(raised_blend, "blend_1d must raise for an invalid key stop")
    assert_equal(blend_msg, "invalid color key 79")

    var raised_dark = False
    var dark_msg = String()
    try:
        _ = is_dark_color(Key(-1))
    except e:
        raised_dark = True
        dark_msg = String(e)
    assert_true(raised_dark, "is_dark_color must raise for Key(-1)")
    assert_equal(dark_msg, "invalid color key -1")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
