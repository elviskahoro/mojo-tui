"""tui.term.reader: the input event scanner (task W1.5; 00 §4.7-§4.8).

Ports the `eventScanner` half of ultraviolet's `terminal_reader.go`
(pinned commit a45b7c86333f9dfedb95f81064e80259b02937f0): a stateful layer
over the stateless `tui.term.decoder` EventDecoder that holds
possibly-incomplete sequences until more input arrives or the escape
timeout fires, and accumulates bracketed paste. The goroutine reader,
poll(2) cancelation and the read loop around it are task W1.2 (00 §4.3) —
this module is deliberately just the scan step so it stays testable
headless.

Requirements covered (golden: tests/goldens/ultraviolet/scan/
bracketed_paste.json, byte-exact per decision D16):

- TERM-078 (MUST): `CSI 200 ~` starts paste accumulation, `CSI 201 ~`
  ends it and emits one PasteEvent with the accumulated text; invalid
  UTF-8 runes are dropped when the paste is flushed. An end marker
  without a start still flushes (empty content).
- TERM-079 (MUST): inside a paste, key events contribute their text;
  non-text escape sequences contribute their raw bytes — except
  win32-input-mode sequences, where enter contributes `\\n`, a control
  key contributes its rune, and other win32 events are ignored — and
  every other event (mouse, focus, OSC replies, nested start markers,
  key releases) is discarded. A nested `CSI 200 ~` inside a paste is
  dropped, not a reset: the golden's "abcdef" content pins that.
- TERM-080 (MUST): a possibly-incomplete escape (a lone ESC or a short
  alt-combo) or unknown sequence inside a paste holds the buffer until
  more input arrives or the scan runs expired (the escape timeout fired
  or the reader closed). On expiry the short escape contributes its raw
  bytes and the incomplete sequence is dropped.
- TERM-081 (MUST): PasteStart and PasteEnd events are delivered too, in
  order around the PasteEvent.

Scan semantics mirror upstream `scanEvents(buf, expired)` exactly: the
caller owns the byte buffer (the read loop appends new bytes and drops
the returned `n` consumed), `expired=False` is a normal read, and
`expired=True` is the escape-timeout/EOF re-scan of what is left.
"""

from std.collections import List

from tui.term.decoder import (
    ESC,
    Event,
    EventDecoder,
    EVENT_IGNORED,
    EVENT_KEY_PRESS,
    EVENT_NONE,
    EVENT_PASTE_END,
    EVENT_PASTE_START,
    EVENT_UNKNOWN,
    utf8_decode,
    paste_event,
)
from tui.term.key import KEY_ENTER
from tui.term.styled import string_from_bytes


def _win32_paste_rune(code: Int, base_code: Int) -> Int:
    """The rune a win32-input-mode key contributes to a paste (upstream
    terminal_reader.go): enter contributes a newline, a control key its
    rune, and only when the code is the base key; anything else is
    ignored (-1)."""
    if code != base_code:
        return -1
    if code == KEY_ENTER:
        return 0x0A
    if (code >= 0 and code <= 0x1F) or code == 0x7F:
        return code
    return -1


def _is_win32_seq(buf: List[UInt8], pos: Int, consumed: Int) -> Bool:
    """A consumed sequence is win32-input-mode when it starts `ESC [` and
    ends `_` (upstream's prefix/suffix test)."""
    if consumed < 3:
        return False
    if Int(buf[pos]) != ESC or Int(buf[pos + 1]) != ord("["):
        return False
    return Int(buf[pos + consumed - 1]) == ord("_")


struct EventScanner(Copyable, Movable):
    """The stateful scan step of upstream's TerminalReader: an EventDecoder
    plus the bracketed-paste accumulator.

    `scan(buf, expired)` consumes what it can from the head of `buf` and
    returns (consumed, events); the caller re-feeds the unconsumed tail
    with the next read, and re-scans that tail with `expired=True` when
    the escape timeout fires or the reader closes.
    """

    var decoder: EventDecoder
    var in_paste: Bool
    var paste: List[UInt8]

    def __init__(out self, legacy: Int = 0):
        self.decoder = EventDecoder(legacy)
        self.in_paste = False
        self.paste = List[UInt8]()

    def scan(mut self, buf: List[UInt8], expired: Bool) -> Tuple[Int, List[Event]]:
        """Scan the buffer, returning (bytes consumed, events emitted).

        Events come back in order; the paste content rides on the
        PasteEvent that precedes its PasteEndEvent (TERM-078/081). Bytes
        past the returned `n` are incomplete and must be re-fed.
        """
        var events = List[Event]()
        if len(buf) == 0:
            return (0, events^)

        var total = 0
        var pos = 0
        var n = len(buf)
        while pos < n:
            var esc = Int(buf[pos]) == ESC
            var res = self.decoder.decode(buf, pos)
            var consumed = res[0]
            var event = res[1].copy()

            # --- inside a bracketed paste (TERM-079/080) ---
            if self.in_paste and event.kind != EVENT_PASTE_END:
                if event.kind == EVENT_KEY_PRESS:
                    if event.key.text.byte_length() > 0:
                        for b in event.key.text.bytes():
                            self.paste.append(b)
                    else:
                        var is_win32 = _is_win32_seq(buf, pos, consumed)
                        if is_win32:
                            var rune_ = _win32_paste_rune(
                                event.key.code, event.key.base_code
                            )
                            if rune_ != -1:
                                self._append_cp(rune_)
                        elif not is_win32:
                            if esc and consumed <= 2 and not expired:
                                # Wait: may be an alt-combo.
                                return (total, events^)
                            for i in range(pos, pos + consumed):
                                self.paste.append(buf[i])
                elif event.kind == EVENT_UNKNOWN:
                    if not expired:
                        # Wait: the sequence may still complete.
                        return (total, events^)
                # Everything else is discarded inside a paste: mouse,
                # focus, OSC replies, nested start markers, key releases.
                pos += consumed
                total += consumed
                continue

            # --- outside a paste ---
            if event.kind == EVENT_IGNORED or event.kind == EVENT_NONE:
                # Cancelled sequence: consumed, never emitted.
                pos += consumed
                total += consumed
                continue

            if event.kind == EVENT_UNKNOWN:
                # Wait unless the escape timeout fired / reader closed.
                if not expired:
                    return (total, events^)
                events.append(event^)
                pos += consumed
                total += consumed
                continue

            if esc and consumed <= 2 and not expired:
                # Wait: may be an alt-combo.
                return (total, events^)

            if event.kind == EVENT_PASTE_START:
                # TERM-078: open the accumulator (a marker outside a
                # paste starts fresh).
                self.paste = List[UInt8]()
                self.in_paste = True
            elif event.kind == EVENT_PASTE_END:
                # TERM-078: flush one PasteEvent — invalid UTF-8 runes
                # dropped — then deliver the PasteEndEvent itself
                # (TERM-081). An end without a start flushes empty.
                events.append(paste_event(self._paste_text()))
                self.paste = List[UInt8]()
                self.in_paste = False

            events.append(event^)
            pos += consumed
            total += consumed

        return (total, events^)

    def _append_cp(mut self, cp: Int):
        """Append one codepoint's UTF-8 encoding to the accumulator."""
        if cp < 0x80:
            self.paste.append(UInt8(cp))
        elif cp < 0x800:
            self.paste.append(UInt8(0xC0 | (cp >> 6)))
            self.paste.append(UInt8(0x80 | (cp & 0x3F)))
        elif cp < 0x10000:
            self.paste.append(UInt8(0xE0 | (cp >> 12)))
            self.paste.append(UInt8(0x80 | ((cp >> 6) & 0x3F)))
            self.paste.append(UInt8(0x80 | (cp & 0x3F)))
        else:
            self.paste.append(UInt8(0xF0 | (cp >> 18)))
            self.paste.append(UInt8(0x80 | ((cp >> 12) & 0x3F)))
            self.paste.append(UInt8(0x80 | ((cp >> 6) & 0x3F)))
            self.paste.append(UInt8(0x80 | (cp & 0x3F)))

    def _paste_text(mut self) -> String:
        """Decode the accumulated bytes, dropping invalid UTF-8 runes
        (TERM-078: upstream advances utf8 DecodeRune's width but keeps
        only non-RuneError runes)."""
        var out = String()
        var i = 0
        var n = len(self.paste)
        while i < n:
            var dec = utf8_decode(self.paste, i)
            if dec[2]:
                out += string_from_bytes(self.paste, i, dec[1])
            # Invalid: drop the byte, keep scanning.
            i += dec[1] if dec[1] > 0 else 1
        return out
