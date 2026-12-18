"""CMP-VP-002, 017, 031 (partial), 032..037: viewport highlights and zero-value
use, against tests/goldens/bubbles/viewport (bubbles@1deada9, D16)."""

from std.testing import TestSuite, assert_equal, assert_true

from tui.bubbles import Viewport
from tui.bubbles.viewport import GUTTER_FIXED
from tui.style import Style, color
from tui.style.borders import rounded_border

from tests.bubbles_viewport_sizing_text import text_content_list

comptime CONTENT = "foo bar foo\nbaz foo qux\n世界 foo\nfoo"


def _golden(name: String) raises -> String:
    with open("tests/goldens/bubbles/viewport/" + name + ".golden", "r") as f:
        return f.read()


def _foo_matches() -> List[Tuple[Int, Int]]:
    var out = List[Tuple[Int, Int]]()
    var pos = 0
    while True:
        var i = CONTENT.find("foo", pos).or_else(-1)
        if i < 0:
            break
        out.append(Tuple(i, i + 3))
        pos = i + 1
    return out^


def _viewport() raises -> Viewport:
    var v = Viewport(16, 3)
    v.highlight_style = (
        Style().background(color("#fce566")).foreground(color("#222222"))
    )
    v.selected_highlight_style = (
        Style().background(color("#fd9353")).foreground(color("#222222"))
    )
    v.set_content(CONTENT)
    return v^


def test_cmp_vp_032_033_035_initial() raises:
    """CMP-VP-032, 033, 035: byte ranges, first match selected, styled."""
    var v = _viewport()
    v.set_highlights(_foo_matches())
    assert_equal(v.view(), _golden("highlights_initial"))


def test_cmp_vp_034_036_navigation() raises:
    """CMP-VP-033, 034, 035, 036: next wraps and scrolls into view; previous; clear."""
    var v = _viewport()
    v.set_highlights(_foo_matches())
    for i in range(1, 6):
        v.highlight_next()
        assert_equal(v.view(), _golden("highlights_next_" + String(i)))
    v.highlight_previous()
    assert_equal(v.view(), _golden("highlights_previous"))
    v.clear_highlights()
    assert_equal(v.view(), _golden("highlights_cleared"))
    # CMP-VP-033, 035: a match spanning a newline; the empty range is dropped.
    var m = List[Tuple[Int, Int]]()
    m.append(Tuple(8, 15))
    m.append(Tuple(30, 30))
    v.set_highlights(m)
    assert_equal(v.view(), _golden("highlight_spanning_lines"))


def test_cmp_vp_032_ignored_when_empty() raises:
    """CMP-VP-032: empty matches or empty lines are ignored; CMP-VP-036 no-op."""
    var v = _viewport()
    v.set_highlights(List[Tuple[Int, Int]]())
    v.highlight_next()
    assert_equal(v.view().find("\x1b[").or_else(-1), -1)
    var e = Viewport(10, 2)
    e.set_highlights(_foo_matches())
    e.highlight_next()
    assert_equal(e.view(), "          \n          ")


def test_cmp_vp_037_byte_offsets_raw_content() raises:
    """CMP-VP-037: offsets index the raw content bytes (ANSI escapes count)."""
    var v = Viewport(20, 1)
    v.highlight_style = Style().background(color("#fce566"))
    v.set_content("\x1b[1mfoo\x1b[m bar")
    var m = List[Tuple[Int, Int]]()
    m.append(Tuple(0, 3))
    v.set_highlights(m)
    assert_true(v.view().find("48;2;252;229;102").or_else(-1) >= 0)


def test_cmp_vp_002_zero_value_usable() raises:
    """CMP-VP-002: a zero-value model is usable and has initial values."""
    var v = Viewport()
    v.update_key("down")
    v.update_wheel("down")
    assert_equal(v.y_offset, 0)
    assert_equal(v.mouse_wheel_delta, 3)
    assert_true(v.mouse_wheel_enabled)
    assert_equal(v.horizontal_step(), 6)
    assert_equal(v.view(), "")


def test_cmp_vp_017_no_cut_when_fits() raises:
    """CMP-VP-017: x_offset 0 and longest line within width: no cutting."""
    var v = Viewport(10, 3)
    v.set_content("abc\nde")
    var lines = v.visible_lines()
    assert_equal(len(lines), 2)
    assert_equal(lines[0], "abc")
    assert_equal(lines[1], "de")


def test_cmp_vp_031_size_no_frame() raises:
    """CMP-VP-031 (partial, no frame Style yet): 50x15 content-lines case."""
    var v = Viewport(50, 15)
    var lines = List[String]()
    lines.append(
        '57 Precepts of narcissistic comedy character Zote from an\nawesome "Hollow'
        ' knight" game'
    )
    v.set_content_lines(lines)
    with open(
        (
            "tests/goldens/bubbles/upstream/viewport/testdata/TestSizing/"
            "view-50x15-content-lines.golden"
        ),
        "r",
    ) as f:
        assert_equal(v.view(), f.read())


def _sizing_golden(name: String) raises -> String:
    with open(
        "tests/goldens/bubbles/upstream/viewport/testdata/TestSizing/"
        + name
        + ".golden",
        "r",
    ) as f:
        return f.read()


def _bordered(w: Int, h: Int, soft: Bool) -> Viewport:
    var v = Viewport(w, h)
    v.soft_wrap = soft
    v.style = Style().border(rounded_border())
    v.set_content(text_content_list())
    return v^


def test_cmp_vp_031_style_100percent() raises:
    """CMP-VP-031: bordered 40 x (lines+2) view."""
    var n = len(text_content_list().split("\n"))
    var v = _bordered(40, n + 2, False)
    assert_equal(v.view(), _sizing_golden("view-40x100percent"))


def test_cmp_vp_031_style_softwrap_50x15() raises:
    """CMP-VP-031: bordered soft-wrapped view, scrolling and bottom."""
    var v = _bordered(50, 15, True)
    assert_equal(v.view(), _sizing_golden("view-50x15-softwrap-at-top"))
    v.scroll_down(1)
    assert_equal(v.view(), _sizing_golden("view-50x15-softwrap-scrolled-plus-1"))
    v.scroll_down(1)
    assert_equal(v.view(), _sizing_golden("view-50x15-softwrap-scrolled-plus-2"))
    _ = v.goto_bottom()
    assert_equal(v.view(), _sizing_golden("view-50x15-softwrap-at-bottom"))


def test_cmp_vp_031_style_softwrap_gutter_50x15() raises:
    """CMP-VP-031: bordered soft-wrapped view with a constant 2-space gutter."""
    var v = _bordered(50, 15, True)
    v.left_gutter.kind = GUTTER_FIXED
    v.left_gutter.fixed = "  "
    v.set_content(text_content_list())
    var p = "view-50x15-softwrap-gutter-"
    assert_equal(v.view(), _sizing_golden(p + "at-top"))
    v.scroll_down(1)
    assert_equal(v.view(), _sizing_golden(p + "scrolled-plus-1"))
    v.scroll_down(1)
    assert_equal(v.view(), _sizing_golden(p + "scrolled-plus-2"))
    _ = v.goto_bottom()
    assert_equal(v.view(), _sizing_golden(p + "at-bottom"))


def test_cmp_vp_031_style_40x1() raises:
    """CMP-VP-031: bordered 42x3 soft-wrapped view."""
    var v = _bordered(42, 3, True)
    assert_equal(v.view(), _sizing_golden("view-40x1-softwrap"))
    v.scroll_down(1)
    assert_equal(v.view(), _sizing_golden("view-40x1-softwrap-scrolled-plus-1"))
    v.scroll_down(1)
    assert_equal(v.view(), _sizing_golden("view-40x1-softwrap-scrolled-plus-2"))
    _ = v.goto_bottom()
    assert_equal(v.view(), _sizing_golden("view-40x1-softwrap-at-bottom"))


def test_cmp_vp_004_010_raw_size_and_line_count() raises:
    """CMP-VP-004: set_width/set_height store the raw size without re-clamping
    offsets. CMP-VP-010: without soft wrap, total lines is the line count."""
    var v = _viewport()
    assert_equal(v.total_line_count(), 4)
    v.y_offset = 2
    v.set_height(10)
    v.set_width(5)
    assert_equal(v.height(), 10)
    assert_equal(v.width(), 5)
    assert_equal(v.y_offset, 2)
    assert_equal(v.total_line_count(), 4)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
