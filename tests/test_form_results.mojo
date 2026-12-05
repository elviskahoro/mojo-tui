"""FORM-012, FORM-014: typed form results map."""

from std.testing import TestSuite, assert_equal, assert_true, assert_false

from tui.huh.results import Results, RES_STRING, RES_INT


def test_form_012_typed_getters() raises:
    """FORM-012: mismatched or missing keys give zero values."""
    var r = Results()
    r.set_string("name", "Ada")
    r.set_int("n", 3)
    r.set_bool("ok", True)
    assert_equal(r.get_string("name"), "Ada")
    assert_equal(r.get_int("name"), 0)
    assert_equal(r.get_string("n"), "")
    assert_equal(r.get_int("n"), 3)
    assert_true(r.get_bool("ok"))
    assert_false(r.get_bool("name"))
    assert_false(r.has("missing"))
    assert_equal(r.get_string("missing"), "")


def test_form_014_empty_key_overwrites() raises:
    """FORM-014: the empty key is stored; later stores win, across types."""
    var r = Results()
    r.set_string("", "first")
    r.set_string("", "second")
    assert_equal(r.get_string(""), "second")
    r.set_int("", 7)
    assert_equal(r.kind(""), RES_INT)
    assert_equal(r.get_string(""), "")
    var l: List[String] = ["a", "b"]
    r.set_strings("t", l)
    assert_equal(len(r.get_strings("t")), 2)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
