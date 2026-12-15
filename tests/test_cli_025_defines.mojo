"""CLI-025: build info from compile-time defines (-D CHARM_VERSION, -D CHARM_COMMIT).

The same file runs in two modes. Plain (`mojo run`, the normal suite) checks the
no-define fallback; scripts/run_cli025_defines.py re-runs it with
`-D CHARM_VERSION=v1.2.3 -D CHARM_COMMIT=abcdef1234567` (extras part of
scripts/test.sh) and checks the build info is picked up, shortened to 7 chars,
and that an explicit Settings.version wins over it.
"""

from std.sys.defines import is_defined
from std.testing import TestSuite, assert_equal

from tui.cobra import Command, CommandTree, NoState, Sink
from tui.fang.execute import Settings, execute


def _version_out(s: Settings) raises -> String:
    var tree = CommandTree[NoState](Command[NoState]("simple")^, NoState())
    var root = tree.root()
    var ob = Sink.to_buffer()
    var eb = Sink.to_buffer()
    tree.set_out(root, ob)
    tree.set_err(root, eb)
    _ = execute(tree, ["--version"], s)
    return ob.text()


def test_cli_025_build_info_from_defines() raises:
    """CLI-025: defines feed Settings; no defines means no build info."""
    var s = Settings()
    comptime if is_defined["CLI025_EXPECT_DEFINES"]():
        # The runner demands the defined branch below (never the fallback).
        comptime assert is_defined["CHARM_VERSION"]()
    comptime if is_defined["CHARM_VERSION"]():
        assert_equal(s.build_version, "v1.2.3")
        assert_equal(s.build_commit, "abcdef1234567")
        assert_equal(_version_out(s), "simple version v1.2.3 (abcdef1)\n")
        # An explicit version overrides the build info entirely.
        var e = Settings()
        e.version = "v9.9.9"
        assert_equal(_version_out(e), "simple version v9.9.9\n")
    else:
        assert_equal(s.build_version, "")
        assert_equal(s.build_commit, "")
        assert_equal(
            _version_out(s), "simple version unknown (built from source)\n"
        )


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
