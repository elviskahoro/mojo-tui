"""FORM-007, 030, 200, 201: layout widths, paging and composition."""

from std.testing import TestSuite, assert_equal

from tui.huh.layout import Layout, LAYOUT_DEFAULT


def test_form_007_group_widths() raises:
    """FORM-007, FORM-030: columns and grid divide the width."""
    assert_equal(Layout().group_width(100), 100)
    assert_equal(Layout.stack().group_width(100), 100)
    assert_equal(Layout.columns_of(3).group_width(100), 33)
    assert_equal(Layout.grid(2, 4).group_width(100), 25)


def test_form_201_clamps() raises:
    """FORM-201: non-positive sizes are clamped, not divided by zero."""
    assert_equal(Layout.columns_of(0).group_width(10), 10)
    assert_equal(Layout.grid(0, -1).columns, 1)


def test_visible_groups_pages() raises:
    """Columns/grid page by the selected index."""
    var c = Layout.columns_of(2)
    var v = c.visible_groups(3, 5)
    assert_equal(len(v), 2)
    assert_equal(v[0], 2)
    var last = c.visible_groups(4, 5)
    assert_equal(len(last), 1)
    assert_equal(last[0], 4)
    assert_equal(len(Layout().visible_groups(1, 3)), 1)
    assert_equal(len(Layout.grid(2, 2).visible_groups(5, 6)), 2)


def test_form_200_empty_and_views() raises:
    """FORM-200 and composition: columns join, stack separates."""
    assert_equal(Layout.columns_of(2).view(List[String](), 0, "H", "F"), "")
    var cs: List[String] = ["a\nb", "c"]
    assert_equal(Layout.columns_of(2).view(cs, 0, "H", "F"), "H\nac\nb \nF")
    assert_equal(Layout.stack().view(cs, 0, "H", "F"), "a\nb\n\nc\n\nF")
    assert_equal(Layout().view(cs, 1, "H", "F"), "c")
    assert_equal(Layout.grid(1, 2).view(cs, 0, "H", "F"), "ac\nb \n\nF")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
