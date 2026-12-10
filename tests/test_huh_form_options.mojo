"""FORM-001, 002, 006, 009, 010: form defaults, key map and program options."""

from std.testing import TestSuite, assert_equal, assert_true, assert_false

from tui.huh.form import (
    Form,
    FormField,
    ProgramOption,
    PO_OUTPUT,
    PO_INPUT,
    PO_OTHER,
)
from tui.huh.keymap import KeyMap, new_default_keymap


def _form() -> Form:
    var g = List[FormField]()
    var opts: List[String] = ["a", "b"]
    g.append(FormField.choose("pick", opts))
    var gs = List[List[FormField]]()
    gs.append(g^)
    return Form(gs^)


def test_form_001_defaults_stderr_and_default_keymap() raises:
    """FORM-001, FORM-002: the form holds the default keymap from construction, program output on stderr, no results.
    """
    var f = _form()
    assert_equal(len(f.program_options), 1)
    assert_equal(f.program_options[0].kind, PO_OUTPUT)
    assert_equal(f.program_options[0].fd, 2)
    var d = new_default_keymap()
    assert_equal(len(f.keymap.names), len(d.names))
    assert_equal(f.nav.results.get_string("pick"), "")


def test_form_006_with_keymap_none_changes_nothing() raises:
    """FORM-006: `with_keymap(None)` keeps the key map; Some replaces it."""
    var f = _form()
    var n = len(f.keymap.names)
    f.with_keymap(Optional[KeyMap](None))
    assert_equal(len(f.keymap.names), n)
    var km = KeyMap()
    var ks: List[String] = ["x"]
    km.add("Form", "Quit", ks)
    f.with_keymap(Optional[KeyMap](km^))
    assert_equal(len(f.keymap.names), 1)


def test_form_009_output_input_add_options() raises:
    """FORM-009: with_output/with_input set accessible IO and add options."""
    var f = _form()
    assert_equal(f.accessible_output, 1)
    assert_equal(f.accessible_input, 0)
    f.with_output(5)
    f.with_input(6)
    assert_equal(f.accessible_output, 5)
    assert_equal(f.accessible_input, 6)
    assert_equal(len(f.program_options), 3)
    assert_equal(f.program_options[1].kind, PO_OUTPUT)
    assert_equal(f.program_options[2].kind, PO_INPUT)


def test_form_010_program_options_replace_all() raises:
    """FORM-010: with_program_options drops the default and earlier options."""
    var f = _form()
    f.with_output(5)
    var opts = List[ProgramOption]()
    opts.append(ProgramOption(PO_OTHER, -1, "alt-screen"))
    f.with_program_options(opts^)
    assert_equal(len(f.program_options), 1)
    assert_equal(f.program_options[0].name, "alt-screen")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
