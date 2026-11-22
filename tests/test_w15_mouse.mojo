"""W1.5 mouse model tests (00 §4.7; goldens tests/goldens/ultraviolet/
keys/mouse_string.json, keys/mouse_pixel_to_cell.json,
encode/mode_encoders.json, events/event_methods.json).

Requirement IDs covered here:

- TERM-071 (00 §4.7, MUST): the X11 button constants and their names —
  none/left/middle/right/wheelup..wheelright/backward/forward/button10/
  button11 — the vocabulary the button byte decodes into (the bit
  splitting itself is exercised byte-exact in test_w15_decoder.mojo).
- TERM-074 (MUST): mouse tracking modes — None resets 9/1000/1002/1003,
  Press=9, Click=1000, Drag=1002, Motion=1003. Golden: the five
  EncodeMouseMode rows, byte-exact.
- TERM-075 (MUST): mouse encodings — Legacy resets 1006/1015/1016,
  SGR=1006, SGRPixel=1016. Golden: the three EncodeMouseEncoding rows.
- TERM-076 (MUST): `mouse_pixel_to_cell` scales by col/xpixel and
  row/ypixel (integer division), 0 when a pixel dimension is 0, button
  and mods preserved. Golden: every mouse_pixel_to_cell row.
- TERM-077 (SHOULD): `Mouse.string()` — ctrl+alt+shift order, `wheelup`,
  `motion` (no button), `unknown` (unnamed button). Golden: all 13
  buttons x the 14 modifier sets of keys/mouse_string.json, plus the
  mouse/paste event String() rows of events/event_methods.json.
- TERM-082 (00 §4.8, MUST): bracketed paste enable/disable encodes
  `CSI ? 2004 h/l`. Golden: both EncodeBracketedPaste rows.
"""

from std.testing import TestSuite, assert_equal, assert_true

from tui.term.key import KeyMod
from tui.term.mouse import (
    Mouse,
    Winsize,
    encode_bracketed_paste,
    encode_mouse_encoding,
    encode_mouse_mode,
    mouse_button_string,
    mouse_pixel_to_cell,
    MOUSE_ENCODING_LEGACY,
    MOUSE_ENCODING_SGR,
    MOUSE_ENCODING_SGR_PIXEL,
    MOUSE_MODE_CLICK,
    MOUSE_MODE_DRAG,
    MOUSE_MODE_MOTION,
    MOUSE_MODE_NONE,
    MOUSE_MODE_PRESS,
)
from tui.term.decoder import (
    event_string,
    mouse_event,
    paste_event,
    EVENT_MOUSE_CLICK,
    EVENT_MOUSE_MOTION,
    EVENT_MOUSE_RELEASE,
    EVENT_MOUSE_WHEEL,
    EVENT_PASTE,
)

from tests.w15_mouse_data import (
    w15_button_string_cases,
    w15_event_string_cases,
    w15_mods,
    w15_mouse_encoding_cases,
    w15_mouse_mode_cases,
    w15_paste_encode_cases,
    w15_pixel_cases,
)


def test_w15_term_071_077_button_names_and_strings() raises:
    """TERM-071/TERM-077: button names and Mouse.string() under the golden
    modifier sweep (only ctrl, alt, shift print; none is skipped;
    unnamed buttons render `unknown`)."""
    var mods = w15_mods()
    for c in w15_button_string_cases():
        assert_equal(
            mouse_button_string(c.button),
            c.button_string,
        )
        for i in range(len(mods)):
            var m = Mouse(0, 0, c.button, KeyMod(mods[i]))
            assert_equal(
                m.string(),
                c.strings[i],
            )


def test_w15_term_076_mouse_pixel_to_cell() raises:
    """TERM-076: pixel coordinates scale into cell coordinates with
    integer division; a zero pixel dimension yields 0; button and mods
    pass through."""
    for c in w15_pixel_cases():
        var got = mouse_pixel_to_cell(
            Mouse(c.in_x, c.in_y, c.out_button, KeyMod(c.out_mod)),
            Winsize(c.col, c.row, c.xpixel, c.ypixel),
        )
        assert_equal(got.x, c.out_x)
        assert_equal(got.y, c.out_y)
        assert_equal(got.button, c.out_button)
        assert_equal(got.mod.bits, c.out_mod)


def test_w15_term_074_mouse_mode_bytes() raises:
    """TERM-074: tracking-mode encoder bytes, pinned by the golden."""
    var expected = {
        "EncodeMouseMode none": MOUSE_MODE_NONE,
        "EncodeMouseMode press": MOUSE_MODE_PRESS,
        "EncodeMouseMode click": MOUSE_MODE_CLICK,
        "EncodeMouseMode drag": MOUSE_MODE_DRAG,
        "EncodeMouseMode motion": MOUSE_MODE_MOTION,
    }
    for c in w15_mouse_mode_cases():
        assert_equal(encode_mouse_mode(expected[c.name]), c.out_str)


def test_w15_term_075_mouse_encoding_bytes() raises:
    """TERM-075: encoding-mode encoder bytes, pinned by the golden."""
    var expected = {
        "EncodeMouseEncoding legacy": MOUSE_ENCODING_LEGACY,
        "EncodeMouseEncoding sgr": MOUSE_ENCODING_SGR,
        "EncodeMouseEncoding sgr-pixel": MOUSE_ENCODING_SGR_PIXEL,
    }
    for c in w15_mouse_encoding_cases():
        assert_equal(encode_mouse_encoding(expected[c.name]), c.out_str)


def test_w15_term_082_bracketed_paste_bytes() raises:
    """TERM-082: bracketed paste enable/disable bytes, pinned by the
    golden."""
    for c in w15_paste_encode_cases():
        var enable = c.name == "EncodeBracketedPaste true"
        assert_equal(encode_bracketed_paste(enable), c.out_str)


def test_w15_term_077_event_strings() raises:
    """TERM-077: the mouse event String() renderings (motion gets its
    suffix) and PasteEvent.String() == content, pinned by the golden's
    event_methods rows."""
    for c in w15_event_string_cases():
        if c.kind == EVENT_PASTE:
            var e = paste_event(c.text)
            assert_equal(event_string(e), c.str_out)
            assert_equal(event_string(e), c.text)
        else:
            var e = mouse_event(c.kind, Mouse(c.x, c.y, c.button, KeyMod(c.mod)))
            # the golden rows pin exactly these kinds
            assert_true(
                c.kind == EVENT_MOUSE_CLICK
                or c.kind == EVENT_MOUSE_RELEASE
                or c.kind == EVENT_MOUSE_WHEEL
                or c.kind == EVENT_MOUSE_MOTION
            )
            assert_equal(event_string(e), c.str_out)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
