"""TERM-038, TERM-039, TERM-040: direct decoder tests for HT/CR/ESC, DEL/BS
and SP (the goldens in test_w13_input_decoder.mojo cover them as a range)."""

from std.testing import TestSuite, assert_equal, assert_true

from tui.term.decoder import EventDecoder, LegacyKeyEncoding, EV_KEY_PRESS
from tui.term.key import (
    KEY_BACKSPACE,
    KEY_DELETE,
    KEY_ENTER,
    KEY_ESCAPE,
    KEY_SPACE,
    KEY_TAB,
    MOD_CTRL,
)


def _dec(b: Int, legacy: LegacyKeyEncoding) raises -> Tuple[Int, Int, Int, String]:
    """(code, mod, consumed, text) of the single-byte key press."""
    var d = EventDecoder(legacy)
    var buf = List[UInt8]()
    buf.append(UInt8(b))
    var r = d.decode(buf, 0)
    assert_equal(r[1].tag, EV_KEY_PRESS)
    return (r[1].key.code, r[1].key.mod.bits, r[0], r[1].key.text)


def test_term_038_ht_cr_esc() raises:
    """TERM-038: HT -> Tab (ctrl+i with CtrlI), CR -> Enter (ctrl+m with
    CtrlM), ESC -> Escape (ctrl+[ with CtrlOpenBracket)."""
    var plain = LegacyKeyEncoding(0)
    var t = _dec(0x09, plain)
    assert_equal(t[0], KEY_TAB)
    assert_equal(t[1], 0)
    var c = _dec(0x0D, plain)
    assert_equal(c[0], KEY_ENTER)
    assert_equal(c[1], 0)
    var e = _dec(0x1B, plain)
    assert_equal(e[0], KEY_ESCAPE)
    assert_equal(e[1], 0)
    var ti = _dec(0x09, plain.ctrl_i(True))
    assert_equal(ti[0], Int(ord("i")))
    assert_equal(ti[1], MOD_CTRL)
    var cm = _dec(0x0D, plain.ctrl_m(True))
    assert_equal(cm[0], Int(ord("m")))
    assert_equal(cm[1], MOD_CTRL)
    # A lone ESC byte is the Escape key before the control table is
    # consulted (upstream parseSequence), so CtrlOpenBracket does not change
    # it here; the flag only applies to the C0 mapping itself.
    var eb = _dec(0x1B, plain.ctrl_open_bracket(True))
    assert_equal(eb[0], KEY_ESCAPE)


def test_term_039_del_bs() raises:
    """TERM-039: DEL -> Backspace; with the Backspace flag -> Delete.
    BS (0x08) -> ctrl+h."""
    var plain = LegacyKeyEncoding(0)
    var d = _dec(0x7F, plain)
    assert_equal(d[0], KEY_BACKSPACE)
    var dd = _dec(0x7F, plain.backspace(True))
    assert_equal(dd[0], KEY_DELETE)
    var bs = _dec(0x08, plain)
    assert_equal(bs[0], Int(ord("h")))
    assert_equal(bs[1], MOD_CTRL)


def test_term_040_space() raises:
    """TERM-040: SP -> KeyPress{Code: Space, Text: " "}."""
    var s = _dec(0x20, LegacyKeyEncoding(0))
    assert_equal(s[0], KEY_SPACE)
    assert_equal(s[3], " ")
    assert_equal(s[2], 1)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
