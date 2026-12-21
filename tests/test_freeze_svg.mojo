"""FRZ-001..005, 010..011, 020..026: freeze config, themes, SVG output."""

from std.testing import TestSuite, assert_equal, assert_false, assert_true

from tui.freeze import (
    FreezeConfig,
    cut_lines,
    expand_padding,
    render_svg,
    svg_dimensions,
    template_config,
    theme_for,
    wrap_lines,
)
from tui.glamour.lexer import LK_COMMENT, LK_KEYWORD, LK_STRING


def _fs(*vals: Float64) -> List[Float64]:
    var out = List[Float64]()
    for v in vals:
        out.append(Float64(v))
    return out^


def _is(*vals: Int) -> List[Int]:
    var out = List[Int]()
    for v in vals:
        out.append(Int(v))
    return out^


def test_expand_padding() raises:
    """FRZ-001."""
    var one = expand_padding(_fs(5.0))
    assert_equal(one[0], 5.0)
    assert_equal(one[3], 5.0)
    var two = expand_padding(_fs(1.0, 2.0))
    assert_equal(two[0], 1.0)
    assert_equal(two[1], 2.0)
    assert_equal(two[2], 1.0)
    assert_equal(two[3], 2.0)
    var four = expand_padding(_fs(1.0, 2.0, 3.0, 4.0))
    assert_equal(four[2], 3.0)
    assert_equal(four[3], 4.0)
    var three = expand_padding(_fs(1.0, 2.0, 3.0))
    assert_equal(three[0], 0.0)
    var none = expand_padding(_fs())
    assert_equal(none[1], 0.0)


def test_cut_lines() raises:
    """FRZ-002."""
    var text = "a\nb\nc\nd"
    assert_equal(cut_lines(text, _is()), text)
    assert_equal(cut_lines(text, _is(0, -1)), text)
    assert_equal(cut_lines(text, _is(1, 2)), "b\nc")
    assert_equal(cut_lines(text, _is(2)), "c\nd")
    assert_equal(cut_lines(text, _is(-1)), "d")


def test_wrap_lines() raises:
    """FRZ-003."""
    assert_equal(wrap_lines("abcdef", 2), "ab\ncd\nef")
    assert_equal(wrap_lines("ab\ncdef", 3), "ab\ncde\nf")
    assert_equal(wrap_lines("abc", 0), "abc")


def test_defaults_and_templates() raises:
    """FRZ-004/005."""
    var c = FreezeConfig()
    assert_equal(c.background, "#171717")
    assert_equal(c.font_family, "JetBrains Mono")
    assert_equal(c.font_size, 14.0)
    assert_equal(c.padding[1], 40.0)
    assert_equal(c.padding[0], 20.0)
    var base = template_config("base")
    assert_true(base != None or base.value().background == "#171717")
    var full = template_config("full")
    assert_true(full != None)
    assert_equal(full.value().border_radius, 8.0)
    assert_equal(full.value().shadow_blur, 24.0)
    assert_equal(full.value().margin[2], 70.0)
    assert_true(template_config("nope") == None)


def test_themes() raises:
    """FRZ-010/011."""
    var charm = theme_for("charm")
    assert_equal(charm.color_for(LK_KEYWORD), "#00AAFF")
    assert_equal(charm.color_for(LK_COMMENT), "#676767")
    assert_equal(charm.color_for(LK_STRING), "#E38356")
    assert_equal(theme_for("no-such-theme").name, "charm")
    assert_equal(theme_for("dracula").color_for(LK_KEYWORD), "#FF79C6")
    assert_equal(theme_for("tokyo-night").name, "tokyo-night")


def test_render_svg_structure() raises:
    """FRZ-020/021/025."""
    var cfg = FreezeConfig()
    var svg = render_svg("package main\n", "go", cfg)
    assert_true(svg.startswith('<?xml version="1.0"'))
    assert_true("<rect " in svg)
    assert_true('fill="#171717"' in svg)
    assert_true("#00AAFF" in svg)  # keyword tspan
    assert_true("package" in svg)
    var dims = svg_dimensions(svg)
    # width: longest line 12 chars * 14/1.68 + 1 char more, + padding 60
    assert_true(dims[0] > 150.0)
    assert_true(dims[1] > 50.0)
    assert_false("<circle" in svg)


def test_render_svg_window_border_shadow() raises:
    """FRZ-022/023."""
    var cfg = FreezeConfig()
    cfg.window = True
    cfg.border_radius = 8.0
    cfg.border_width = 1.0
    cfg.shadow_blur = 24.0
    cfg.shadow_y = 12.0
    var svg = render_svg("hello\n", "go", cfg)
    assert_true(svg.count("<circle") == 3)
    assert_true('rx="8.00"' in svg)
    assert_true('stroke="#515151"' in svg)
    assert_true('<filter id="shadow"' in svg)
    assert_true("url(#shadow)" in svg)


def test_render_svg_line_numbers_and_ansi() raises:
    """FRZ-024/026."""
    var cfg = FreezeConfig()
    cfg.show_line_numbers = True
    var svg = render_svg("one\ntwo\n", "", cfg)
    assert_true('fill="#777777"' in svg)
    assert_true(">  1  <" in svg or ">1  <" in svg or "  1  " in svg)
    var plain = render_svg("\x1b[31mred\x1b[0m\n", "", cfg)
    assert_true("red" in plain)
    assert_false("\x1b[" in plain)


def test_render_svg_escapes_xml() raises:
    """FRZ-020: markup characters in code are escaped."""
    var cfg = FreezeConfig()
    var svg = render_svg("a < b && c > d\n", "go", cfg)
    assert_true("&lt;" in svg)
    assert_true("&amp;&amp;" in svg)
    assert_false("a < b" in svg)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
