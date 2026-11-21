"""tui.term.scanner: the input event scanner (task W1.3, 00 §4.5: TERM-057).

Port of charmbracelet/ultraviolet `terminal_reader.go` `eventScanner.
scanEvents` (pinned a45b7c86) minus the Win32 input deserializer (deferred
with Windows, owner decision D10). Upstream is read for behaviour only.

Semantics pinned by the goldens (scan/split_reads.json, and the `scan` fields
of the decode goldens):

- The lookup table is consulted first: when the whole pending buffer starts
  with ESC, is longer than 2 bytes and is exactly a table sequence, that key
  is returned at once. This is why a lone cursor-position reply surfaces as
  a modified F3 (TERM-053/TERM-057; see docs/spec-corrections.md).
- Two-byte escape sequences (lone ESC, alt+key, bare introducers) wait for
  the escape timeout before being emitted.
- A raw UnknownEvent also waits; at expiry the table is retried for the
  consumed span before the Unknown is emitted. UnknownCsi/Ss3/Dcs/Osc/Apc/
  Pm/Sos events pass through immediately (upstream models them as distinct
  types from UnknownEvent).
- MultiEvent expands into its components; bracketed paste accumulates
  between PasteStart and PasteEnd (the paste content decodes runes and drops
  U+FFFD, matching upstream's utf8.DecodeRune comparison).

Wave 1 wiring note: TerminalReader's pending-buffer management (feeding
chunks, expiry timers) is task W1.1/W1.2; this module is the pure scan step
the reader drives.
"""

from std.collections import Dict, List

from tui.term.decoder import (
    EventDecoder,
    DecoderEvent,
    ESC,
    EV_KEY_PRESS,
    EV_KEY_RELEASE,
    EV_MULTI,
    EV_NONE,
    EV_UNKNOWN,
    EV_IGNORED,
    EV_PASTE_START,
    EV_PASTE_END,
    UK_RAW,
    ev_key_press,
    ev_cursor_position,
    ev_paste,
    _strict_decode_rune,
)
from tui.term.key import Key
from tui.term.key_table import build_keys_table


def _bytes_key(buf: List[UInt8], start: Int, end_: Int) -> String:
    """The table lookup key for buf[start:end).

    Every table sequence is pure ASCII (ESC included), so bytes map
    one-to-one onto characters; bytes >= 0x80 can never match a table key.
    """
    var s = String()
    var i = start
    while i < end_:
        s += chr(Int(buf[i]))
        i += 1
    return s


struct EventScanner:
    """The byte-stream event scanner (upstream eventScanner)."""

    var decoder: EventDecoder
    var table: Dict[String, Key]
    var lookup: Bool
    var pasting: Bool
    var paste: List[UInt8]

    def __init__(out self, legacy: Int = 0):
        self.decoder = EventDecoder(legacy)
        self.table = build_keys_table(legacy)
        self.lookup = True
        self.pasting = False
        self.paste = List[UInt8]()

    def scan(
        mut self, buf: List[UInt8], expired: Bool
    ) raises -> Tuple[Int, List[DecoderEvent]]:
        """Scan buf -> (consumed, events).

        Unconsumed bytes are the caller's pending buffer: the scanner waits
        on partial escape sequences (and raw Unknowns) unless `expired` says
        the escape timeout already fired.
        """
        var events = List[DecoderEvent]()
        if len(buf) == 0:
            return (0, events^)

        var total = 0

        # Lookup table first: the whole buffer must be one table sequence.
        if self.lookup and len(buf) > 2 and Int(buf[0]) == ESC:
            var whole = _bytes_key(buf, 0, len(buf))
            if whole in self.table:
                events.append(ev_key_press(self.table[whole]))
                return (len(buf), events^)

        var pos = 0
        var n = len(buf)
        while pos < n:
            var esc = Int(buf[pos]) == ESC
            var step = self.decoder.decode(buf, pos)
            var consumed = step[0]
            var event = step[1].copy()

            # Bracketed-paste accumulation.
            if self.pasting:
                if event.tag != EV_PASTE_END:
                    if event.tag == EV_KEY_PRESS:
                        if len(event.key.text.bytes()) > 0:
                            for b in event.key.text.bytes():
                                self.paste.append(b)
                        else:
                            # Raw sequence bytes. (Upstream's win32-input
                            # special cases cannot arise here: win32 events
                            # are deferred with Windows.)
                            if esc and consumed <= 2 and not expired:
                                return (total, events^)
                            var q = pos
                            while q < pos + consumed:
                                self.paste.append(buf[q])
                                q += 1
                    elif event.tag == EV_UNKNOWN and event.unknown_kind == UK_RAW:
                        if not expired:
                            # Wait for more input before deciding.
                            return (total, events^)
                    # Everything else is ignored while pasting.
                    pos += consumed
                    total += consumed
                    continue

            var is_unknown = False
            if event.tag == EV_IGNORED:
                # Cancelled sequence: drop it.
                event.tag = EV_NONE
            elif event.tag == EV_UNKNOWN and event.unknown_kind == UK_RAW:
                # Only the raw-flavoured UnknownEvent waits (and retries the
                # table at expiry); UnknownCsi/Ss3/Dcs/Osc/... pass through
                # immediately, exactly like upstream's distinct types.
                is_unknown = True
                if not expired:
                    # Wait for more input before deciding.
                    return (total, events^)
                # Retry the lookup table for the consumed span.
                var span = _bytes_key(buf, pos, pos + consumed)
                if span in self.table:
                    events.append(ev_key_press(self.table[span]))
                    return (total + consumed, events^)
                events.append(event.copy())
            elif event.tag == EV_PASTE_START:
                self.pasting = True
                self.paste.clear()
            elif event.tag == EV_PASTE_END:
                # Decode the accumulated bytes; U+FFFD runes are dropped
                # (upstream compares against utf8.RuneError).
                var content = String()
                var i = 0
                var pn = len(self.paste)
                while i < pn:
                    var d = _strict_decode_rune(self.paste, i, pn)
                    if d[0] != 0xFFFD:
                        content += chr(d[0])
                    i += d[1]
                self.pasting = False
                self.paste.clear()
                events.append(ev_paste(content))

            if not is_unknown and event.tag != EV_NONE:
                if esc and consumed <= 2 and not expired:
                    # Wait for more input (lone ESC / alt keys / bare
                    # introducers).
                    return (total, events^)
                if event.tag == EV_MULTI:
                    # MultiEvent expands into its components.
                    events.append(ev_key_press(event.key))
                    events.append(ev_cursor_position(event.x, event.y))
                else:
                    events.append(event.copy())

            pos += consumed
            total += consumed

        return (total, events^)
