"""W1.4 Kitty keyboard protocol tests (00 §4.6).

Requirement IDs covered here (all golden data comes from
tests/w14_kitty_data.mojo, generated from tests/goldens/ultraviolet/ per
decision D16 — see tools/goldens/gen_w14_data.py for the consumed files):

- TERM-059 (MUST): `CSI code[:shifted[:base]] ; mods[:event] ; text u`
  parses into Key — the code resolves through kittyKeyMap (functional keys
  57344-57454, the C0 mappings) or becomes the code point, with invalid
  runes replaced by U+FFFD; the shifted/base sub-fields only land when
  printable.
- TERM-060 (MUST): kitty modifiers are `mods-1` in kitty bit order
  (shift=1 alt=2 ctrl=4 super=8 hyper=16 meta=32 caps=64 num=128), mapped
  onto the UV modifier bits (super/hyper/meta swapped on purpose).
- TERM-061 (MUST): event type 2 sets IsRepeat, 3 yields KeyRelease.
- TERM-062 (MUST): any modifier other than shift clears the text; the
  third field appends text code points.
- TERM-063 (MUST): with no text, keypad keys produce their character and
  printable codes produce text (shifted code, else upper-case under
  shift/caps, else lower-case), ignoring NumLock.
- TERM-064 (MUST): `CSI <n> ~` and `CSI 1 ; m:e <letter>` with the kitty
  event-type sub-parameter produce repeat/release events too.
- TERM-065 (MUST): `CSI ? <flags> u` -> KeyboardEnhancementsEvent. Spec
  correction: `CSI ? u` (no flags parameter) reports flags 0, not -1 —
  ultraviolet's parseCsi zero-initialises its parameter array, and the
  golden pins the actual behaviour (docs/spec-corrections.md).
- TERM-066 (MUST): KeyboardEnhancementsEvent.Contains/Supports* map the
  five enhancement bits; NewKeyboardEnhancements(flags <= 0) is empty and
  only reads bits 1 and 2; Flags() round-trips all five switches.
- TERM-067 (MUST): enabling enhancements writes `CSI = <flags> ; 1 u`; no
  enhancements (upstream nil) writes the reset `CSI = 0 ; 1 u`.
- TERM-068 (MUST): Keystroke modifier order ctrl, alt, shift, meta, hyper,
  super, omitted when the key is that modifier; space -> "space"; BaseCode
  preferred over Code; String() returns the text unless empty or " ".
- TERM-069 (MUST): MatchString parses "+".join(mods, key) specs; a
  printable spec under only shift/caps also matches by text.

Not covered here (owned by later tasks, no goldens faked): the scanner
lookup table and legacy-key flags (W1.3, TERM-042/TERM-057/TERM-058), the
non-kitty CSI/SS3/xterm key surface (W1.3, TERM-044..TERM-056), mouse,
paste, focus (W1.5), and the remaining terminal replies (W1.6). The
screen-level re-assertion of the kitty flags on alt-screen enter/exit and
reset (the TERM-179/TERM-180/TERM-067 rows of
screen/altscreen_with_visible_cursor_and_kitty) is already asserted by
tests/test_w111_screen.mojo, and the rest of decode/csi_tilde_keys.json
(TERM-050/TERM-051/TERM-081) belongs to W1.3/W1.5.
"""

from std.collections import List, Optional
from std.testing import TestSuite, assert_equal, assert_true

from tui.term.key import Key, KeyMod, KeyPressEvent, KeyReleaseEvent
from tui.term.kitty import (
    KeyboardEnhancementsEvent,
    UnknownCsiEvent,
    decode_kitty,
    parse_keyboard_enhancements,
)
from tui.term.screen import (
    KeyboardEnhancements,
    encode_keyboard_enhancements,
    new_keyboard_enhancements,
)

from tests.w14_kitty_data import (
    DecodeCase,
    decode_cases,
    enhancements_cases,
    enhancements_struct_case,
    keystroke_cases,
    keystroke_mods,
    string_key_cases,
    match_cases,
    match_specs,
    encoder_cases,
    event_method_cases,
)

# DecodeCase tags (see tests/w14_kitty_data.mojo).
comptime TAG_059 = 0
comptime TAG_060 = 1
comptime TAG_061 = 2
comptime TAG_062 = 3
comptime TAG_063 = 4
comptime TAG_064 = 5
comptime TAG_065 = 6


def _run_decode(c: DecodeCase) raises -> None:
    """Decode one golden input and assert every event field."""
    var res = decode_kitty(c.data)
    assert_true(res[0] == c.n, c.name + ": consumed " + String(res[0]))
    var ev = res[1]
    if c.kind == 0:
        assert_true(ev.isa[KeyPressEvent](), c.name + ": is KeyPress")
        var kp = ev.unsafe_get[KeyPressEvent]()
        assert_true(kp.key.code == c.code, c.name + ": code")
        assert_true(kp.key.mod.bits == c.mod_bits, c.name + ": mod")
        assert_true(kp.key.text == c.text, c.name + ": text")
        assert_true(kp.key.shifted_code == c.shifted_code, c.name + ": shifted")
        assert_true(kp.key.base_code == c.base_code, c.name + ": base")
        assert_true(kp.key.is_repeat == c.is_repeat, c.name + ": is_repeat")
        assert_true(kp.string() == c.string, c.name + ": string()")
        assert_true(kp.keystroke() == c.keystroke, c.name + ": keystroke()")
    elif c.kind == 1:
        assert_true(ev.isa[KeyReleaseEvent](), c.name + ": is KeyRelease")
        var kr = ev.unsafe_get[KeyReleaseEvent]()
        assert_true(kr.key.code == c.code, c.name + ": code")
        assert_true(kr.key.mod.bits == c.mod_bits, c.name + ": mod")
        assert_true(kr.key.text == c.text, c.name + ": text")
        assert_true(kr.key.shifted_code == c.shifted_code, c.name + ": shifted")
        assert_true(kr.key.base_code == c.base_code, c.name + ": base")
        assert_true(kr.key.is_repeat == c.is_repeat, c.name + ": is_repeat")
        assert_true(kr.string() == c.string, c.name + ": string()")
        assert_true(kr.keystroke() == c.keystroke, c.name + ": keystroke()")
    elif c.kind == 2:
        assert_true(ev.isa[KeyboardEnhancementsEvent](), c.name + ": is enhancements")
        assert_true(
            ev.unsafe_get[KeyboardEnhancementsEvent]().flags == c.flags,
            c.name + ": flags",
        )
    else:
        assert_true(ev.isa[UnknownCsiEvent](), c.name + ": is unknown csi")
        assert_true(
            ev.unsafe_get[UnknownCsiEvent]().data == c.raw, c.name + ": raw bytes"
        )


def _filtered(tag: Int) -> List[DecodeCase]:
    var rows = List[DecodeCase]()
    var all = decode_cases()
    for i in range(len(all)):
        if all[i].tag == tag:
            rows.append(all[i].copy())
    return rows^


def test_w14_term_059_csi_u_codes() raises:
    # TERM-059: plain code points, every functional code 57344-57454, the
    # C0 mappings, invalid runes -> U+FFFD, and the shifted/base
    # sub-parameter rows — all byte-exact against the golden.
    var rows = _filtered(TAG_059)
    assert_true(len(rows) >= 120, "TERM-059 golden rows present")
    for c in rows:
        _run_decode(c)


def test_w14_term_060_kitty_modifiers() raises:
    # TERM-060: mods-1 in kitty bit order -> UV modifier bits, including
    # the deliberate super/hyper/meta swap and the lock states.
    var rows = _filtered(TAG_060)
    assert_true(len(rows) >= 30, "TERM-060 golden rows present")
    for c in rows:
        _run_decode(c)


def test_w14_term_061_event_types() raises:
    # TERM-061: event type 2 marks a repeat (still a press), 3 a release.
    var rows = _filtered(TAG_061)
    assert_true(len(rows) >= 12, "TERM-061 golden rows present")
    for c in rows:
        _run_decode(c)


def test_w14_term_062_text_modifiers() raises:
    # TERM-062: modifiers beyond shift clear the text; the third field
    # appends text code points (including sub-parameter lists).
    var rows = _filtered(TAG_062)
    assert_true(len(rows) >= 6, "TERM-062 golden rows present")
    for c in rows:
        _run_decode(c)


def test_w14_term_063_text_generation() raises:
    # TERM-063: keypad keys produce their character; printable codes
    # produce the shifted code if present, else the upper-case under
    # shift/caps, else the lower-case; NumLock is ignored for text.
    var rows = _filtered(TAG_063)
    assert_true(len(rows) >= 6, "TERM-063 golden rows present")
    for c in rows:
        _run_decode(c)


def test_w14_term_064_tilde_letter_event_types() raises:
    # TERM-064: `CSI <n> ~` and `CSI 1 ; m:e <letter>` with the kitty
    # event-type sub-parameter also produce repeat/release events (the
    # five csi_tilde_keys.json rows with ':' inputs plus the letter/tilde
    # rows of kitty_keyboard.json).
    var rows = _filtered(TAG_064)
    assert_true(len(rows) >= 8, "TERM-064 golden rows present")
    for c in rows:
        _run_decode(c)


def test_w14_term_065_keyboard_enhancements_report() raises:
    # TERM-065: `CSI ? <flags> u` -> KeyboardEnhancementsEvent{flags}.
    # Spec correction (docs/spec-corrections.md): `CSI ? u` reports flags
    # 0 — ultraviolet's zero-initialised parameter slot — not the -1 the
    # spec prose claims; the golden pins 0 and so does the port.
    var rows = _filtered(TAG_065)
    assert_true(len(rows) >= 6, "TERM-065 golden rows present")
    for c in rows:
        _run_decode(c)
    # flags -1 is the documented default for an empty parameter list; on
    # this surface the '?' prefix byte is always scanned as a parameter
    # byte, so a decoded report never sees an empty list.
    var empty = List[Int]()
    assert_equal(parse_keyboard_enhancements(empty), -1)


def test_w14_term_066_enhancements_flags() raises:
    # TERM-066: event Contains/Supports* bit mapping and the
    # NewKeyboardEnhancements/Flags round trip, flags -1..32.
    var rows = enhancements_cases()
    assert_equal(len(rows), 34)
    for c in rows:
        var e = KeyboardEnhancementsEvent(c.flags)
        assert_true(e.contains(3) == c.contains_1_and_2, "contains(3)")
        assert_true(
            e.supports_key_disambiguation() == c.disambiguation, "disambiguation"
        )
        assert_true(e.supports_key_releases() == c.key_releases, "key releases")
        assert_true(
            e.supports_uniform_key_layout() == c.uniform_key_layout,
            "uniform layout",
        )
        # NewKeyboardEnhancements: <= 0 is empty; only bits 1 and 2 are read.
        var ke = new_keyboard_enhancements(c.flags)
        assert_true(ke.flags() == c.new_rt, "NewKeyboardEnhancements round trip")
    # the full struct maps all five switches back to bits (golden: 30).
    var st = enhancements_struct_case()
    var all = KeyboardEnhancements(
        disambiguate_escape_codes=st.disambiguate,
        report_event_types=st.report_event_types,
        report_alternate_keys=st.report_alternate_keys,
        report_all_keys_as_escape_codes=st.report_all_keys_as_escape_codes,
        report_associated_text=st.report_associated_text,
    )
    assert_equal(all.flags(), st.flags)


def test_w14_term_067_encode_kitty_flags() raises:
    # TERM-067: enabling enhancements writes `CSI = <flags> ; 1 u`; the
    # nil form writes the reset `CSI = 0 ; 1 u`. NewKeyboardEnhancements
    # only sets bits 1/2, so flags 31 encodes as 3 (golden).
    var rows = encoder_cases()
    assert_equal(len(rows), 5)
    for c in rows:
        if c.flags < 0:
            assert_true(
                encode_keyboard_enhancements(Optional[KeyboardEnhancements](None))
                == c.out_bytes
            )
        else:
            assert_true(
                encode_keyboard_enhancements(
                    Optional[KeyboardEnhancements](new_keyboard_enhancements(c.flags))
                )
                == c.out_bytes
            )
    # the alt-screen/reset re-assertion of these bytes is W1.11's
    # test_w111_term_179_180_* goldens; nothing else is faked here.


def test_w14_term_068_string_and_keystroke() raises:
    # TERM-068: Keystroke for every named key code and sample runes under
    # 14 modifier sets (order ctrl, alt, shift, meta, hyper, super; lock
    # modifiers never print), plus String() vs Keystroke() and the event
    # String()/MatchString rows.
    var mods = keystroke_mods()
    var rows = keystroke_cases()
    assert_equal(len(rows), 154)
    for c in rows:
        for m in range(len(mods)):
            assert_true(
                Key(code=c.code, mod=KeyMod(mods[m])).keystroke()
                == String(c.keystrokes[m]),
                "keystroke code " + String(c.code) + " mod " + String(mods[m]),
            )
    var sk = string_key_cases()
    assert_equal(len(sk), 24)
    for c in sk:
        var k = Key(
            text=c.text,
            mod=KeyMod(c.mod_bits),
            code=c.code,
            shifted_code=c.shifted_code,
            base_code=c.base_code,
        )
        assert_true(k.string() == c.string, "String()")
        assert_true(k.keystroke() == c.keystroke, "Keystroke()")
    var em = event_method_cases()
    assert_equal(len(em), 4)
    for c in em:
        if c.is_release:
            var ev = KeyReleaseEvent(
                Key(text=c.text, mod=KeyMod(c.mod_bits), code=c.code)
            )
            assert_true(ev.string() == c.string)
            assert_true(ev.match_string("ctrl+a") == c.match_ctrl_a)
        else:
            var ev2 = KeyPressEvent(
                Key(text=c.text, mod=KeyMod(c.mod_bits), code=c.code)
            )
            assert_true(ev2.string() == c.string)
            assert_true(ev2.match_string("ctrl+a") == c.match_ctrl_a)


def test_w14_term_069_match_string() raises:
    # TERM-069: for each golden key, exactly the listed specs match (any
    # spec not listed does not — checked across the full spec list).
    var specs = match_specs()
    var rows = match_cases()
    assert_equal(len(rows), 20)
    for c in rows:
        var k = Key(
            text=c.text,
            mod=KeyMod(c.mod_bits),
            code=c.code,
            shifted_code=c.shifted_code,
            base_code=c.base_code,
        )
        for s in range(len(specs)):
            var expected = False
            for m in range(len(c.matches)):
                if c.matches[m] == s:
                    expected = True
            var got = k.match_string(String(specs[s]))
            assert_true(
                got == expected,
                "key code "
                + String(c.code)
                + " mod "
                + String(c.mod_bits)
                + " spec "
                + String(specs[s]),
            )


def test_w14_all_decode_cases() raises:
    # Guard against tag-partition mistakes: every consumed golden decode
    # row passes, whatever tag sorted it into a requirement test above.
    var rows = decode_cases()
    assert_equal(len(rows), 208)
    for c in rows:
        _run_decode(c)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
