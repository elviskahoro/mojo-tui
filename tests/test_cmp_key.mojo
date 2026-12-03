"""CMP-KEY-001..008: key bindings (spec 03-components.md; upstream key/key_test.go)."""

from std.testing import TestSuite, assert_equal, assert_true, assert_false
from std.collections import List

from tui.bubbles import Binding, matches


def _ks(a: String, b: String = "") -> List[String]:
    var l = List[String]()
    l.append(a)
    if b != "":
        l.append(b)
    return l^


def test_cmp_key_001_002_construct_and_accessors() raises:
    var b = Binding(_ks("k", "up"), "↑/k", "move up")
    assert_equal(len(b.keys()), 2)
    assert_equal(b.help().key, "↑/k")
    assert_equal(b.help().desc, "move up")
    b.set_keys(_ks("j"))
    b.set_help("j", "down")
    assert_equal(b.keys()[0], "j")
    assert_equal(b.help().desc, "down")


def test_cmp_key_003_004_zero_binding_disabled() raises:
    assert_false(Binding().enabled())
    assert_true(Binding(_ks("a")).enabled())
    assert_false(Binding(List[String]()).enabled())


def test_cmp_key_005_006_unbind_and_set_enabled() raises:
    var b = Binding(_ks("a"), "a", "do a")
    b.set_enabled(False)
    assert_false(b.enabled())
    b.set_enabled(True)
    assert_true(b.enabled())
    b.unbind()
    assert_equal(b.help().key, "")
    b.set_enabled(True)
    assert_false(b.enabled())


def test_cmp_key_007_008_matches() raises:
    var up = Binding(_ks("k", "up"))
    var dis = Binding(_ks("x"), "", "", True)
    var bs = List[Binding]()
    bs.append(up.copy())
    bs.append(dis.copy())
    assert_true(matches("up", bs))
    assert_true(matches("k", bs))
    assert_false(matches("K", bs))
    assert_false(matches("x", bs))


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
