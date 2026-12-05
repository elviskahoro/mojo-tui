"""FORM-059..065, 079: dynamic property evaluation state."""

from std.testing import TestSuite, assert_equal, assert_true, assert_false

from tui.huh.eval import Eval, hash_bindings


def test_form_060_hash_gate() raises:
    """FORM-059, FORM-060, FORM-061: no fn never updates; none-hash is non-zero."""
    var e = Eval(1)
    var h = hash_bindings(List[String]())
    assert_true(h != 0)
    assert_false(e.should_update(h))
    e.set_fn()
    assert_true(e.should_update(h))
    assert_true(e.begin_update(h))
    assert_false(e.should_update(h))


def test_form_062_065_cache_and_stale() raises:
    """FORM-062..065: miss loads, apply caches, hit is immediate, stale drops."""
    var e = Eval(7)
    e.set_fn()
    var a: List[String] = ["x"]
    var b: List[String] = ["y"]
    var ha = hash_bindings(a)
    var hb = hash_bindings(b)
    assert_true(ha != hb)
    assert_true(e.begin_update(ha))
    assert_true(e.loading)
    assert_false(e.apply(8, ha, "wrong id"))
    assert_true(e.apply(7, ha, "A"))
    assert_equal(e.val, "A")
    assert_false(e.loading)
    assert_true(e.begin_update(hb))
    assert_false(e.apply(7, ha, "late"))
    assert_true(e.apply(7, hb, "B"))
    assert_false(e.begin_update(ha))
    assert_equal(e.val, "A")
    assert_false(e.loading)


def test_form_067_static_clears_fn() raises:
    """FORM-067: a static value clears the fn."""
    var e = Eval(1)
    e.set_fn()
    e.set_static("t")
    assert_false(e.has_fn)
    assert_false(e.should_update(5))


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
