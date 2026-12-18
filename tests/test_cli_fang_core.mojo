"""CLI-023, CLI-024, CLI-102, CLI-103 and usage-error sniffing against the fang goldens."""

from std.testing import TestSuite, assert_equal, assert_true

from tui.fang.core import (
    ansi_color_scheme,
    default_color_scheme,
    is_usage_error,
    resolve_version,
)

from tests.fang_unit_data import color_scheme_rows, usage_error_rows


def test_cli_102_103_color_schemes() raises:
    """CLI-102, CLI-103: every slot of the four goldens."""
    var r = color_scheme_rows()
    var i = 0
    var seen = 0
    while i < len(r):
        var name = r[i]
        var dark = r[i + 1] == "dark"
        i += 2
        var sc = default_color_scheme(dark) if name == "default" else ansi_color_scheme(
            dark
        )
        while r[i] != "--":
            var kv = r[i].split("=", 1)
            assert_equal(
                sc.get(String(kv[0])), String(kv[1]), name + " " + String(kv[0])
            )
            i += 1
        i += 1
        seen += 1
    assert_equal(seen, 4)


def test_usage_error_sniffing() raises:
    """Prefix sniffing matches the golden table."""
    var r = usage_error_rows()
    for i in range(0, len(r), 2):
        assert_equal(is_usage_error(r[i]), r[i + 1] == "1", r[i])


def test_cli_023_024_versions() raises:
    """CLI-022, CLI-023, CLI-024: commit suffix needs >= 7 chars; build info fallback.
    """
    assert_equal(resolve_version("v1.2.3", "abcdef1", "", ""), "v1.2.3 (abcdef1)")
    assert_equal(resolve_version("v1.2.3", "aaabbb", "", ""), "v1.2.3")
    assert_equal(
        resolve_version("v1.2.3", "a" * 40, "", ""), "v1.2.3 (" + "a" * 7 + ")"
    )
    assert_equal(resolve_version("", "", "", ""), "unknown (built from source)")
    assert_equal(
        resolve_version("", "abcdef1234", "", ""),
        "unknown (built from source) (abcdef1)",
    )
    assert_equal(resolve_version("", "x", "v9", "1234567890"), "v9 (1234567)")


def test_cli_100_scheme_has_17_slots() raises:
    """CLI-100: the default colour scheme defines exactly 17 slots."""
    assert_equal(len(default_color_scheme(True).names), 17)
    assert_equal(len(default_color_scheme(False).names), 17)
    assert_equal(len(ansi_color_scheme(True).names), 17)


def test_cli_106_plain_goldens_have_no_escapes() raises:
    """CLI-106: the non-TTY fang goldens contain zero escape bytes."""
    var paths: List[String] = [
        "tests/goldens/fang/w45/plain/simple/help.golden",
        "tests/goldens/fang/w45/plain/simple/error.golden",
        "tests/goldens/fang/version/without-version-help.golden",
    ]
    for p in paths:
        with open(p, "r") as f:
            assert_true(not ("\x1b" in f.read()))


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
