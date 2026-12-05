"""W1.5 event-scanner tests (00 §4.8; golden tests/goldens/ultraviolet/
scan/bracketed_paste.json — every case, byte-exact).

Requirement IDs covered here:

- TERM-078 (00 §4.8, MUST): `CSI 200 ~` starts paste accumulation and
  `CSI 201 ~` ends it, emitting one PasteEvent with the accumulated
  text; invalid UTF-8 runes are dropped at the flush; an end marker
  without a start flushes empty; a nested start marker inside a paste is
  dropped (the golden's "abcdef" content), not a reset.
- TERM-079 (MUST): inside a paste, key events contribute their text
  (controls and newlines included), non-text escape sequences contribute
  their raw bytes, win32-input-mode enter contributes `\\n` and win32
  control keys their rune, and every other event — mouse, focus, OSC
  replies, key releases — is discarded.
- TERM-080 (MUST): incomplete escapes and unknown sequences inside a
  paste hold the buffer (split reads) until more input arrives or the
  scan runs expired; on expiry a short escape contributes its raw bytes
  and an incomplete CSI is dropped.
- TERM-081 (MUST): PasteStart/PasteEnd events are delivered around the
  PasteEvent, including for pastes split across reads.

Each case replays the golden's step script against one scanner: feed
ops append bytes and scan with expired=false; timeout/eof ops scan the
pending buffer with expired=true. Consumed bytes, emitted events and the
leftover buffer are asserted per step.
"""

from std.collections import List
from std.testing import TestSuite, assert_equal, assert_true

from tui.term.decoder import (
    event_string,
    EVENT_KEY_PRESS,
    EVENT_PASTE,
    EVENT_PASTE_END,
    EVENT_PASTE_START,
)
from tui.term.reader import EventScanner

from tests.w15_decoder_data import hex_bytes
from tests.w15_scanner_data import W15ScanCase, W15ScanStep, w15_scan_cases


def assert_scan_case(c: W15ScanCase) raises:
    var sc = EventScanner()
    var pending = List[UInt8]()
    for step in c.steps:
        if step.op == 0:
            var chunk = hex_bytes(step.bytes_hex)
            for i in range(len(chunk)):
                pending.append(chunk[i])
        # feed scans with expired=false; timeout/eof with expired=true.
        var expired = step.op != 0
        var res = sc.scan(pending, expired)
        var consumed = res[0]
        var events = res[1].copy()
        assert_true(
            consumed <= len(pending),
            "scanner consumed more than it was given",
        )
        assert_equal(consumed, step.n)
        assert_equal(len(events), len(step.events))
        for i in range(len(events)):
            var ev = events[i].copy()
            var g = step.events[i].copy()
            assert_equal(ev.kind, g.kind)
            if g.kind == EVENT_PASTE:
                assert_equal(ev.text, g.text)
            elif g.kind == EVENT_KEY_PRESS:
                assert_equal(ev.key.code, g.code)
                assert_equal(ev.key.text, g.text)
            if g.str_out.byte_length() > 0 or ev.kind == EVENT_PASTE:
                assert_equal(event_string(ev), g.str_out)
        # drop the consumed bytes; what remains must match the golden.
        var kept = List[UInt8](capacity=len(pending) - consumed)
        for i in range(consumed, len(pending)):
            kept.append(pending[i])
        pending = kept^
        var want = hex_bytes(step.buffered_hex)
        assert_equal(len(pending), len(want))
        for i in range(len(want)):
            assert_equal(Int(pending[i]), Int(want[i]))


def test_w15_term_078_079_080_081_bracketed_paste() raises:
    """TERM-078, TERM-079, TERM-080, TERM-081: every bracketed-paste scanner golden case,
    byte-exact, including split reads, timeout/eof flushes, invalid
    UTF-8, discarded mouse/focus/OSC events and win32 keys."""
    var total = 0
    for c in w15_scan_cases():
        assert_scan_case(c)
        total += 1
    # 18 cases in the golden; guard against silent truncation.
    assert_equal(total, 18)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
