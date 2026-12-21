"""FORM-082, 105, 119, 131, 135, 097: forms driven by raw terminal bytes
(arrows, DEL, ESC-CR, LF) decoded by the terminal decoder, against the huh
goldens."""

from std.testing import TestSuite, assert_equal

from tui.huh.form import Form, FormField
from tui.huh.input import feed_bytes


comptime G = "tests/goldens/huh/"


def _golden(rel: String) raises -> String:
    with open(String(G) + rel, "r") as f:
        return f.read()


def _one(var f: FormField) -> Form:
    var g = List[FormField]()
    g.append(f^)
    var gs = List[List[FormField]]()
    gs.append(g^)
    return Form(gs^)


def test_input_backspace_and_space_bytes() raises:
    """DEL is backspace; a plain space is typed as a space."""
    var e = FormField.input("k")
    e.title = "Edit"
    var f = _one(e^)
    feed_bytes(f, "hello\x7f\x7f")
    assert_equal(f.view(), _golden("input/backspace.stripped.golden"))
    var n = FormField.input("n")
    n.title = "Name"
    n.description = "Your full name."
    n.placeholder = "Jane Doe"
    var g = _one(n^)
    feed_bytes(g, "Ada Lovelace")
    assert_equal(g.view(), _golden("input/title_desc_typed.stripped.golden"))


def test_multiselect_arrow_bytes() raises:
    """The x key, a CSI down arrow and a space toggle options (golden two_toggled)."""
    var colors: List[String] = ["Red", "Green", "Blue", "Yellow", "Purple"]
    var m = FormField.multiple("k", colors)
    m.title = "Colors"
    var f = _one(m^)
    feed_bytes(f, "\x1b[A")
    assert_equal(f.view(), _golden("multiselect/up_clamps.stripped.golden"))
    feed_bytes(f, "x\x1b[B \x1b[B\x1b[B")
    assert_equal(f.view(), _golden("multiselect/two_toggled.stripped.golden"))


def test_select_wrap_arrow_bytes() raises:
    """Up on the first option wraps to the last, down wraps back."""
    var colors: List[String] = ["Red", "Green", "Blue", "Yellow", "Purple"]
    var s = FormField.choose("k", colors)
    s.title = "Color"
    var f = _one(s^)
    feed_bytes(f, "\x1b[A")
    assert_equal(f.view(), _golden("select/wrap_up_from_top.stripped.golden"))
    feed_bytes(f, "\x1b[B")
    assert_equal(f.view(), _golden("select/wrap_down_from_bottom.stripped.golden"))


def test_text_newline_bytes() raises:
    """ESC-CR (alt+enter) and LF (ctrl+j) insert newlines (golden multiline)."""
    var t = FormField.textarea("k")
    t.title = "Poem"
    var f = _one(t^)
    feed_bytes(f, "roses are red\x1b\rviolets are blue\nend")
    assert_equal(f.view(), _golden("text/multiline.stripped.golden"))


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
