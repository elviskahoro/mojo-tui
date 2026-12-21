"""CMP-PRG-001..018: the progress bar view (solid, blend, ASCII, narrow
widths, custom percent format) and spring animation, byte-compared against
tests/goldens/bubbles/progress (charmbracelet/bubbles@1deada9, D16)."""

from std.collections import Dict
from std.testing import TestSuite, assert_equal, assert_true

from tui.bubbles import Progress, format_percent
from tui.bubbles.progress import ColorFunc, CF_THRESHOLDS
from tui.style import color
from tui.term.seq import strip

from tests.bubbles_progress_data import (
    animate_0_to_1,
    animate_1_to_0p25,
    progress_goldens,
)


def pct(token: String) raises -> Float64:
    """`0p333` -> 0.333, `m0p25` -> -0.25, `1p5` -> 1.5, `1` -> 1.0."""
    var t = token
    var neg = False
    if t.startswith("m"):
        neg = True
        t = String(token[byte = 1 : token.byte_length()])
    var parts = t.split("p")
    var v = Float64(Int(String(parts[0])))
    if len(parts) > 1:
        var f = String(parts[1])
        var scale = 1.0
        for _ in range(f.byte_length()):
            scale *= 10.0
        v += Float64(Int(f)) / scale
    return -v if neg else v


def load() -> Dict[String, String]:
    var raw = progress_goldens()
    var d = Dict[String, String]()
    for i in range(0, len(raw), 2):
        d[raw[i]] = raw[i + 1]
    return d^


def check(name: String, got: String, gs: Dict[String, String]) raises:
    assert_true(name in gs, "missing golden " + name)
    assert_equal(got, gs[name], name)
    var plain = name + ".plain"
    if plain in gs:
        assert_equal(strip(got), gs[plain], plain)


def test_cmp_prg_solid_default() raises:
    """CMP-PRG-001, 002, 003, 010, 011, 012, 016, 018: solid default bar."""
    var gs = load()
    var names = List[String]()
    names.append("0")
    names.append("0p333")
    names.append("0p5")
    names.append("0p999")
    names.append("1")
    names.append("out_of_range_m0p25")
    names.append("out_of_range_1p5")
    for n in names:
        var p = Progress()
        var key = String("solid_default_") + n
        var tok = n
        if n.startswith("out_of_range_"):
            tok = String(n[byte = 13 : n.byte_length()])
        check(key, p.view_as(pct(tok)), gs)


def test_cmp_prg_ascii_and_narrow() raises:
    """CMP-PRG-012 (round half away from zero), CMP-PRG-018 (narrow widths)."""
    var gs = load()
    var toks = List[String]()
    toks.append("0")
    toks.append("0p024")
    toks.append("0p025")
    toks.append("0p026")
    toks.append("0p074")
    toks.append("0p075")
    toks.append("0p5")
    toks.append("0p975")
    toks.append("1")
    for t in toks:
        var p = Progress()
        p.with_fill_characters("#", ".")
        p.without_percentage()
        p.set_width(20)
        check("ascii_nopct_w20_" + t, p.view_as(pct(t)), gs)
    var widths = List[Int]()
    widths.append(0)
    widths.append(3)
    widths.append(4)
    widths.append(5)
    widths.append(6)
    for w in widths:
        var p = Progress()
        p.set_width(w)
        check("narrow_width_" + String(w) + "_0p5", p.view_as(0.5), gs)
    var q = Progress()
    q.percent_format = " %5.1f%%"
    q.set_width(20)
    check("custom_percent_format", q.view_as(0.4567), gs)


def test_cmp_prg_blend() raises:
    """CMP-PRG-004, 005, 013, 015, 017: blends."""
    var gs = load()
    var toks = List[String]()
    toks.append("0p25")
    toks.append("0p5")
    toks.append("1")
    for t in toks:
        var full = Progress()
        full.with_default_blend()
        full.full = "█"
        check("default_blend_fullblock_" + t, full.view_as(pct(t)), gs)
        var half = Progress()
        half.with_default_blend()
        check("default_blend_halfblock_" + t, half.view_as(pct(t)), gs)
        var scaled = Progress()
        scaled.with_default_blend()
        scaled.with_scaled(True)
        check("default_blend_scaled_" + t, scaled.view_as(pct(t)), gs)
        var zero = Progress()
        zero.set_width(20)
        zero.with_default_blend()
        zero.with_colors()
        check("blend_then_zero_colours_" + t, zero.view_as(pct(t)), gs)


def rgb_func() raises -> ColorFunc:
    var f = ColorFunc()
    f.kind = CF_THRESHOLDS
    f.bounds.append(0.3)
    f.bounds.append(0.7)
    f.colors.append(color("#FF0000"))
    f.colors.append(color("#00FF00"))
    f.colors.append(color("#0000FF"))
    return f^


def test_cmp_prg_color_func() raises:
    """CMP-PRG-004, 005, 013, 014: colour function kinds, half and full block,
    and a later 2-colour `with_colors` not clearing it."""
    var gs = load()
    var toks = List[String]()
    toks.append("0p25")
    toks.append("0p5")
    toks.append("1")
    for t in toks:
        var half = Progress()
        half.with_color_func(rgb_func())
        half.set_width(20)
        check("colorfunc_halfblock_w20_" + t, half.view_as(pct(t)), gs)
        var full = Progress()
        full.with_color_func(rgb_func())
        full.set_width(20)
        full.full = "█"
        full.empty = "░"
        check("colorfunc_fullblock_w20_" + t, full.view_as(pct(t)), gs)
        var both = Progress()
        both.with_color_func(rgb_func())
        both.with_colors(color("#ff0000"), color("#0000ff"))
        both.set_width(20)
        check("colorfunc_then_blend_" + t, both.view_as(pct(t)), gs)


def test_cmp_prg_format_percent() raises:
    """CMP-PRG-011: the Sprintf subset."""
    assert_equal(format_percent(" %3.0f%%", 50.0), "  50%")
    assert_equal(format_percent(" %5.1f%%", 45.67), "  45.7%")
    assert_equal(format_percent("%.2f", 1.005), "1.00")


def frames_match(want: List[String], mut p: Progress, target: Float64) raises:
    var tag = p.set_percent(target)
    var i: Int
    assert_equal(p.view(), want[0], "frame 0")
    assert_equal(want[1], "1" if p.is_animating() else "0")
    i = 1
    while i * 2 < len(want):
        var more = p.update_frame(p.id(), tag)
        assert_equal(p.view(), want[i * 2], "frame " + String(i))
        assert_equal(
            want[i * 2 + 1], "1" if p.is_animating() else "0", "anim " + String(i)
        )
        i += 1
        if not more:
            break


def test_cmp_prg_animation() raises:
    """CMP-PRG-006, 007, 008, 009: spring frames match upstream."""
    var p = Progress()
    p.with_fill_characters("#", ".")
    p.set_width(50)
    frames_match(animate_0_to_1(), p, 1.0)


def test_cmp_prg_blend_more() raises:
    """CMP-PRG-004, 015: three-colour blend and blend then one colour."""
    var gs = load()
    var toks = List[String]()
    toks.append("0p25")
    toks.append("0p5")
    toks.append("1")
    for t in toks:
        var three = Progress()
        three.with_colors(color("#fc618d"), color("#fce566"), color("#7bd88f"))
        three.set_width(24)
        three.without_percentage()
        check("three_colour_blend_w24_" + t, three.view_as(pct(t)), gs)
        var one = Progress()
        one.with_default_blend()
        one.with_colors(color("#5ad4e6"))
        one.set_width(20)
        check("blend_then_one_colour_" + t, one.view_as(pct(t)), gs)


def _blend_golden(name: String) raises -> String:
    with open(
        "tests/goldens/bubbles/upstream/progress/testdata/TestBlend/"
        + name
        + ".golden",
        "r",
    ) as f:
        return f.read()


def _red_green(w: Int, scaled: Bool, full: Bool) raises -> Progress:
    var p = Progress()
    p.with_colors(color("#FF0000"), color("#00FF00"))
    p.with_scaled(scaled)
    if full:
        p.full = "█"
    p.without_percentage()
    p.set_width(w)
    return p^


def test_cmp_prg_upstream_blend() raises:
    """CMP-PRG-013, 014, 015: upstream TestBlend goldens."""
    assert_equal(
        _red_green(10, False, False).view_as(0.5),
        _blend_golden("10w-red-to-green-50perc"),
    )
    assert_equal(
        _red_green(10, False, True).view_as(0.5),
        _blend_golden("10w-red-to-green-50perc-full-block"),
    )
    assert_equal(
        _red_green(30, False, False).view_as(1.0),
        _blend_golden("30w-red-to-green-100perc"),
    )
    assert_equal(
        _red_green(10, True, False).view_as(0.5),
        _blend_golden("10w-red-to-green-scaled-50perc"),
    )
    assert_equal(
        _red_green(30, True, False).view_as(1.0),
        _blend_golden("30w-red-to-green-scaled-100perc"),
    )
    var cf = Progress()
    cf.with_color_func(rgb_func())
    cf.without_percentage()
    cf.set_width(30)
    assert_equal(cf.view_as(1.0), _blend_golden("30w-colorfunc-rgb-100perc"))


def test_cmp_prg_color_func_total() raises:
    """CMP-PRG-014: a threshold ladder can key on the total fraction."""
    var f = ColorFunc()
    f.kind = CF_THRESHOLDS
    f.on_total = True
    f.bounds.append(0.5)
    f.colors.append(color("#FF0000"))
    f.colors.append(color("#0000FF"))
    assert_true(f.is_set())
    assert_true(f.at(0.4, 0.9) == color("#FF0000"))
    assert_true(f.at(0.6, 0.1) == color("#0000FF"))


def test_cmp_prg_stale_frame_and_clamp() raises:
    """CMP-PRG-006, 007, CMP-CORE-004: stale frame ignored; incr/decr clamp
    (tests/goldens/bubbles/progress/stale_frame_and_clamp.json)."""
    var p = Progress()
    var t1 = p.set_percent(0.5)
    _ = p.set_percent(0.6)
    var before = strip(p.view())
    assert_equal(before, "░" * 35 + "   0%")
    assert_true(not p.update_frame(p.id(), t1))
    assert_equal(strip(p.view()), before)
    assert_equal(p.percent(), 0.6)
    var fc = p.frame_cmd()
    assert_equal(fc.id, p.id())
    assert_equal(fc.tag, p.tag())
    assert_equal(fc.delay_ns, 1_000_000_000 // 60)
    _ = p.incr_percent(0.7)
    assert_equal(p.percent(), 1.0)
    _ = p.decr_percent(5.0)
    assert_equal(p.percent(), 0.0)


def test_cmp_prg_animation_reverse() raises:
    """CMP-PRG-006..009: animate to 1 first, then back down to 0.25."""
    var p = Progress()
    p.with_fill_characters("#", ".")
    p.set_width(50)
    var tag = p.set_percent(1.0)
    var n = 0
    while p.update_frame(p.id(), tag) and n < 200:
        n += 1
    frames_match(animate_1_to_0p25(), p, 0.25)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
