"""TONE-062: the charmtone palette guide, byte-exact against
tests/goldens/tone/cli/guide.<light|dark>.<profile>.golden (TONE-053 colours)."""

from std.testing import TestSuite, assert_equal

from tui.style.profile import (
    profile_write,
    PROFILE_ANSI,
    PROFILE_ANSI256,
    PROFILE_ASCII,
    PROFILE_NOTTY,
    PROFILE_TRUECOLOR,
)
from tui.tone import render_guide


def _golden(bg: String, profile: String) raises -> String:
    with open(
        "tests/goldens/tone/cli/guide." + bg + "." + profile + ".golden", "r"
    ) as f:
        return f.read()


def test_tone_062_guide_truecolor() raises:
    """TONE-062: dark and light truecolor guide match the goldens."""
    assert_equal(render_guide(True), _golden("dark", "truecolor"))
    assert_equal(render_guide(False), _golden("light", "truecolor"))


def test_tone_062_guide_profiles() raises:
    """TONE-062, TONE-053: every profile downsample matches the goldens."""
    for dark in range(2):
        var g = render_guide(dark == 1)
        var bg = String("dark") if dark == 1 else String("light")
        assert_equal(profile_write(g, PROFILE_ANSI256), _golden(bg, "ansi256"))
        assert_equal(profile_write(g, PROFILE_ANSI), _golden(bg, "ansi"))
        assert_equal(profile_write(g, PROFILE_ASCII), _golden(bg, "ascii"))
        assert_equal(profile_write(g, PROFILE_NOTTY), _golden(bg, "notty"))


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
