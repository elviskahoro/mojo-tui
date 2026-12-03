"""CMP-PAG-001..010: paginator (upstream paginator_test.go)."""

from std.testing import TestSuite, assert_equal, assert_true, assert_false

from tui.bubbles import Paginator, ARABIC, DOTS, format_ints


def test_cmp_pag_001_002_defaults() raises:
    var p = Paginator()
    assert_equal(p.type, ARABIC)
    assert_equal(p.page, 0)
    assert_equal(p.per_page, 1)
    assert_equal(p.total_pages, 1)
    assert_equal(p.active_dot, "•")
    assert_equal(p.inactive_dot, "○")
    assert_equal(p.arabic_format(), "%d/%d")
    assert_equal(len(p.key_map.next_page.keys()), 3)
    assert_equal(p.key_map.prev_page.keys()[0], "pgup")
    assert_equal(Paginator(per_page=10, total_pages=4).total_pages, 4)


def test_cmp_pag_003_004_set_total_pages() raises:
    var p = Paginator(per_page=10)
    assert_equal(p.set_total_pages(0), 1)
    assert_equal(p.set_total_pages(25), 3)
    assert_equal(p.set_total_pages(30), 3)
    var z = Paginator(per_page=0)
    assert_equal(z.set_total_pages(5), 5)


def test_cmp_pag_005_006_bounds() raises:
    var p = Paginator(per_page=10)
    p.page = 2
    var b = p.slice_bounds(25)
    assert_equal(b[0], 20)
    assert_equal(b[1], 25)
    assert_equal(p.items_on_page(25), 5)
    assert_equal(p.items_on_page(0), 0)
    p.page = 9  # past the data: clamp, never negative
    assert_equal(p.items_on_page(25), 0)


def test_cmp_pag_007_008_navigation_and_keys() raises:
    var p = Paginator(per_page=1, total_pages=3)
    assert_true(p.on_first_page())
    p.update_key("l")
    p.update_key("right")
    assert_true(p.on_last_page())
    p.update_key("pgdown")  # stays on last page
    assert_equal(p.page, 2)
    p.update_key("h")
    assert_equal(p.page, 1)
    p.update_key("x")
    assert_equal(p.page, 1)


def test_cmp_pag_009_views() raises:
    var p = Paginator(per_page=1, total_pages=3)
    p.page = 1
    assert_equal(p.view(), "2/3")
    p.type = DOTS
    assert_equal(p.view(), "○•○")


def test_cmp_pag_010_format() raises:
    assert_equal(format_ints("%d/%d", 2, 3), "2/3")
    assert_equal(format_ints("page %d of %d (100%%)", 2, 3), "page 2 of 3 (100%)")
    assert_equal(format_ints("%03d|%-3d|", 7, 8), "007|8  |")
    assert_equal(format_ints("%3d|%d", 7, 8), "  7|8")
    assert_equal(format_ints("%+d %d", 1, -2), "+1 -2")
    var p = Paginator()
    try:
        p.set_arabic_format("%s of %d")
        assert_true(False)
    except:
        pass
    assert_equal(p.arabic_format(), "%d/%d")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
