"""COB-340..COB-348: completion scripts against the cobra goldens."""

from std.testing import TestSuite, assert_equal

from tui.cobra.scripts import (
    gen_bash_completion,
    gen_bash_completion_v2,
    gen_fish_completion,
    gen_powershell_completion,
    gen_zsh_completion,
)

from tests.cobra_script_data import script_goldens


def _gen(variant: String, name: String) raises -> String:
    if variant == "bash-v1":
        return gen_bash_completion(name)
    if variant == "bash-v2":
        return gen_bash_completion_v2(name, True)
    if variant == "bash-v2-nodesc":
        return gen_bash_completion_v2(name, False)
    if variant == "zsh":
        return gen_zsh_completion(name, True)
    if variant == "zsh-nodesc":
        return gen_zsh_completion(name, False)
    if variant == "fish":
        return gen_fish_completion(name, True)
    if variant == "fish-nodesc":
        return gen_fish_completion(name, False)
    if variant == "powershell":
        return gen_powershell_completion(name, False)
    if variant == "powershell-desc":
        return gen_powershell_completion(name, True)
    raise Error("unknown variant " + variant)


def test_cob_340_348_scripts_match_goldens() raises:
    """COB-340..COB-348: byte-identical scripts for plain and dashed names."""
    var g = script_goldens()
    for i in range(0, len(g), 3):
        var got = _gen(g[i], g[i + 1])
        assert_equal(got.byte_length(), g[i + 2].byte_length(), g[i] + " " + g[i + 1])
        assert_equal(got, g[i + 2], g[i] + " " + g[i + 1])


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
