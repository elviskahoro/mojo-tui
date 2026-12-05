"""W1.5 input-decode tests (00 §4.7-§4.8; goldens tests/goldens/
ultraviolet/decode/mouse_sgr.json, decode/mouse_x10.json, the paste rows
of decode/csi_tilde_keys.json and the focus/blur/colour-scheme rows of
decode/replies.json).

Requirement IDs covered here (every case byte-exact against its golden):

- TERM-070 (00 §4.7, MUST): SGR mouse `CSI < b;x;y M|m` with exactly 3
  params; 1-based wire coordinates become 0-based events; wrong param
  counts decode as unknown CSI carrying the raw bytes.
- TERM-071 (MUST): the button byte bits — buttons, shift/alt/ctrl
  modifiers, motion, wheel, extra buttons — for both SGR and X10.
- TERM-072 (MUST): wheel reports are always MouseWheel (never release,
  even with an `m` final); the motion bit makes MouseMotion even with an
  `m` final; otherwise `m` releases and `M` clicks.
- TERM-073 (MUST): X10 mouse `CSI M Cb Cx Cy` — 3 raw bytes after the
  final, each offset by 32 (coordinates one more), button 3 releases
  with no button, truncated reports are unknown CSI of `ESC [ M` with
  the leftovers decoding as plain keys.
- TERM-081 (00 §4.8, MUST, decode side): `CSI 200 ~` / `CSI 201 ~`
  decode as PasteStart/PasteEnd events (the scanner side is
  test_w15_scanner.mojo).
- TERM-083 (MUST): `CSI I` -> Focus, `CSI O` -> Blur.
- TERM-084 (MUST): `CSI ? 997 ; 1 n` -> dark colour scheme,
  `; 2 n` -> light; any other value is unknown CSI.

The remaining rows of csi_tilde_keys.json (VT220/rxvt keys) and
replies.json (device attributes, colour reports, ...) belong to W1.3 and
W1.6 and are not asserted here.
"""

from std.testing import TestSuite, assert_equal, assert_true

from tui.term.decoder import (
    ScanDecoder,
    event_string,
    EVENT_BLUR,
    EVENT_DARK_COLOR_SCHEME,
    EVENT_FOCUS,
    EVENT_KEY_PRESS,
    EVENT_LIGHT_COLOR_SCHEME,
    EVENT_MOUSE_CLICK,
    EVENT_MOUSE_MOTION,
    EVENT_MOUSE_RELEASE,
    EVENT_MOUSE_WHEEL,
    EVENT_PASTE_END,
    EVENT_PASTE_START,
    EVENT_UNKNOWN,
    EVENT_UNKNOWN_CSI,
)
from tui.term.key import KeyMod, mod_names

from tests.w15_decoder_data import (
    W15DecodeCase,
    hex_bytes,
    w15_focus_scheme_cases,
    w15_paste_marker_cases,
    w15_sgr_cases,
    w15_x10_cases,
)


def is_mouse_kind(kind: Int) -> Bool:
    return (
        kind == EVENT_MOUSE_CLICK
        or kind == EVENT_MOUSE_RELEASE
        or kind == EVENT_MOUSE_WHEEL
        or kind == EVENT_MOUSE_MOTION
    )


def assert_decode_case(c: W15DecodeCase) raises:
    """Run the stateless decode loop over the golden input: one step per
    call, asserting consumed bytes, event kind, payload and String()
    rendering for every step."""
    var buf = hex_bytes(c.input_hex)
    var pos = 0
    var step = 0
    while pos < len(buf):
        var res = ScanDecoder().decode(buf, pos)
        var consumed = res[0]
        var ev = res[1].copy()
        assert_true(step < len(c.steps), "more decode steps than golden")
        var g = c.steps[step].copy()
        assert_equal(consumed, g.n)
        assert_equal(ev.kind, g.kind)

        var ev_mod = 0
        if is_mouse_kind(ev.kind):
            assert_equal(ev.mouse.x, g.x)
            assert_equal(ev.mouse.y, g.y)
            assert_equal(ev.mouse.button, g.button)
            assert_equal(ev.mouse.mod.bits, g.mod)
            ev_mod = ev.mouse.mod.bits
        elif ev.kind == EVENT_KEY_PRESS:
            assert_equal(ev.key.code, g.code)
            assert_equal(ev.key.text, g.text)
            assert_equal(ev.key.mod.bits, g.mod)
            ev_mod = ev.key.mod.bits
        elif ev.kind == EVENT_UNKNOWN or ev.kind == EVENT_UNKNOWN_CSI:
            var want = hex_bytes(g.data_hex)
            assert_equal(len(ev.data), len(want))
            for i in range(len(ev.data)):
                assert_equal(Int(ev.data[i]), Int(want[i]))

        # TERM-071: the modifier bits render through the golden's mods
        # list (shift, alt, ctrl, meta, hyper, super, locks, never the
        # wheel/motion bits themselves).
        assert_equal(",".join(mod_names(KeyMod(ev_mod))), g.mods_csv)
        if g.has_str:
            assert_equal(event_string(ev), g.str_out)

        pos += consumed
        step += 1
    assert_equal(step, len(c.steps))


def test_w15_term_070_071_072_sgr_mouse() raises:
    """TERM-070, TERM-071, TERM-072: every SGR mouse golden case, byte-exact."""
    for c in w15_sgr_cases():
        assert_decode_case(c)


def test_w15_term_073_071_x10_mouse() raises:
    """TERM-073, TERM-071: every X10 mouse golden case, byte-exact, including
    the truncated reports that fall back to unknown CSI plus plain
    keys."""
    for c in w15_x10_cases():
        assert_decode_case(c)


def test_w15_term_081_paste_marker_decode() raises:
    """TERM-081: `CSI 200 ~` / `CSI 201 ~` decode as the paste start/end
    events (golden csi_tilde_keys rows)."""
    for c in w15_paste_marker_cases():
        assert_decode_case(c)
        var buf = hex_bytes(c.input_hex)
        var res = ScanDecoder().decode(buf, 0)
        if c.input_hex == "1b5b3230307e":
            assert_equal(res[1].kind, EVENT_PASTE_START)
        else:
            assert_equal(res[1].kind, EVENT_PASTE_END)


def test_w15_term_083_084_focus_blur_and_colour_scheme() raises:
    """TERM-083, TERM-084: focus, blur and the colour-scheme DSR replies
    (golden replies rows)."""
    for c in w15_focus_scheme_cases():
        assert_decode_case(c)
        var buf = hex_bytes(c.input_hex)
        var res = ScanDecoder().decode(buf, 0)
        if c.input_hex == "1b5b49":
            assert_equal(res[1].kind, EVENT_FOCUS)
        elif c.input_hex == "1b5b4f":
            assert_equal(res[1].kind, EVENT_BLUR)
        elif c.input_hex == "1b5b3f3939373b316e":
            assert_equal(res[1].kind, EVENT_DARK_COLOR_SCHEME)
        elif c.input_hex == "1b5b3f3939373b326e":
            assert_equal(res[1].kind, EVENT_LIGHT_COLOR_SCHEME)
        else:
            # 997;3 and anything else: unknown CSI with the raw bytes.
            assert_equal(res[1].kind, EVENT_UNKNOWN_CSI)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
