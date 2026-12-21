"""VHS-001, 010, 011, 020, 030..032: tape parsing, themes, rendering."""

from std.testing import TestSuite, assert_equal, assert_false, assert_true

from tui.term.emulate import Screen
from tui.vhs import (
    VhsSettings,
    default_theme,
    is_known_theme,
    parse_tape,
    render_frame_svg,
    render_frames_html,
    theme_for,
)


def _cmds(text: String) raises -> List[String]:
    var parsed = parse_tape(text)
    assert_equal(len(parsed[1]), 0)
    var out = List[String]()
    for c in parsed[0]:
        out.append(c.__str__())
    return out^


def test_parse_basic_tape() raises:
    """VHS-001: demo tape commands in order."""
    var cmds = _cmds(
        'Output demo.svg\nRequire echo\nSet FontSize 32\nSet Width 1200\nType "echo hi"'
        " Sleep 500ms Enter\nSleep 5s\n"
    )
    assert_equal(len(cmds), 8)
    assert_true(cmds[0].startswith("OUTPUT"))
    assert_true(cmds[2].startswith("SET"))
    assert_true(cmds[4].startswith("TYPE"))
    var parsed = parse_tape('Type "echo hi" Sleep 500ms Enter\n')
    assert_equal(parsed[0][0].args, "echo hi")


def test_parse_speed_repeat_ctrl() raises:
    """VHS-001: @speed options, repeat counts, Ctrl chains."""
    var parsed = parse_tape("Backspace@100ms 3\nCtrl+C\nCtrl+Alt+Shift+P\nDown 2\n")
    assert_equal(parsed[0][0].type, "BACKSPACE")
    assert_equal(parsed[0][0].options, "100ms")
    assert_equal(parsed[0][0].args, "3")
    assert_equal(parsed[0][1].args, "C")
    assert_equal(parsed[0][2].args, "Alt Shift P")
    assert_equal(parsed[0][3].args, "2")


def test_parse_errors() raises:
    """VHS-001: invalid commands and settings collect errors."""
    var parsed = parse_tape("Frobnicate 3\nSet Nope 4\n")
    assert_true(len(parsed[1]) >= 2)
    var joined = String()
    for e in parsed[1]:
        joined += e.__str__() + "\n"
    assert_true("Invalid command" in joined)
    assert_true("Unknown setting" in joined)


def test_themes() raises:
    """VHS-010/011."""
    var d = default_theme()
    assert_equal(d.background, "#171717")
    assert_equal(d.color(1), "#D74E6F")
    assert_equal(d.color(9), "#FE5F86")
    assert_equal(theme_for("Dracula").background, "#1e1f29")
    assert_equal(theme_for("unknown-theme").name, "default")
    assert_true(is_known_theme("GitHub Dark"))
    assert_false(is_known_theme("nope"))


def test_settings_grid() raises:
    """VHS-020: grid from pixels/padding/font metrics."""
    var st = VhsSettings()
    var g = st.grid_size()
    # (1200-120) / (22/1.68) = 82 cols; (600-120) / 22 = 21 rows
    assert_equal(g[0], 82)
    assert_equal(g[1], 21)
    st.columns = 40
    st.rows = 10
    var g2 = st.grid_size()
    assert_equal(g2[0], 40)
    assert_equal(g2[1], 10)


def test_render_frame_svg() raises:
    """VHS-030."""
    var st = VhsSettings()
    var scr = Screen(10, 3)
    scr.feed_text("Hi \x1b[31mred\x1b[0m\r\nthere")
    var svg = render_frame_svg(scr, st)
    assert_true(svg.startswith('<?xml version="1.0"'))
    assert_true('fill="#171717"' in svg)
    assert_true("Hi" in svg)
    assert_true("#D74E6F" in svg)  # red palette index 1
    assert_true("there" in svg)


def test_render_frame_window_bar() raises:
    """VHS-030: window bar circles."""
    var st = VhsSettings()
    st.window_bar = "Colorful"
    var scr = Screen(5, 2)
    scr.feed_text("x")
    var svg = render_frame_svg(scr, st)
    assert_true(svg.count("<circle") == 3)
    assert_true("#FF5F56" in svg)


def test_render_html_frames() raises:
    """VHS-032."""
    var st = VhsSettings()
    var a = Screen(5, 2)
    a.feed_text("one")
    var b = Screen(5, 2)
    b.feed_text("two")
    var frames = List[Screen]()
    frames.append(a^)
    frames.append(b^)
    var html = render_frames_html(frames, st)
    assert_true(html.count("<pre>") == 2)
    assert_true("one" in html and "two" in html)
    assert_true("font-weight:bold" in html or "<pre>" in html)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
