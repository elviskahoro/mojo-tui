"""tui.term.parser: ANSI escape sequence decoding (task W1.8, 00 §4.13).

Port of charmbracelet/x/ansi v0.11.9 `parser_decode.go` (DecodeSequence /
DecodeSequenceWc) reduced to what StyledString needs: printable grapheme
clusters under either width method, C0/C1 controls, CSI with collected
parameters (':' subparameters keep the HasMore flag), OSC with data and
command number, DCS/APC/SOS/PM strings, and two-character escapes.

The parser state always starts (and, for complete sequences, ends) in the
ground state, which is all StyledString.Draw needs: it decodes whole
remaining strings per step, so cross-chunk parser state never escapes one
call. Upstream is read for behaviour only.
"""

from std.collections import List

from tui.term.width import (
    WidthTables,
    WC_WIDTH,
    cluster_width,
    decode_rune,
    next_cluster_len,
    wc_rune_width,
)

comptime ESC = 0x1B
comptime BEL = 0x07
comptime CAN = 0x18
comptime SUB = 0x1A
comptime DEL = 0x7F
comptime US = 0x1F
# C1 introducers
comptime CSI_8BIT = 0x9B
comptime DCS_8BIT = 0x90
comptime OSC_8BIT = 0x9D
comptime APC_8BIT = 0x9F
comptime SOS_8BIT = 0x98
comptime PM_8BIT = 0x9E
comptime ST_8BIT = 0x9C

# Sequence kinds.
comptime SEQ_TEXT = 0  # printable grapheme cluster (width > 0)
comptime SEQ_CTRL = 1  # C0/C1 control or DEL (width 0)
comptime SEQ_CSI = 2  # ESC [ ... final (params + cmd)
comptime SEQ_OSC = 3  # ESC ] ... ST/BEL (data + cmd number)
comptime SEQ_STR = 4  # DCS/SOS/PM/APC string
comptime SEQ_ESC2 = 5  # two-character escape
comptime SEQ_NONE = 6  # empty / nothing decoded

# Parameter packing (x/ansi parser flags): HasMoreFlag is the sign bit,
# MissingParam is the flag-free mask.
comptime HAS_MORE_FLAG = -0x80000000
comptime PARAM_MASK = 0x7FFFFFFF
comptime MISSING_PARAM = PARAM_MASK
comptime MAX_PARAMS = 32


def param_value(p: Int, default: Int = 0) -> Int:
    """Param.Param(def): the parameter value, or the default if missing."""
    var v = p & PARAM_MASK
    if v == MISSING_PARAM:
        return default
    return v


def param_has_more(p: Int) -> Bool:
    """Param.HasMore: this parameter has ':' subparameters after it."""
    return p & HAS_MORE_FLAG != 0


@fieldwise_init
struct Seq(Copyable, Movable):
    """One decoded sequence within a byte buffer.

    `start`/`len` locate the raw bytes; `kind` is one of SEQ_*; `width` is
    the cell width (only SEQ_TEXT is positive); `cmd` is the packed CSI
    command (final byte, prefix/intermediate in higher bytes) or the OSC
    command number; `params` are the packed CSI/DCS parameters; `data` is
    the OSC/DCS string data.
    """

    var start: Int
    var len: Int
    var kind: Int
    var width: Int
    var cmd: Int
    var data_start: Int
    var params: List[Int]
    var data: List[UInt8]

    def __init__(
        out self,
        start: Int = 0,
        len: Int = 0,
        kind: Int = SEQ_NONE,
        width: Int = 0,
        cmd: Int = 0,
    ):
        self.start = start
        self.len = len
        self.kind = kind
        self.width = width
        self.cmd = cmd
        self.data_start = -1
        self.params = List[Int](capacity=MAX_PARAMS)
        self.data = List[UInt8]()

    def byte_at(self, buf: List[UInt8], i: Int) -> Int:
        """Raw byte i of the sequence (0-based within the sequence)."""
        return Int(buf[self.start + i])


def _param_at(params: List[Int], i: Int, default: Int = 0) -> Int:
    if i < 0 or i >= len(params):
        return default
    return param_value(params[i], default)


def _has_more_at(params: List[Int], i: Int) -> Bool:
    if i < 0 or i >= len(params):
        return False
    return param_has_more(params[i])


def _first_cluster(
    t: WidthTables, buf: List[UInt8], i: Int, method: Int
) -> Tuple[Int, Int]:
    """FirstGraphemeCluster(b, m): (cluster length, cluster width).

    Grapheme method: displaywidth cluster width. Wcwidth method: the sum of
    per-rune widths across the cluster (wcClusterWidth).
    """
    var clen = next_cluster_len(t, buf, i)
    if method == WC_WIDTH:
        var w = 0
        var pos = i
        var end = i + clen
        while pos < end:
            var dec = decode_rune(buf, pos)
            w += wc_rune_width(t, dec[0])
            pos += dec[1]
        return (clen, w)
    return (clen, cluster_width(t, buf, i, clen, False))


def decode_seq(
    t: WidthTables, buf: List[UInt8], i: Int, method: Int
) raises -> Tuple[Seq, Int]:
    """Decode one sequence starting at buf[i] (ground state).

    Returns (Seq, consumed). The Seq borrows nothing: raw bytes stay in
    `buf`. Faithful to x/ansi decodeSequence including its edge cases (an
    unterminated introducer consumes the rest; CAN/SUB cancel string
    sequences; ESC not followed by '\\' inside a string cancels it without
    consuming the ESC).
    """
    var n = len(buf)
    var seq = Seq(start=i, kind=SEQ_CTRL, width=0)

    if i >= n:
        seq.len = 0
        seq.kind = SEQ_NONE
        return (seq^, 0)

    var c = Int(buf[i])

    # 8-bit C1 introducers (never inside valid UTF-8 text at ground state).
    if c == CSI_8BIT or c == DCS_8BIT:
        return _parse_csi(buf, i, seq^, is_dcs=(c == DCS_8BIT))
    if c == OSC_8BIT or c == APC_8BIT or c == SOS_8BIT or c == PM_8BIT:
        return _parse_string_seq(buf, i, seq^, kind=SEQ_STR, osc_cmd=(c == OSC_8BIT))

    if c == ESC:
        if i + 1 >= n:
            # Lone ESC at end of input: consume the rest (upstream returns
            # the whole buffer in the escape state).
            seq.len = n - i
            seq.kind = SEQ_CTRL
            return (seq^, seq.len)
        var nx = Int(buf[i + 1])
        if nx == 0x5B:  # '['
            return _parse_csi(buf, i, seq^, is_dcs=False)
        if nx == 0x50:  # 'P'
            return _parse_csi(buf, i, seq^, is_dcs=True)
        if nx == 0x5D:  # ']'
            return _parse_string_seq(buf, i, seq^, kind=SEQ_OSC, osc_cmd=True)
        if nx == 0x58 or nx == 0x5E or nx == 0x5F:  # 'X' '^' '_'
            return _parse_string_seq(buf, i, seq^, kind=SEQ_STR, osc_cmd=False)
        # Intermediates then a final byte, or a two-character escape.
        var j = i + 1
        while j < n:
            var b = Int(buf[j])
            if b >= 0x20 and b <= 0x2F:
                j += 1
                continue
            if b >= 0x30 and b <= 0x7E:
                seq.len = j - i + 1
                seq.kind = SEQ_ESC2
                seq.cmd = b
                return (seq^, seq.len)
            # Invalid escape sequence: return just the ESC byte.
            seq.len = 1
            seq.kind = SEQ_CTRL
            return (seq^, 1)
        seq.len = n - i
        seq.kind = SEQ_CTRL
        return (seq^, seq.len)

    if c > US and c < DEL:
        # ASCII printable character.
        seq.len = 1
        seq.kind = SEQ_TEXT
        seq.width = 1
        return (seq^, 1)

    if c <= US or c == DEL or c < 0xC0:
        # C0 & C1 control characters, DEL, and stray continuation bytes.
        seq.len = 1
        seq.kind = SEQ_CTRL
        return (seq^, 1)

    # UTF-8 lead byte: first grapheme cluster under the method.
    var fc = _first_cluster(t, buf, i, method)
    seq.len = fc[0]
    seq.kind = SEQ_TEXT
    seq.width = fc[1]
    return (seq^, fc[0])


def _parse_csi(
    buf: List[UInt8], i: Int, var seq: Seq, is_dcs: Bool
) raises -> Tuple[Seq, Int]:
    """Prefix/params/intermediate/final states of a CSI or DCS sequence.

    Parameter bookkeeping mirrors upstream: the params list holds complete
    parameters plus the slot currently being accumulated; at the final byte
    the last slot is counted (unless nothing was collected at all).
    """
    var n = len(buf)
    if is_dcs:
        seq.kind = SEQ_STR
    else:
        seq.kind = SEQ_CSI
    var params = List[Int](capacity=MAX_PARAMS)
    params.append(MISSING_PARAM)
    var cmd = 0
    var j = i + 1
    if Int(buf[i]) == ESC:
        j = i + 2

    # Prefix state: '<' '=' '>' '?'
    while j < n:
        var b = Int(buf[j])
        if b >= 0x3C and b <= 0x3F:
            cmd &= ~(0xFF << 16)
            cmd |= b << 16
            j += 1
            continue
        break

    # Params state: digits, ';' and ':'
    while j < n:
        var b = Int(buf[j])
        if b >= 0x30 and b <= 0x39:
            if len(params) <= MAX_PARAMS:
                var cur = params[len(params) - 1]
                if (cur & PARAM_MASK) == MISSING_PARAM:
                    cur = 0
                var v = (cur & PARAM_MASK) * 10 + (b - 0x30)
                params[len(params) - 1] = v | (cur & HAS_MORE_FLAG)
            j += 1
            continue
        if b == 0x3A:  # ':'
            if len(params) <= MAX_PARAMS:
                params[len(params) - 1] |= HAS_MORE_FLAG
        if b == 0x3B or b == 0x3A:  # ';' or ':'
            if len(params) < MAX_PARAMS:
                params.append(MISSING_PARAM)
            j += 1
            continue
        break

    # Intermediate state: ' ' .. '/'
    while j < n:
        var b = Int(buf[j])
        if b >= 0x20 and b <= 0x2F:
            cmd &= ~(0xFF << 8)
            cmd |= b << 8
            j += 1
            continue
        break

    if j < n:
        var b = Int(buf[j])
        if b >= 0x40 and b <= 0x7E:
            # Count the last parameter (upstream increments paramsLen at the
            # final byte): nothing collected at all stays empty.
            var count = len(params)
            if len(params) == 1 and params[0] == MISSING_PARAM:
                count = 0
            var k = 0
            while k < count:
                seq.params.append(params[k])
                k += 1
            cmd &= ~0xFF
            cmd |= b
            seq.cmd = cmd
            if is_dcs:
                # DCS: collect the string data after the final byte.
                return _collect_string_data(buf, i, j + 1, seq^)
            seq.len = j - i + 1
            return (seq^, seq.len)
        # Invalid CSI/DCS sequence: return what was scanned so far.
        seq.cmd = cmd
        seq.len = j - i
        return (seq^, seq.len)
    # Ran out of input: consume the rest.
    seq.cmd = cmd
    seq.len = n - i
    return (seq^, seq.len)


def _collect_string_data(
    buf: List[UInt8], i: Int, j: Int, var seq: Seq
) raises -> Tuple[Seq, Int]:
    """DCS string data after the final byte: collect until ST (8-bit or
    ESC backslash) or a CAN/SUB cancel. BEL is plain data here (only OSC ends on
    BEL)."""
    var n = len(buf)
    var k = j
    seq.data_start = j
    while k < n:
        var d = Int(buf[k])
        if d == CAN or d == SUB:
            seq.len = k - i
            return (seq^, seq.len)
        if d == ST_8BIT:
            seq.len = k - i + 1
            return (seq^, seq.len)
        if d == ESC:
            if k + 1 < n and Int(buf[k + 1]) == 0x5C:
                seq.len = k - i + 2
                return (seq^, seq.len)
            # Cancel without consuming the ESC.
            seq.len = k - i
            return (seq^, seq.len)
        seq.data.append(UInt8(d))
        k += 1
    seq.len = n - i
    return (seq^, seq.len)


def _parse_string_seq(
    buf: List[UInt8], i: Int, var seq: Seq, kind: Int, osc_cmd: Bool
) raises -> Tuple[Seq, Int]:
    """String state: OSC/APC/SOS/PM data until BEL (OSC only), ST (8-bit or
    ESC backslash), or a CAN/SUB cancel. The OSC command number is parsed from the
    leading digits of the data."""
    var n = len(buf)
    seq.kind = kind
    var cmd = -1
    var j = i + 1
    if Int(buf[i]) == ESC:
        j = i + 2
    seq.data_start = j

    while j < n:
        var b = Int(buf[j])
        if b == BEL:
            if osc_cmd:
                if cmd < 0:
                    cmd = _scan_osc_cmd(seq.data)
                seq.len = j - i + 1
                seq.cmd = cmd
                return (seq^, seq.len)
            # BEL only terminates OSC; for others it is data.
        if b == CAN or b == SUB:
            # Cancel the sequence without consuming the cancel byte.
            if osc_cmd and cmd < 0:
                cmd = _scan_osc_cmd(seq.data)
            seq.len = j - i
            seq.cmd = cmd
            return (seq^, seq.len)
        if b == ST_8BIT:
            if osc_cmd and cmd < 0:
                cmd = _scan_osc_cmd(seq.data)
            seq.len = j - i + 1
            seq.cmd = cmd
            return (seq^, seq.len)
        if b == ESC:
            if j + 1 < n and Int(buf[j + 1]) == 0x5C:
                if osc_cmd and cmd < 0:
                    cmd = _scan_osc_cmd(seq.data)
                seq.len = j - i + 2
                seq.cmd = cmd
                return (seq^, seq.len)
            # Cancel: the ESC is re-processed by the caller.
            if osc_cmd and cmd < 0:
                cmd = _scan_osc_cmd(seq.data)
            seq.len = j - i
            seq.cmd = cmd
            return (seq^, seq.len)
        seq.data.append(UInt8(b))
        if osc_cmd and cmd < 0 and b == 0x3B:
            # Parse the command number from what precedes the first ';'.
            cmd = _scan_osc_cmd(seq.data)
        j += 1

    # Ran out of input (unterminated).
    if osc_cmd and cmd < 0:
        cmd = _scan_osc_cmd(seq.data)
    seq.len = n - i
    seq.cmd = cmd
    return (seq^, seq.len)


def _scan_osc_cmd(data: List[UInt8]) -> Int:
    """parseOscCmd over the collected data: the leading digit run, or -1."""
    var cmd = -1
    for b in data:
        var d = Int(b)
        if d < 0x30 or d > 0x39:
            break
        if cmd == -1:
            cmd = 0
        cmd = cmd * 10 + (d - 0x30)
    return cmd


def has_osc_prefix(buf: List[UInt8], start: Int) -> Bool:
    """HasOscPrefix for the sequence at start."""
    if Int(buf[start]) == OSC_8BIT:
        return True
    if start + 1 < len(buf) and Int(buf[start]) == ESC and Int(buf[start + 1]) == 0x5D:
        return True
    return False


def has_csi_prefix(buf: List[UInt8], start: Int) -> Bool:
    if Int(buf[start]) == CSI_8BIT:
        return True
    if start + 1 < len(buf) and Int(buf[start]) == ESC and Int(buf[start + 1]) == 0x5B:
        return True
    return False


def has_st_2byte_suffix(buf: List[UInt8], start: Int, length: Int) -> Bool:
    """terminated(): the sequence ends with the two-byte ST (ESC \\).

    The one-byte C1 form (0x9c) does not count (TERM-130): it is also a
    UTF-8 continuation byte, so a truncated multi-byte character is
    indistinguishable from a terminator.
    """
    if length < 2:
        return False
    var last = start + length - 1
    return Int(buf[last]) == 0x5C and Int(buf[last - 1]) == ESC
