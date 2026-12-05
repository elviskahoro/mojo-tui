"""CLI-191..195: the plain error renderer against the fang goldens."""

from std.testing import TestSuite, assert_equal

from tui.fang.errors import render_error, title_first_word

from tests.fang_error_data import error_rows


def test_cli_191_195_error_goldens() raises:
    """CLI-191..195: every plain-profile error golden."""
    var r = error_rows()
    var failed = String()
    for i in range(0, len(r), 4):
        var got = render_error(r[i + 2], atol(r[i + 1]))
        if got != r[i + 3]:
            failed += r[i] + "\n"
    assert_equal(failed, "")


def test_title_first_word_ascii() raises:
    """Unit golden subset: ASCII first words."""
    assert_equal(title_first_word("hello world"), "Hello world")
    assert_equal(title_first_word("  hello world"), "  Hello world")
    assert_equal(title_first_word("ABC def"), "Abc def")
    assert_equal(title_first_word("pretty-print the output"), "Pretty-Print the output")
    assert_equal(title_first_word("x-ray-VISION now"), "X-Ray-Vision now")
    assert_equal(title_first_word("123abc def"), "123Abc def")
    assert_equal(title_first_word("'quoted' word"), "'Quoted' word")
    assert_equal(title_first_word("a.b.c d"), "A.b.c d")
    assert_equal(title_first_word("- item"), "- item")
    assert_equal(title_first_word("été chaud"), "Été chaud")
    assert_equal(title_first_word("ÉTÉ CHAUD"), "Été CHAUD")
    assert_equal(title_first_word("你好 世界"), "你好 世界")
    assert_equal(title_first_word(""), "")


def test_cli_121_122_124_title_first_word_whitespace() raises:
    """CLI-121: whitespace is preserved; CLI-122: empty and whitespace-only
    strings are unchanged; CLI-124: later letters of the word lowercase."""
    assert_equal(title_first_word("\t\n  hello\tworld"), "\t\n  Hello\tworld")
    assert_equal(title_first_word(""), "")
    assert_equal(title_first_word("   \t\n"), "   \t\n")
    assert_equal(title_first_word("hELLO there"), "Hello there")
    assert_equal(title_first_word("don't stop"), "Don't stop")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
