"""CMP-RU-001..004: rune sanitizer (upstream internal/runeutil TestSanitize)."""

from std.testing import TestSuite, assert_equal
from std.collections import List

from tui.bubbles import Sanitizer


def _b(*xs: Int) -> List[UInt8]:
    var l = List[UInt8]()
    for x in xs:
        l.append(UInt8(x))
    return l^


def test_cmp_ru_001_defaults() raises:
    var s = Sanitizer()
    assert_equal(s.sanitize("a\tb\nc"), "a    b\nc")


def test_cmp_ru_003_004_table() raises:
    var s = Sanitizer("XX", "")
    assert_equal(s.sanitize("hello"), "hello")
    assert_equal(s.sanitize("a\nb"), "aXXb")
    assert_equal(s.sanitize("a\r\nb"), "aXXXXb")
    assert_equal(s.sanitize("a\tb"), "ab")
    assert_equal(s.sanitize("hel\x1blo"), "hello")
    assert_equal(s.sanitize("héllo ✓"), "héllo ✓")
    assert_equal(s.sanitize_bytes(_b(104, 101, 108, 108, 111, 0xC2)), "hello")
    assert_equal(s.sanitize_bytes(_b(104, 0xFF, 105)), "hi")
    assert_equal(s.sanitize_bytes(_b(97, 0xC2, 0x85, 98)), "ab")
    assert_equal(s.sanitize_bytes(_b(97, 0xEF, 0xBF, 0xBD, 98)), "ab")
    assert_equal(s.sanitize_bytes(_b(97, 0xE2, 0x9C)), "a")


def test_cmp_ru_002_overrides() raises:
    assert_equal(Sanitizer(" ", "\t").sanitize("a\nb\tc"), "a b\tc")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
