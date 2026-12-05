"""FORM-179..185: the default key map against
tests/goldens/huh/keymap/default.json (keys, help text, enabled state)."""

from std.testing import TestSuite, assert_equal, assert_false, assert_true

from tui.huh.keymap import new_default_keymap

from tests.huh_keymap_data import keymap_rows


def test_form_179_to_185_default_keymap() raises:
    """FORM-179..185: every binding of every section."""
    var m = new_default_keymap()
    var r = keymap_rows()
    assert_equal(len(m.names) * 6, len(r))
    for i in range(0, len(r), 6):
        var idx = m.index_of(r[i], r[i + 1])
        assert_equal(idx >= 0, True, r[i] + "." + r[i + 1] + " missing")
        var b = m.bindings[idx].copy()
        assert_equal("|".join(b.keys()), r[i + 2], r[i] + "." + r[i + 1])
        assert_equal(b.help().key, r[i + 3], r[i + 1] + " help key")
        assert_equal(b.help().desc, r[i + 4], r[i + 1] + " help desc")
        var en = String("1") if b.enabled() else String("0")
        assert_equal(en, r[i + 5], r[i + 1] + " enabled")


def test_form_186_187_keymap_copies_and_disabled() raises:
    """FORM-186: a copied key map is independent, so disabling a binding in
    the copy leaves the original alone; FORM-187: a disabled binding never
    matches."""
    var a = new_default_keymap()
    var b = a.copy()
    var i = b.index_of("Select", "Up")
    assert_true(i >= 0)
    b.bindings[i].set_enabled(False)
    assert_true(a.get("Select", "Up").enabled())
    assert_false(b.get("Select", "Up").enabled())
    assert_true(a.get("Select", "Up").matches("up"))
    assert_false(b.get("Select", "Up").matches("up"))


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
