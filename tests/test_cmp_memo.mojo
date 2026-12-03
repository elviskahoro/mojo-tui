"""CMP-MEMO-001..006: LRU memo cache (upstream TestCache action tables)."""

from std.testing import TestSuite, assert_equal, assert_true, assert_false

from tui.bubbles import MemoCache


def test_cmp_memo_001_basic() raises:
    var c = MemoCache(2)
    assert_equal(c.capacity(), 2)
    assert_equal(c.size(), 0)
    assert_false(Bool(c.get("a")))
    c.set("a", "1")
    assert_equal(c.get("a").value(), "1")
    assert_equal(c.size(), 1)


def test_cmp_memo_002_003_eviction_and_lru() raises:
    var c = MemoCache(2)
    c.set("a", "1")
    c.set("b", "2")
    _ = c.get("a")  # a becomes MRU, b is LRU
    c.set("c", "3")
    assert_false(Bool(c.get("b")))
    assert_true(Bool(c.get("a")))
    assert_true(Bool(c.get("c")))
    assert_equal(c.size(), 2)


def test_cmp_memo_003_overwrite_promotes() raises:
    var c = MemoCache(2)
    c.set("a", "1")
    c.set("b", "2")
    c.set("a", "9")  # overwrite promotes a; b is now LRU
    c.set("c", "3")
    assert_equal(c.get("a").value(), "9")
    assert_false(Bool(c.get("b")))
    assert_equal(c.size(), 2)


def test_cmp_memo_005_empty_string_value() raises:
    var c = MemoCache(3)
    c.set("k", "")
    var v = c.get("k")
    assert_true(Bool(v))
    assert_equal(v.value(), "")


def test_cmp_memo_006_capacity_zero() raises:
    var c = MemoCache(0)
    c.set("a", "1")
    c.set("b", "2")
    assert_equal(c.size(), 1)
    assert_equal(c.get("b").value(), "2")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
