"""tui.term.seq — incremental ANSI escape sequence decoder (task W2.3).

Mojo port of the subset of `charmbracelet/x/ansi` v0.11.9
(`parser_decode.go`/`parser.go`) that the colour-profile writer (01 §4.5,
`tui.style.profile`) and the background-colour query (01 §4.4,
`tui.style.query`) need:

- `decode_sequence`: one sequence (or the incomplete tail of the buffer)
  from `buf[pos:]`, carrying a state byte across reads so replies split
  across `read(2)` calls accumulate (STY-039).
- `SeqParser`: the packed parameter model — `;`-separated parameters with
  `:`-separated sub-parameters flattened into the list, each carrying a
  has-more flag; missing parameters default per `Param(def)`; a 32-parameter
  cap with bytes beyond it ignored, exactly like the upstream fixed buffer.
- OSC/DCS string collection with command-number parsing at the `;` and at
  every terminator, BEL/CAN/SUB/ST/ESC-ST cancellation with the partial
  sequence still dispatched (upstream behaviour the query relies on).

Deviations from upstream (documented in docs/decisions/w2-3-profile.md;
none are golden-covered):

- 8-bit C1 introducers (CSI 0x9b etc.) are recognised like upstream, but an
  *invalid UTF-8 lead byte* (0xC0/0xC1/0xF5-0xFF) is returned as a one-byte
  control sequence instead of upstream's zero-read return (which would spin
  the writer loop forever).
- A UTF-8 lead byte consumes one rune (up to 4 bytes), not a whole grapheme
  cluster; every byte is still passed through unchanged by both consumers,
  so output bytes are identical.
"""

from std.collections import List

# Control bytes (x/ansi c0.go/c1.go).
comptime ESC = 0x1B
comptime BEL = 0x07
comptime CAN = 0x18
comptime SUB = 0x1A
comptime DEL = 0x7F
comptime US = 0x1F

# 8-bit C1 introducers.
comptime ST_C1 = 0x9C
comptime CSI_C1 = 0x9B
comptime OSC_C1 = 0x9D
comptime DCS_C1 = 0x90
comptime SOS_C1 = 0x98
comptime PM_C1 = 0x9E
comptime APC_C1 = 0x9F

# Parser states (x/ansi parser.go State).
comptime STATE_NORMAL = 0
comptime STATE_ESCAPE = 1
comptime STATE_PREFIX = 2
comptime STATE_PARAMS = 3
comptime STATE_INTERMED = 4
comptime STATE_STRING = 5

comptime MISSING_PARAM = -1
comptime MAX_PARAMS = 32
comptime MAX_DATA = 64 * 1024  # upstream's 64KB OSC/DCS data buffer


@fieldwise_init
struct SeqParser(Copyable, Movable):
    """Packed parameters, command bytes and string data of the last decoded
    sequence (the `ansi.Parser` fields its consumers read)."""

    var param_vals: List[Int]
    var param_more: List[Bool]
    var params_len: Int
    var final_b: Int  # command/final byte, 0 = none
    var prefix_b: Int  # private prefix '<=>?', 0 = none
    var intermed_b: Int  # intermediate byte 0x20-0x2F, 0 = none
    var data: List[UInt8]  # OSC/DCS/APC/PM/SOS string bytes
    var osc_cmd: Int  # OSC command number, -1 = missing
    var was_esc: Bool  # sequence began with ESC (any escape sequence)
    var was_csi: Bool  # sequence started with CSI (ESC [ or 0x9b)
    var was_osc: Bool  # sequence started with OSC (ESC ] or 0x9d)
    var was_dcs: Bool  # sequence started with DCS (ESC P or 0x90)

    def __init__(out self):
        self.param_vals = List[Int]()
        self.param_more = List[Bool]()
        self.params_len = 0
        self.final_b = 0
        self.prefix_b = 0
        self.intermed_b = 0
        self.data = List[UInt8]()
        self.osc_cmd = -1
        self.was_esc = False
        self.was_csi = False
        self.was_osc = False
        self.was_dcs = False

    def param(self, i: Int, default: Int) -> Int:
        """`Params()[i].Param(def)`: the first sub-parameter, or `default`
        when the parameter is missing/out of range."""
        if i < 0 or i >= self.params_len:
            return default
        var v = self.param_vals[i]
        if v == MISSING_PARAM:
            return default
        return v

    def param_more_at(self, i: Int) -> Bool:
        """`Params()[i].HasMore()` (false when out of range)."""
        if i < 0 or i >= self.params_len:
            return False
        return self.param_more[i]

    def data_string(self) -> String:
        """`pa.Data()` as a String (OSC/DCS payload, no terminator)."""
        return String(unsafe_from_utf8=Span[UInt8](self.data))

    def _collect_param(mut self, b: UInt8):
        """ParamAction: digits accumulate, ':' sets has-more, ';'/':' start
        the next parameter. Ignored once 32 parameters are packed."""
        if self.params_len >= MAX_PARAMS:
            return
        var c = Int(b)
        if c >= 0x30 and c <= 0x39:
            if self.param_vals[self.params_len] == MISSING_PARAM:
                self.param_vals[self.params_len] = 0
            self.param_vals[self.params_len] = self.param_vals[self.params_len] * 10 + (
                c - 0x30
            )
        if c == 0x3A:  # ':'
            self.param_more[self.params_len] = True
        if c == 0x3B or c == 0x3A:  # ';' or ':'
            self.params_len += 1
            if self.params_len < MAX_PARAMS:
                self.param_vals.append(MISSING_PARAM)
                self.param_more.append(False)

    def _ensure_param_slot(mut self):
        if len(self.param_vals) == 0:
            self.param_vals.append(MISSING_PARAM)
            self.param_more.append(False)

    def _start_params(mut self):
        """The reset performed when a CSI/DCS sequence begins."""
        self.param_vals.clear()
        self.param_more.clear()
        self.param_vals.append(MISSING_PARAM)
        self.param_more.append(False)
        self.params_len = 0
        self.final_b = 0
        self.intermed_b = 0
        self.prefix_b = 0

    def _start_string(mut self):
        """The reset performed when an OSC/APC/PM/SOS string begins."""
        self.data.clear()
        self.osc_cmd = -1

    def _bump_params_len(mut self):
        """The final-byte increment from `decodeSequence` IntermedState."""
        if (self.params_len > 0 and self.params_len < MAX_PARAMS - 1) or (
            self.params_len == 0
            and len(self.param_vals) > 0
            and self.param_vals[0] != MISSING_PARAM
        ):
            self.params_len += 1

    def _parse_osc_cmd(mut self):
        """`parseOscCmd`: leading digits of the data become the command."""
        if self.osc_cmd != -1:
            return
        for j in range(len(self.data)):
            var d = Int(self.data[j])
            if d < 0x30 or d > 0x39:
                break
            if self.osc_cmd == -1:
                self.osc_cmd = 0
            self.osc_cmd = self.osc_cmd * 10 + (d - 0x30)


def _is_rune_start(c: Int) -> Bool:
    return (c >= 0xC2 and c <= 0xF4) or c < 0x80


def _rune_len(c: Int) -> Int:
    if c >= 0xF0:
        return 4
    if c >= 0xE0:
        return 3
    return 2


def decode_sequence(
    buf: List[UInt8], pos: Int, state: Int, mut p: SeqParser
) -> Tuple[Int, Int, Bool]:
    """`ansi.DecodeSequence(buf[pos:], state, p)` for this port.

    Returns `(read, new_state, complete)`. The sequence bytes are
    `buf[pos : pos + read]` (upstream always returns a prefix of the buffer).
    `complete` is False when the buffer ends inside a sequence: upstream
    returns the remaining bytes together with the pending state, and the
    next call continues from that state (STY-039).
    """
    var i = 0
    var n = len(buf) - pos
    var st = state
    while i < n:
        var c = Int(buf[pos + i])
        if st == STATE_NORMAL:
            if c == ESC:
                p._start_params()
                p._start_string()
                p.was_esc = True
                p.was_csi = False
                p.was_osc = False
                p.was_dcs = False
                st = STATE_ESCAPE
                i += 1
                continue
            if c == CSI_C1 or c == DCS_C1:
                p._start_params()
                p._start_string()
                p.was_esc = True
                p.was_csi = c == CSI_C1
                p.was_osc = False
                p.was_dcs = c == DCS_C1
                st = STATE_PREFIX
                i += 1
                continue
            if c == OSC_C1 or c == APC_C1 or c == SOS_C1 or c == PM_C1:
                p._start_string()
                p.was_esc = True
                p.was_csi = False
                p.was_osc = c == OSC_C1
                p.was_dcs = False
                st = STATE_STRING
                i += 1
                continue
            # Plain byte: reset like upstream before returning.
            p.params_len = 0
            p.final_b = 0
            p.was_esc = False
            p.was_csi = False
            p.was_osc = False
            p.was_dcs = False
            if c > US and c < DEL:
                # ASCII printable.
                return (i + 1, STATE_NORMAL, True)
            if c <= US or c == DEL or c < 0xC0:
                # C0/C1 control characters & DEL.
                return (i + 1, STATE_NORMAL, True)
            if _is_rune_start(c):
                var want = _rune_len(c)
                var avail = n - i
                if avail < want:
                    # Truncated rune: upstream returns the remaining bytes
                    # with NormalState.
                    return (n, STATE_NORMAL, False)
                # Deviation: consume one rune, not a whole grapheme cluster
                # (see module doc).
                var take = 1
                while take < want:
                    var cc = Int(buf[pos + i + take])
                    if cc < 0x80 or cc > 0xBF:
                        break
                    take += 1
                return (i + take, STATE_NORMAL, True)
            # Invalid UTF-8 lead byte: deviation (module doc).
            return (i + 1, STATE_NORMAL, True)
        if st == STATE_PREFIX:
            if c >= 0x3C and c <= 0x3F:  # '<=>?'
                p.prefix_b = c
                i += 1
                continue
            st = STATE_PARAMS
            # fallthrough
        if st == STATE_PARAMS:
            if (c >= 0x30 and c <= 0x39) or c == 0x3A or c == 0x3B:
                p._ensure_param_slot()
                p._collect_param(UInt8(c))
                i += 1
                continue
            st = STATE_INTERMED
            # fallthrough
        if st == STATE_INTERMED:
            if c >= 0x20 and c <= 0x2F:
                p.intermed_b = c
                i += 1
                continue
            p._bump_params_len()
            if c >= 0x40 and c <= 0x7E:
                p.final_b = c
                if p.was_dcs:
                    # Continue to collect DCS string data.
                    p._start_string()
                    st = STATE_STRING
                    i += 1
                    continue
                return (i + 1, STATE_NORMAL, True)
            # Invalid CSI/DCS sequence: partial bytes, state reset.
            return (i, STATE_NORMAL, True)
        if st == STATE_ESCAPE:
            if c == 0x5B or c == 0x50:  # '[' or 'P'
                p._start_params()
                p._start_string()
                p.was_esc = True
                p.was_csi = c == 0x5B
                p.was_osc = False
                p.was_dcs = c == 0x50
                st = STATE_PREFIX
                i += 1
                continue
            if c == 0x5D or c == 0x58 or c == 0x5E or c == 0x5F:
                # ']', 'X', '^', '_'
                p._start_string()
                p.was_esc = True
                p.was_csi = False
                p.was_osc = c == 0x5D
                p.was_dcs = False
                st = STATE_STRING
                i += 1
                continue
            if c >= 0x20 and c <= 0x2F:
                p.intermed_b = c
                i += 1
                continue
            if c >= 0x30 and c <= 0x7E:
                p.final_b = c
                return (i + 1, STATE_NORMAL, True)
            # Invalid escape sequence: partial bytes, state reset.
            return (i, STATE_NORMAL, True)
        if st == STATE_STRING:
            if c == BEL:
                if p.was_osc:
                    p._parse_osc_cmd()
                    return (i + 1, STATE_NORMAL, True)
            elif c == CAN or c == SUB:
                if p.was_osc:
                    p._parse_osc_cmd()
                # Cancel the sequence; the current byte is not part of it.
                return (i, STATE_NORMAL, True)
            elif c == ST_C1:
                if p.was_osc:
                    p._parse_osc_cmd()
                return (i + 1, STATE_NORMAL, True)
            elif c == ESC:
                if i + 1 < n and Int(buf[pos + i + 1]) == 0x5C:  # ESC '\'
                    if p.was_osc:
                        p._parse_osc_cmd()
                    return (i + 2, STATE_NORMAL, True)
                # Otherwise, cancel the sequence.
                return (i, STATE_NORMAL, True)
            if len(p.data) < MAX_DATA:
                p.data.append(UInt8(c))
                if c == 0x3B and p.was_osc:  # ';'
                    p._parse_osc_cmd()
            i += 1
            continue
        # Unreachable state.
        return (i, STATE_NORMAL, True)
    # Buffer exhausted inside a sequence: pending state (STY-039).
    return (n, st, False)


def strip(s: String) -> String:
    """`ansi.Strip`: remove escape sequences, keep printable text and C0
    control characters (including newlines), like upstream's table parser.

    An incomplete escape sequence at the end of the string is dropped
    (upstream never prints bytes collected in escape states).
    """
    var buf = List[UInt8](capacity=s.byte_length())
    for b in s.bytes():
        buf.append(b)
    var out = List[UInt8](capacity=s.byte_length())
    var p = SeqParser()
    var pos = 0
    var state = STATE_NORMAL
    while pos < len(buf):
        var res = decode_sequence(buf, pos, state, p)
        var read = res[0]
        state = res[1]
        var complete = res[2]
        if p.was_esc:
            # Escape sequence (CSI/OSC/DCS/ESC/...): dropped, including a
            # trailing incomplete one, which upstream's table parser also
            # never prints.
            pass
        elif state == STATE_NORMAL and complete:
            # Printable/control/rune bytes: kept.
            for k in range(read):
                out.append(buf[pos + k])
        else:
            # Incomplete non-escape tail (truncated rune): kept like
            # upstream's Utf8State collection.
            for k in range(read):
                out.append(buf[pos + k])
        pos += read
    return String(unsafe_from_utf8=Span[UInt8](out))
