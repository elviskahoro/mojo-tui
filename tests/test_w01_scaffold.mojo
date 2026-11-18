"""W0.1 scaffold smoke tests.

Task W0.1 of the tui work breakdown: repo scaffold with package `tui` and
modules `term style tone tea bubbles huh log pflag cobra fang` (D14). The
imports below are the assertion: if any module is missing, this file fails to
compile and `pixi run test` goes red. Functional per-requirement tests arrive
with the wave tasks; each will name its requirement IDs (TERM-, STY-, RT-,
... ) in the test name or docstring.
"""

from std.testing import TestSuite, assert_true

from tui import cobra
from tui import fang
from tui import huh
from tui import log
from tui import pflag
from tui import bubbles
from tui import style
from tui import tea
from tui import term
from tui import tone


def test_w01_package_modules_present() raises:
    # W0.1 / D14: the ten modules above must be importable from `tui`.
    assert_true(True)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
