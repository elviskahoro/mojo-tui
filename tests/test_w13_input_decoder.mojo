"""W1.3 input decoder tests (00 §4.4-§4.5; goldens tests/goldens/ultraviolet).

Requirement IDs covered here (one test per ID, so `grep -r TERM-042 tests/`
finds them):

- TERM-031 (00 §4.4): empty buffer decodes to (0, nothing) — via
  decode/empty.json (inlined; the golden is a single object).
- TERM-032/TERM-033/TERM-034/TERM-035 (00 §4.4): lone ESC, introducer
  dispatch (7- and 8-bit), ESC+key alt handling, two-byte introducer
  fallbacks — via decode/esc_prefix.json + decode/sequences_and_partials.json.
- TERM-036 (00 §4.4): unhandled C1 bytes as ctrl+alt — via
  decode/high_bytes.json.
- TERM-037..TERM-041 (00 §4.4): NUL/HT/CR/ESC/DEL/SP/other C0 mappings and
  their legacy flags — via decode/ascii_bytes.json + decode/legacy_flags.json.
- TERM-042 (00 §4.4): LegacyKeyEncoding builder set/clear bits — via
  decode/legacy_builder.json (+ keytable/legacy_flag_diffs.json below).
- TERM-043 (00 §4.4): printable ASCII, uppercase folding — via
  decode/ascii_bytes.json + decode/utf8.json.
- TERM-044 (00 §4.4): UTF-8 grapheme clusters, one event per cluster,
  KeyExtended for multi-rune — via decode/utf8.json.
- TERM-045 (00 §4.4): invalid UTF-8 leads (the Latin-1 re-encode quirk) —
  via decode/high_bytes.json + decode/utf8.json.
- TERM-046 (00 §4.5): CSI parameters — 32 max, ':' sub-parameters, prefix and
  intermediate command bytes — direct tests (no dedicated golden; see
  docs/spec-corrections.md for the >32-params fix).
- TERM-047 (00 §4.5): incomplete CSI -> raw Unknown covering what was read —
  via decode/sequences_and_partials.json + scan/split_reads.json.
- TERM-048/TERM-049 (00 §4.5): CSI letter keys and xterm modifiers — via
  decode/csi_letter_keys.json.
- TERM-050/TERM-051 (00 §4.5): CSI tilde keys, rxvt finals, bare @/^/~ — via
  decode/csi_tilde_keys.json.
- TERM-052 (00 §4.5): SS3 keys with numeric modifier prefixes — via
  decode/ss3_keys.json.
- TERM-053 (00 §4.5): the F3/cursor-position ambiguity — via
  decode/csi_letter_keys.json (decoder Multi) and keytable/default.json
  (the scanner's table-first resolution; spec correction recorded).
- TERM-054 (00 §4.5): DECXCPR — direct tests (its golden lives in
  decode/replies.json, task W1.6's file; listed as missing, not faked).
- TERM-055/TERM-056 (00 §4.5): xterm modifyOtherKeys and XTQMODKEYS — via
  decode/modify_other_keys.json.
- TERM-057 (00 §4.5): the lookup table consulted first — via
  keytable/default.json (all 1320 entries), the scan fields of the decode
  goldens, and scan/split_reads.json.
- TERM-058 (00 §4.5): F13-F20 are real keys without terminfo; FKeys changes
  nothing by itself — via keytable/default.json +
  keytable/legacy_flag_diffs.json (spec correction recorded).
- TERM-064 (00 §4.6, shared row inside the W1.3 golden files): kitty
  event-type sub-parameters (repeat/release) — via
  decode/csi_tilde_keys.json + decode/csi_letter_keys.json.
- TERM-081 (00 §4.8, shared row inside decode/csi_tilde_keys.json): the
  bracketed-paste markers — via decode/csi_tilde_keys.json.
- TERM-021/TERM-026 (00 §4.2, shared rows inside scan/split_reads.json):
  held partial sequences and timeout/eof flushes, exercised through the
  W1.3 scanner (the reader loop that drives it is task W1.1/W1.2).

Events owned by later waves (mouse/reply content -> W1.5/W1.6, win32 ->
deferred) appear in some goldens with tag -1: the consumed byte count is
asserted (the W1.3 decoder must advance identically), the event content is
not, until those waves land.
"""

from std.collections import List
from std.testing import TestSuite, assert_equal, assert_true

from tui.term.decoder import (
    EventDecoder,
    DecoderEvent,
    EV_KEY_PRESS,
    EV_KEY_RELEASE,
    EV_MULTI,
    EV_CURSOR_POSITION,
    EV_MODIFY_OTHER_KEYS,
    EV_UNKNOWN,
    EV_NONE,
    EV_PASTE_START,
    EV_PASTE_END,
    EV_PASTE,
    EV_FOCUS,
    EV_BLUR,
    EV_KEYBOARD_ENHANCEMENTS,
    UK_RAW,
    UK_CSI,
    LegacyKeyEncoding,
)
from tui.term.key import KEY_HOME
from tui.term.key_table import build_keys_table
from tui.term.scanner import EventScanner

from tests.w13_golden_data import (
    W13Case,
    W13Ev,
    w13_ascii_cases,
    w13_esc_prefix_cases,
    w13_high_bytes_cases,
    w13_utf8_cases,
    w13_csi_letter_cases,
    w13_csi_tilde_cases,
    w13_ss3_cases,
    w13_modify_other_keys_cases,
    w13_partial_cases,
    w13_legacy_flag_cases,
    w13_legacy_builder,
    w13_keytable_cases,
    w13_keytable_flag_diffs,
    w13_split_read_cases,
)


# --- helpers -------------------------------------------------------------


def _key_tag(tag: Int) -> Bool:
    return tag == EV_KEY_PRESS or tag == EV_KEY_RELEASE or tag == EV_MULTI


def check_event(got: DecoderEvent, want: W13Ev) raises:
    """Field-for-field event comparison against a golden expectation."""
    assert_equal(got.tag, want.tag)
    if _key_tag(got.tag):
        assert_equal(got.key.code, want.code)
        assert_equal(got.key.mod.bits, want.mod)
        assert_equal(got.key.text, want.text)
        assert_equal(got.key.shifted_code, want.shifted)
        assert_equal(got.key.base_code, want.base)
        assert_equal(got.key.is_repeat, want.repeat_)
        # TERM-068 surface: String()/Keystroke() against the golden strings.
        assert_equal(got.key.string(), want.str_)
        assert_equal(got.key.keystroke(), want.ks_)
    if got.tag == EV_MULTI or got.tag == EV_CURSOR_POSITION:
        assert_equal(got.x, want.x)
        assert_equal(got.y, want.y)
    if got.tag == EV_UNKNOWN:
        assert_equal(got.unknown_kind, want.unk_kind)
        assert_equal(len(got.unknown_bytes), len(want.unk_bytes))
        for i in range(len(want.unk_bytes)):
            assert_equal(Int(got.unknown_bytes[i]), Int(want.unk_bytes[i]))
    if got.tag == EV_MODIFY_OTHER_KEYS:
        assert_equal(got.value, want.value)
    if got.tag == EV_PASTE:
        assert_equal(got.text, want.text)


def replay_decode(c: W13Case) raises:
    """Replay the golden Decode loop: one step per call, n bytes consumed."""
    var d = EventDecoder(c.legacy)
    var pos = 0
    var si = 0
    while pos < len(c.input):
        var r = d.decode(c.input, pos)
        assert_true(r[0] > 0, "decoder made no progress")
        assert_equal(r[0], c.steps[si].n)
        if c.steps[si].ev.tag != -1:
            check_event(r[1], c.steps[si].ev)
        pos += r[0]
        si += 1
    assert_equal(si, len(c.steps))


def check_scan_events(got: List[DecoderEvent], want: List[W13Ev]) raises:
    assert_equal(len(got), len(want))
    for i in range(len(want)):
        check_event(got[i], want[i])


def replay_scan(c: W13Case) raises:
    """The golden scanner pass: whole input, then the expired remainder."""
    var s = EventScanner(c.legacy)
    var r = s.scan(c.input, False)
    assert_equal(r[0], c.scan.n)
    if c.compare_scan:
        check_scan_events(r[1], c.scan.events)
    if c.has_expired:
        var leftover = List[UInt8]()
        var i = r[0]
        while i < len(c.input):
            leftover.append(c.input[i])
            i += 1
        var r2 = s.scan(leftover, True)
        assert_equal(r2[0], c.scan_expired.n)
        if c.compare_scan:
            check_scan_events(r2[1], c.scan_expired.events)


def replay_all(cases: List[W13Case]) raises:
    for c in cases:
        replay_decode(c)
        replay_scan(c)


def _bytes_of(hex_: String) raises -> List[UInt8]:
    var out = List[UInt8]()
    var i = 0
    var n = len(hex_.bytes())
    while i + 1 < n:
        var hi = Int(ord(hex_[byte=i]))
        var lo = Int(ord(hex_[byte=i + 1]))
        var hv = hi - 0x30 if hi <= 0x39 else hi - 0x57
        var lv = lo - 0x30 if lo <= 0x39 else lo - 0x57
        out.append(UInt8(hv * 16 + lv))
        i += 2
    return out^


# --- TERM-031 (decode/empty.json): empty buffer ---


def test_w13_term_031_empty_buffer() raises:
    var d = EventDecoder()
    var buf = List[UInt8]()
    var r = d.decode(buf, 0)
    assert_equal(r[0], 0)
    assert_equal(r[1].tag, EV_NONE)


# --- TERM-032..TERM-035 (decode/esc_prefix.json, sequences_and_partials) ---


def test_w13_term_032_lone_escape() raises:
    # Lone ESC -> KeyPress{Escape}; the timed-out lone-ESC scan path is
    # exercised by the split-read test below.
    replay_all(w13_esc_prefix_cases())


def test_w13_term_033_introducer_dispatch() raises:
    # ESC O/P/[/]/_/^/X and the 8-bit C1 introducers dispatch to the SS3,
    # DCS, CSI, OSC, APC, PM, SOS parsers (high_bytes covers the 8-bit
    # forms, ss3_keys the SS3 finals).
    replay_all(w13_high_bytes_cases())
    replay_all(w13_ss3_cases())


def test_w13_term_034_esc_alt_key() raises:
    # ESC + any other decodable key: that key with alt, text cleared.
    replay_all(w13_utf8_cases())


def test_w13_term_035_two_byte_introducer_fallbacks() raises:
    # Two-byte ESC-/[ /O/]/P/_ (plus ^ and X) after the timeout:
    # alt+[ etc. The partials golden pins the decode side.
    replay_all(w13_partial_cases())


# --- TERM-036/TERM-045 (decode/high_bytes.json, decode/utf8.json) ---


def test_w13_term_036_c1_ctrl_alt() raises:
    # Bytes 0x80-0x9F not otherwise handled decode as ctrl+alt+<b-0x40>
    # (inside replay_all via high_bytes, which also covers 0x80-0x9F).
    var d = EventDecoder()
    var b = List[UInt8]()
    b.append(UInt8(0x9C))
    var r = d.decode(b, 0)
    assert_equal(r[0], 1)
    assert_equal(r[1].tag, EV_KEY_PRESS)
    assert_equal(r[1].key.code, 0x5C)
    assert_equal(r[1].key.mod.bits, 6)


def test_w13_term_045_invalid_utf8() raises:
    # Invalid lead byte: one byte consumed, the event carries the Latin-1
    # re-encoded rune (upstream UnknownEvent(b[0]) quirk; recorded as a spec
    # correction). utf8 covers truncated/surrogate/overlong forms.
    var d = EventDecoder()
    var b = List[UInt8]()
    b.append(UInt8(0xC3))
    var r = d.decode(b, 0)
    assert_equal(r[0], 1)
    assert_equal(r[1].tag, EV_UNKNOWN)
    assert_equal(r[1].unknown_kind, UK_RAW)
    assert_equal(len(r[1].unknown_bytes), 2)
    assert_equal(Int(r[1].unknown_bytes[0]), 0xC3)
    assert_equal(Int(r[1].unknown_bytes[1]), 0x83)


# --- TERM-037..TERM-041 (decode/ascii_bytes.json, decode/legacy_flags.json) ---


def test_w13_term_037_038_039_040_041_controls() raises:
    # NUL/HT/CR/ESC/DEL/SP and the other C0 bytes, under every legacy flag
    # set (the flag cases carry the flag bits).
    replay_all(w13_ascii_cases())
    replay_all(w13_legacy_flag_cases())


# --- TERM-042 (decode/legacy_builder.json) ---


def test_w13_term_042_legacy_builder() raises:
    var data = w13_legacy_builder()
    var all_bits = data[0]
    assert_equal(all_bits, 255)
    assert_equal(len(data[1]), 8)
    for m in data[1]:
        # Each builder method sets/clears exactly its own bit.
        var from_zero = LegacyKeyEncoding(0)
        var from_all = LegacyKeyEncoding(255)
        if m.name == "CtrlAt":
            assert_equal(from_zero.ctrl_at(True).bits, m.set_from_0)
            assert_equal(from_all.ctrl_at(True).bits, m.set_from_all)
            assert_equal(from_zero.ctrl_at(False).bits, m.clear_from_0)
            assert_equal(from_all.ctrl_at(False).bits, m.clear_from_all)
        elif m.name == "CtrlI":
            assert_equal(from_zero.ctrl_i(True).bits, m.set_from_0)
            assert_equal(from_all.ctrl_i(True).bits, m.set_from_all)
            assert_equal(from_zero.ctrl_i(False).bits, m.clear_from_0)
            assert_equal(from_all.ctrl_i(False).bits, m.clear_from_all)
        elif m.name == "CtrlM":
            assert_equal(from_zero.ctrl_m(True).bits, m.set_from_0)
            assert_equal(from_all.ctrl_m(True).bits, m.set_from_all)
            assert_equal(from_zero.ctrl_m(False).bits, m.clear_from_0)
            assert_equal(from_all.ctrl_m(False).bits, m.clear_from_all)
        elif m.name == "CtrlOpenBracket":
            assert_equal(from_zero.ctrl_open_bracket(True).bits, m.set_from_0)
            assert_equal(from_all.ctrl_open_bracket(True).bits, m.set_from_all)
            assert_equal(from_zero.ctrl_open_bracket(False).bits, m.clear_from_0)
            assert_equal(from_all.ctrl_open_bracket(False).bits, m.clear_from_all)
        elif m.name == "Backspace":
            assert_equal(from_zero.backspace(True).bits, m.set_from_0)
            assert_equal(from_all.backspace(True).bits, m.set_from_all)
            assert_equal(from_zero.backspace(False).bits, m.clear_from_0)
            assert_equal(from_all.backspace(False).bits, m.clear_from_all)
        elif m.name == "Find":
            assert_equal(from_zero.find(True).bits, m.set_from_0)
            assert_equal(from_all.find(True).bits, m.set_from_all)
            assert_equal(from_zero.find(False).bits, m.clear_from_0)
            assert_equal(from_all.find(False).bits, m.clear_from_all)
        elif m.name == "Select":
            assert_equal(from_zero.select(True).bits, m.set_from_0)
            assert_equal(from_all.select(True).bits, m.set_from_all)
            assert_equal(from_zero.select(False).bits, m.clear_from_0)
            assert_equal(from_all.select(False).bits, m.clear_from_all)
        else:
            assert_equal(m.name, "FKeys")
            assert_equal(from_zero.fkeys(True).bits, m.set_from_0)
            assert_equal(from_all.fkeys(True).bits, m.set_from_all)
            assert_equal(from_zero.fkeys(False).bits, m.clear_from_0)
            assert_equal(from_all.fkeys(False).bits, m.clear_from_all)


# --- TERM-043/TERM-044 (decode/ascii_bytes.json, decode/utf8.json) ---


def test_w13_term_043_printable_ascii() raises:
    replay_all(w13_ascii_cases())


def test_w13_term_044_utf8_graphemes() raises:
    replay_all(w13_utf8_cases())


# --- TERM-046 (direct tests; no dedicated golden) ---


def test_w13_term_046_csi_params() raises:
    var d = EventDecoder()
    # 32 parameters: the tilde key still decodes (param 0 = key, param 1 =
    # modifier), consuming the whole sequence.
    var p32 = _bytes_of("1b5b33")
    p32.append(UInt8(0x3B))  # ';'
    p32.append(UInt8(0x32))  # '2'
    for i in range(30):
        p32.append(UInt8(0x3B))
        p32.append(UInt8(0x31))
    p32.append(UInt8(0x7E))
    var r32 = d.decode(p32, 0)
    assert_equal(r32[0], len(p32))
    assert_equal(r32[1].tag, EV_KEY_PRESS)
    assert_equal(r32[1].key.code, 1114120)  # delete
    assert_equal(r32[1].key.mod.bits, 1)  # shift

    # 33 parameters: the parameter scan stops after the 32nd ';' and the
    # sequence decodes as a raw Unknown covering what was read — no panic
    # (the upstream scanner crash on >32 params is fixed here per D6; see
    # docs/spec-corrections.md).
    var p33 = _bytes_of("1b5b33")
    p33.append(UInt8(0x3B))
    p33.append(UInt8(0x32))
    for i in range(31):
        p33.append(UInt8(0x3B))
        p33.append(UInt8(0x31))
    p33.append(UInt8(0x7E))
    var r33 = d.decode(p33, 0)
    assert_equal(r33[0], len(p33) - 2)
    assert_equal(r33[1].tag, EV_UNKNOWN)
    assert_equal(r33[1].unknown_kind, UK_RAW)
    # The leftover "1~" then decodes normally.
    var rest = List[UInt8]()
    var i = r33[0]
    while i < len(p33):
        rest.append(p33[i])
        i += 1
    var rrest = d.decode(rest, 0)
    assert_equal(rrest[0], 1)
    assert_equal(rrest[1].tag, EV_KEY_PRESS)
    assert_equal(rrest[1].key.code, 0x31)

    # The scanner also survives >32 parameters without crashing.
    var s = EventScanner()
    var sr = s.scan(p33, False)
    assert_equal(sr[0], 0)  # raw Unknown waits for the timeout
    var sr2 = s.scan(p33, True)
    # The raw Unknown covers the first 66 bytes; the leftover "1~" then
    # decodes normally, so the expired pass consumes the whole buffer.
    assert_equal(sr2[0], len(p33))
    assert_equal(len(sr2[1]), 3)
    assert_equal(sr2[1][0].tag, EV_UNKNOWN)
    assert_equal(sr2[1][0].unknown_kind, UK_RAW)
    assert_equal(len(sr2[1][0].unknown_bytes), 66)

    # ':' sub-parameters keep the HasMore flag (kitty event types ride on
    # them; see TERM-064 below).
    var sub = _bytes_of("1b5b313b323a337e")  # CSI 1;2:3~
    var rsub = d.decode(sub, 0)
    assert_equal(rsub[0], 8)
    assert_equal(rsub[1].tag, EV_KEY_RELEASE)
    assert_equal(rsub[1].key.code, KEY_HOME)
    assert_equal(rsub[1].key.mod.bits, 1)

    # Prefix and intermediate bytes form the command key: DECRPM-shaped
    # sequences (W1.6 content) still consume exactly their own bytes.
    var decrpm = _bytes_of("1b5b3f312470")  # CSI ? 1 $ p
    var rdec = d.decode(decrpm, 0)
    assert_equal(rdec[0], 6)
    assert_equal(rdec[1].tag, EV_UNKNOWN)
    assert_equal(rdec[1].unknown_kind, UK_CSI)

    # A second prefix byte is swallowed by the parameter range (upstream
    # scans a single prefix then parameters 0x30-0x3F): the dispatch sees
    # the same cmd as `CSI ? u` and a zero-initialised parameter slot, so
    # the result is the keyboard-enhancements report with flags 0
    # (decoder.go `case 'u' | '?'<<PrefixShift`).
    var twoprefix = _bytes_of("1b5b3f3f75")  # CSI ? ? u
    var rtp = d.decode(twoprefix, 0)
    assert_equal(rtp[0], 5)
    assert_equal(rtp[1].tag, EV_KEYBOARD_ENHANCEMENTS)
    assert_equal(rtp[1].value, 0)


# --- TERM-047 (decode/sequences_and_partials.json + scan/split_reads.json) ---


def test_w13_term_047_incomplete_csi() raises:
    # Incomplete CSI -> raw Unknown covering what was read; the scanner
    # holds it until the timeout.
    replay_all(w13_partial_cases())


# --- TERM-048/TERM-049 (decode/csi_letter_keys.json) ---


def test_w13_term_048_049_csi_letters_and_modifiers() raises:
    replay_all(w13_csi_letter_cases())


# --- TERM-050/TERM-051 (decode/csi_tilde_keys.json) ---


def test_w13_term_050_051_tilde_keys() raises:
    replay_all(w13_csi_tilde_cases())


# --- TERM-052 (decode/ss3_keys.json) ---


def test_w13_term_052_ss3_keys() raises:
    replay_all(w13_ss3_cases())


# --- TERM-053 (decode/csi_letter_keys.json + keytable/default.json) ---


def test_w13_term_053_f3_cpr_ambiguity() raises:
    # The stateless decoder reports BOTH the modified F3 and the cursor
    # position for CSI 1;<m<=16>R (replayed via csi_letter_cases). The
    # scanner's table-first lookup (TERM-057) resolves a lone report to the
    # modified F3 only — that end-to-end observable is the recorded spec
    # correction, and it is pinned by the scan comparisons here plus the
    # keytable decoder_agrees=False rows below.
    var cases = w13_csi_letter_cases()
    var seen_multi = 0
    for c in cases:
        var d = EventDecoder(c.legacy)
        var pos = 0
        while pos < len(c.input):
            var r = d.decode(c.input, pos)
            if r[1].tag == EV_MULTI:
                seen_multi += 1
                # F3 with the column-1 modifier plus the position itself.
                assert_equal(r[1].key.code, 1114158)
                assert_equal(r[1].key.mod.bits, r[1].x)
                assert_equal(r[1].y, 0)
            pos += r[0]
    assert_true(seen_multi > 0, "expected ambiguous CSI 1;mR rows")


# --- TERM-054 (direct tests; the golden lives in decode/replies.json, W1.6) ---


def test_w13_term_054_decxcpr() raises:
    var d = EventDecoder()
    # CSI ? row ; col R -> unambiguous CursorPosition (0-based).
    var r = d.decode(_bytes_of("1b5b3f313b3252"), 0)  # CSI ? 1;2 R
    assert_equal(r[0], 7)
    assert_equal(r[1].tag, EV_CURSOR_POSITION)
    assert_equal(r[1].x, 1)
    assert_equal(r[1].y, 0)
    var r2 = d.decode(_bytes_of("1b5b3f353b3352"), 0)  # CSI ? 5;3 R
    assert_equal(r2[1].x, 2)
    assert_equal(r2[1].y, 4)
    # A page third parameter is accepted and ignored.
    var r3 = d.decode(_bytes_of("1b5b3f313b323b3352"), 0)  # CSI ? 1;2;3 R
    assert_equal(r3[0], 9)
    assert_equal(r3[1].x, 1)
    assert_equal(r3[1].y, 0)
    # Missing column -> UnknownCsi.
    var r4 = d.decode(_bytes_of("1b5b3f3152"), 0)  # CSI ? 1 R
    assert_equal(r4[0], 5)
    assert_equal(r4[1].tag, EV_UNKNOWN)
    assert_equal(r4[1].unknown_kind, UK_CSI)


# --- TERM-055/TERM-056 (decode/modify_other_keys.json) ---


def test_w13_term_055_056_modify_other_keys() raises:
    replay_all(w13_modify_other_keys_cases())


# --- TERM-057 (keytable/default.json + scan fields + scan/split_reads.json) ---


def test_w13_term_057_lookup_table() raises:
    # The default table matches all 1320 golden entries exactly, and the
    # stateless decoder agrees on every entry except the F3/CPR rows.
    var entries = w13_keytable_cases()
    var table = build_keys_table(0)
    assert_equal(len(table), len(entries))
    var disagrees = 0
    for e in entries:
        assert_true(len(e.seq) > 0)
        var s = String()
        for b in e.seq:
            s += chr(Int(b))
        assert_true(s in table, "missing table sequence")
        assert_equal(table[s].code, e.code)
        assert_equal(table[s].mod.bits, e.mod)
        assert_equal(table[s].text, e.text)
        assert_equal(table[s].shifted_code, e.shifted)
        assert_equal(table[s].base_code, e.base)
        # decoder agreement: agrees rows decode to the same KeyPress in one
        # call; the disagreeing rows are exactly the F3/CPR ambiguity.
        var d = EventDecoder()
        var r = d.decode(e.seq, 0)
        if e.decoder_agrees:
            assert_equal(r[0], len(e.seq))
            assert_equal(r[1].tag, EV_KEY_PRESS)
            assert_equal(r[1].key.code, e.code)
            assert_equal(r[1].key.mod.bits, e.mod)
        else:
            disagrees += 1
            assert_equal(r[1].tag, EV_MULTI)
    assert_equal(disagrees, 15)

    # Table-first lookup: a whole-buffer table sequence resolves in one
    # step, before the decoder runs.
    var s = EventScanner()
    var buf = _bytes_of("1b5b313b3541")  # CSI 1;5 A
    var r = s.scan(buf, False)
    assert_equal(r[0], 6)
    assert_equal(len(r[1]), 1)
    assert_equal(r[1][0].tag, EV_KEY_PRESS)
    assert_equal(r[1][0].key.code, 1114113)
    assert_equal(r[1][0].key.mod.bits, 4)

    # The CSI 1;2R ambiguity resolves to modified F3 only through the
    # table (the golden scan field asserts the same).
    var buf2 = _bytes_of("1b5b313b3252")
    var r2 = s.scan(buf2, False)
    assert_equal(r2[0], 6)
    assert_equal(len(r2[1]), 1)
    assert_equal(r2[1][0].key.code, 1114158)
    assert_equal(r2[1][0].key.mod.bits, 1)

    # After expiry, an unknown span is retried against the table.
    var s2 = EventScanner()
    var partial = _bytes_of("1b5b313b35")  # CSI 1;5 (incomplete)
    var rp = s2.scan(partial, False)
    assert_equal(rp[0], 0)
    var re = s2.scan(partial, True)
    assert_equal(re[0], 5)
    assert_equal(len(re[1]), 1)
    assert_equal(re[1][0].tag, EV_UNKNOWN)


# --- TERM-058 (keytable/default.json + keytable/legacy_flag_diffs.json) ---


def test_w13_term_058_fkeys() raises:
    # F13-F20 exist as their own keys in the default table (CSI 25~..34~);
    # there is no F21+ without terminfo.
    var table = build_keys_table(0)
    assert_equal(table["\x1b[25~"].code, 1114168)  # f13
    assert_equal(table["\x1b[34~"].code, 1114175)  # f20
    assert_true(not ("\x1b[35~" in table))

    # Each flag changes exactly the golden set of entries; FKeys changes
    # nothing (it only affects terminfo-derived keys).
    var diffs = w13_keytable_flag_diffs()
    assert_equal(len(diffs), 8)
    for row in diffs:
        var t = build_keys_table(row.bits)
        assert_equal(len(t), row.count)
        assert_equal(row.added, 0)
        assert_equal(row.removed, 0)
        for ch in row.changed:
            var s = String()
            for b in _bytes_of_hex(ch.seq):
                s += chr(Int(b))
            assert_true(s in t)
            assert_equal(t[s].code, ch.to_code)
            assert_equal(t[s].mod.bits, ch.to_mod)
        if row.flags == "fkeys":
            assert_equal(len(row.changed), 0)
        if row.flags == "ctrl_at":
            # NUL and its alt form change keys.
            assert_equal(len(row.changed), 2)
        if row.flags == "find" or row.flags == "select":
            # The CSI 1~/4~ families (base, modifier, URxvt and alt forms).
            assert_equal(len(row.changed), 23)


def _bytes_of_hex(h: String) raises -> List[UInt8]:
    return _bytes_of(h)


# --- TERM-064 rows (kitty event types inside the W1.3 golden files) ---


def test_w13_term_064_kitty_event_types() raises:
    # CSI <n>;<mod>:2 <fin> -> repeat; :3 -> release (replayed as part of
    # the csi_tilde/csi_letter cases; spot-checked here).
    var d = EventDecoder()
    var r = d.decode(_bytes_of("1b5b313b313a3250"), 0)  # CSI 1;1:2P
    assert_equal(r[0], 8)
    assert_equal(r[1].tag, EV_KEY_PRESS)
    assert_equal(r[1].key.is_repeat, True)
    var r2 = d.decode(_bytes_of("1b5b313b353a3341"), 0)  # CSI 1;5:3A
    assert_equal(r2[0], 8)
    assert_equal(r2[1].tag, EV_KEY_RELEASE)
    assert_equal(r2[1].key.code, 1114113)
    assert_equal(r2[1].key.mod.bits, 4)


# --- TERM-081 rows (paste markers inside decode/csi_tilde_keys.json) ---


def test_w13_term_081_paste_markers() raises:
    # CSI 200~/201~ and the scanner's accumulation (replayed via
    # csi_tilde_cases; spot-checked here).
    var d = EventDecoder()
    var r = d.decode(_bytes_of("1b5b3230307e"), 0)  # CSI 200~
    assert_equal(r[0], 6)
    assert_equal(r[1].tag, EV_PASTE_START)
    var r2 = d.decode(_bytes_of("1b5b3230317e"), 0)  # CSI 201~
    assert_equal(r2[0], 6)
    assert_equal(r2[1].tag, EV_PASTE_END)


# --- TERM-021/TERM-026 rows (scan/split_reads.json through the scanner) ---


def test_w13_term_021_026_split_reads_and_timeouts() raises:
    var cases = w13_split_read_cases()
    for c in cases:
        var s = EventScanner()
        var pending = List[UInt8]()
        for st in c.steps:
            if st.op == 0:
                for b in _bytes_of(st.bytes_hex):
                    pending.append(b)
            var r = s.scan(pending, st.op != 0)
            assert_equal(r[0], st.n)
            if st.compare_events:
                assert_equal(len(r[1]), len(st.events))
                for i in range(len(st.events)):
                    check_event(r[1][i], st.events[i])
            # The reader keeps the unconsumed bytes as its pending buffer.
            var next_ = List[UInt8]()
            var i = r[0]
            while i < len(pending):
                next_.append(pending[i])
                i += 1
            pending = next_^
            var want_buf = _bytes_of(st.buffered_hex)
            assert_equal(len(pending), len(want_buf))
            for i in range(len(want_buf)):
                assert_equal(Int(pending[i]), Int(want_buf[i]))


# --- TERM-086 rows (focus/blur structure inside sequences_and_partials) ---


def test_w13_term_086_focus_blur() raises:
    var d = EventDecoder()
    var r = d.decode(_bytes_of("1b5b49"), 0)  # CSI I
    assert_equal(r[0], 3)
    assert_equal(r[1].tag, EV_FOCUS)
    var r2 = d.decode(_bytes_of("1b5b4f"), 0)  # CSI O
    assert_equal(r2[0], 3)
    assert_equal(r2[1].tag, EV_BLUR)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
