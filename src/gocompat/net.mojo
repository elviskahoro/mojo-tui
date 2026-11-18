"""tui.gocompat.net: Go `net` IP / IPMask / IPNet parsing and formatting
(FLG-274; the network value kinds FLG-180..FLG-183 and FLG-210/FLG-211).

Pinned byte for byte by tests/goldens/pflag/gocompat/net.json (31
`net.ParseIP` rows, 20 `net.ParseCIDR` rows, 12 `pflag.ParseIPv4Mask`
rows). IPv4 parts reject leading zeros (Go >= 1.17); zones (`%eth0`) are
rejected; `IP.String` prints the v4-mapped prefix (`::ffff:1.2.3.4`)
dotted and every other 16-byte address in Go `netip`'s RFC 5952 form
(longest zero-group run of at least two compressed to `::`, leftmost on
ties, lowercase hex).

Storage is a 16-byte SIMD vector plus a length (0, 4 or 16) so the
values are plain data and freely copyable.
"""

from std.collections import List


@fieldwise_init
struct IP(Copyable, Movable, ImplicitlyCopyable):
    """Go `net.IP`: 4 or 16 bytes, length 0 = the nil IP."""

    var n: Int
    var v: SIMD[DType.uint8, 16]

    def __eq__(self, other: IP) -> Bool:
        if self.n != other.n:
            return False
        return self.v == other.v


@fieldwise_init
struct IPMask(Copyable, Movable, ImplicitlyCopyable):
    """Go `net.IPMask`: 4 or 16 bytes."""

    var n: Int
    var v: SIMD[DType.uint8, 16]

    def __eq__(self, other: IPMask) -> Bool:
        if self.n != other.n:
            return False
        return self.v == other.v


@fieldwise_init
struct IPNet(Copyable, Movable, ImplicitlyCopyable):
    """Go `net.IPNet`: a masked network address plus its mask."""

    var ip: IP
    var mask: IPMask


def _nil_ip() -> IP:
    return IP(0, SIMD[DType.uint8, 16]())


def _bytes_to_ip(l: List[UInt8]) -> IP:
    var v = SIMD[DType.uint8, 16]()
    for i in range(len(l)):
        v[i] = l[i]
    return IP(len(l), v)


def _slice_ip(ip: IP, start: Int, count: Int) -> IP:
    var v = SIMD[DType.uint8, 16]()
    for i in range(count):
        v[i] = ip.v[start + i]
    return IP(count, v)


def _hex_digit(b: Int) -> Int:
    if b >= 48 and b <= 57:
        return b - 48
    if b >= 97 and b <= 102:
        return b - 97 + 10
    if b >= 65 and b <= 70:
        return b - 65 + 10
    return -1


def _dec_digit(b: Int) -> Int:
    if b >= 48 and b <= 57:
        return b - 48
    return -1


# ---------------------------------------------------------------------------
# IPv4
# ---------------------------------------------------------------------------


def _parse_ipv4(s: String) -> Tuple[IP, Bool]:
    """Go `net.parseIPv4`: dotted quad, no leading zeros, values <= 255."""
    var n = s.byte_length()
    var i: Int = 0
    var dots = 0
    var bytes = List[UInt8](capacity=4)
    var x: Int = 0
    var digits = 0
    while i < n:
        var c = Int(s.unsafe_ptr()[unsafe_offset=i])
        if c == 0x2E:  # '.'
            if digits == 0 or i + 1 == n or dots == 3:
                return Tuple(_nil_ip(), False)
            if digits > 1 and Int(s.unsafe_ptr()[unsafe_offset=i - digits]) == 0x30:
                return Tuple(_nil_ip(), False)  # leading zero
            if x > 255:
                return Tuple(_nil_ip(), False)
            bytes.append(UInt8(x))
            x = 0
            digits = 0
            dots += 1
        else:
            var d = _dec_digit(c)
            if d < 0:
                return Tuple(_nil_ip(), False)
            x = x * 10 + d
            digits += 1
            if x > 255:
                return Tuple(_nil_ip(), False)
        i += 1
    if dots != 3 or digits == 0:
        return Tuple(_nil_ip(), False)
    if digits > 1 and Int(s.unsafe_ptr()[unsafe_offset=n - digits]) == 0x30:
        return Tuple(_nil_ip(), False)
    if x > 255:
        return Tuple(_nil_ip(), False)
    bytes.append(UInt8(x))
    return Tuple(_bytes_to_ip(bytes), True)


def _dotted(ip: IP) -> String:
    var out = String()
    for i in range(4):
        if i > 0:
            out += "."
        out += String(Int(ip.v[i]))
    return out


# ---------------------------------------------------------------------------
# IPv6
# ---------------------------------------------------------------------------


def _is_v4_mapped(ip: IP) -> Bool:
    """::ffff:0:0/96 (first 10 bytes zero, then ff ff)."""
    if ip.n != 16:
        return False
    var i = 0
    while i < 10:
        if ip.v[i] != UInt8(0):
            return False
        i += 1
    return ip.v[10] == UInt8(0xFF) and ip.v[11] == UInt8(0xFF)


def _parse_ipv6(s: String) -> Tuple[IP, Bool]:
    """Go `net.parseIPv6`: `::` compression (at most one), hex groups,
    optional trailing dotted quad, no zones."""
    var ip = List[UInt8](capacity=16)
    var i: Int = 0
    var n = s.byte_length()
    var ellipsis = -1  # byte position of the first ':' of a "::"
    var got = 0  # groups parsed explicitly
    if n >= 2 and Int(s.unsafe_ptr()[unsafe_offset=0]) == 0x3A and Int(
        s.unsafe_ptr()[unsafe_offset=1]
    ) == 0x3A:
        ellipsis = 0
        i = 2
        if i == n:
            var z = 0
            while z < 16:
                ip.append(UInt8(0))
                z += 1
            return Tuple(_bytes_to_ip(ip), True)
    elif n >= 1 and Int(s.unsafe_ptr()[unsafe_offset=0]) == 0x3A:
        return Tuple(_nil_ip(), False)  # leading single ':'
    while i < n:
        var h: Int = 0
        var digits = 0
        while i < n and digits < 4:
            var d = _hex_digit(Int(s.unsafe_ptr()[unsafe_offset=i]))
            if d < 0:
                break
            h = (h << 4) | d
            digits += 1
            i += 1
        if digits == 0:
            return Tuple(_nil_ip(), False)
        ip.append(UInt8(h >> 8))
        ip.append(UInt8(h & 0xFF))
        got += 1
        if i == n:
            break
        var c = Int(s.unsafe_ptr()[unsafe_offset=i])
        if c == 0x25:  # '%': zone
            return Tuple(_nil_ip(), False)
        if c == 0x2E:  # '.': embedded IPv4 tail replaces this group
            var shrunk = List[UInt8](capacity=16)
            var k = 0
            while k < len(ip) - 2:
                shrunk.append(ip[k])
                k += 1
            ip = shrunk^
            got -= 1
            var vstart = i - digits
            var quad = String(s[byte=vstart : n])
            var v4pair = _parse_ipv4(quad)
            if not v4pair[1]:
                return Tuple(_nil_ip(), False)
            ip.append(v4pair[0].v[0])
            ip.append(v4pair[0].v[1])
            ip.append(v4pair[0].v[2])
            ip.append(v4pair[0].v[3])
            got += 2
            break
        if c != 0x3A:
            return Tuple(_nil_ip(), False)
        i += 1
        if i == n:
            return Tuple(_nil_ip(), False)  # trailing single ':'
        if Int(s.unsafe_ptr()[unsafe_offset=i]) == 0x3A:
            if ellipsis >= 0:
                return Tuple(_nil_ip(), False)  # second "::"
            ellipsis = i - 1
            i += 1
            if i == n:
                break
    if ellipsis < 0:
        if got != 8 or len(ip) != 16:
            return Tuple(_nil_ip(), False)
        return Tuple(_bytes_to_ip(ip), True)
    return _assemble_ipv6(ip, got, ellipsis, s)


def _assemble_ipv6(
    ip: List[UInt8], got: Int, ellipsis: Int, s: String
) -> Tuple[IP, Bool]:
    """Insert the zero run at the `::` and check the group counts."""
    # count the groups before the "::" by re-scanning the prefix
    var before = 0
    var i: Int = 0
    var n = ellipsis
    var any = False
    while i < n:
        var c = Int(s.unsafe_ptr()[unsafe_offset=i])
        if c == 0x3A:
            if i + 1 < n and Int(s.unsafe_ptr()[unsafe_offset=i + 1]) == 0x3A:
                break
            if not any:
                return Tuple(_nil_ip(), False)  # leading ':' before "::"
            before += 1
            any = False
        else:
            any = True
        i += 1
    if any:
        before += 1
    var after = got - before
    if before + after > 7:
        return Tuple(_nil_ip(), False)
    var out = List[UInt8](capacity=16)
    var bi: Int = 0
    var g = 0
    while g < before:
        out.append(ip[bi])
        out.append(ip[bi + 1])
        bi += 2
        g += 1
    var z = before + after
    while z < 8:
        out.append(UInt8(0))
        out.append(UInt8(0))
        z += 1
    while bi < len(ip):
        out.append(ip[bi])
        out.append(ip[bi + 1])
        bi += 2
    if len(out) != 16:
        return Tuple(_nil_ip(), False)
    return Tuple(_bytes_to_ip(out), True)


# ---------------------------------------------------------------------------
# Public API
# ---------------------------------------------------------------------------


def parse_ip(s: String) -> Tuple[IP, Bool]:
    """Go `net.ParseIP` (no zones; IPv4 rejects leading zeros)."""
    if s == "":
        return Tuple(_nil_ip(), False)
    var has_colon = False
    var has_dot = False
    for i in range(s.byte_length()):
        var b = Int(s.unsafe_ptr()[unsafe_offset=i])
        if b == 0x3A:
            has_colon = True
        elif b == 0x2E:
            has_dot = True
    if has_colon:
        return _parse_ipv6(s)
    if has_dot:
        return _parse_ipv4(s)
    return Tuple(_nil_ip(), False)


def ip_string(ip: IP) -> String:
    """Go `net.IP.String`."""
    if ip.n == 0:
        return "<nil>"
    if ip.n == 4:
        return _dotted(ip)
    if ip.n == 16:
        if _is_v4_mapped(ip):
            return _dotted(_slice_ip(ip, 12, 4))
        return _ip6_string(ip)
    return "?"


def _ip6_string(ip: IP) -> String:
    """Go `netip.Addr.appendTo6`: RFC 5952 with the longest zero run (of
    at least two groups, leftmost on ties) compressed."""
    var zero_start = -1
    var zero_end = -1
    var i = 0
    while i < 8:
        var j = i
        while j < 8 and (ip.v[j * 2] == UInt8(0) and ip.v[j * 2 + 1] == UInt8(0)):
            j += 1
        if j - i >= 2 and j - i > zero_end - zero_start:
            zero_start = i
            zero_end = j
        if j > i:
            i = j
        else:
            i += 1
    var out = String()
    i = 0
    while i < 8:
        if i == zero_start:
            out += "::"
            i = zero_end
            if i >= 8:
                break
        elif i > 0:
            out += ":"
        out += _hex_group(Int(ip.v[i * 2]) << 8 | Int(ip.v[i * 2 + 1]))
        i += 1
    return out


def _hex_group(v: Int) -> String:
    var out = String()
    var started = False
    var shift = 12
    while shift >= 0:
        var d = (v >> shift) & 0xF
        if d != 0 or started or shift == 0:
            started = True
            out += String("0123456789abcdef"[byte=d : d + 1])
        shift -= 4
    return out


def _dtoi(s: String) -> Tuple[Int, Int, Bool]:
    """Go `net.dtoi`: (value, consumed index, ok). Allows leading zeros,
    caps at 0xFFFFFFFF."""
    var n = s.byte_length()
    var i: Int = 0
    var big = False
    var x: Int = 0
    while i < n:
        var d = _dec_digit(Int(s.unsafe_ptr()[unsafe_offset=i]))
        if d < 0:
            break
        if big:
            i += 1
            continue
        if x > 0xFFFFFFFF // 10 or (x == 0xFFFFFFFF // 10 and Int(d) > 0xFFFFFFFF % 10):
            big = True
            i += 1
            continue
        x = x * 10 + d
        i += 1
    if i == 0:
        return Tuple(0, 0, False)
    if big or x > 0xFFFFFFFF:
        return Tuple(0xFFFFFFFF, i, False)
    return Tuple(x, i, True)


def _bad_cidr(s: String) -> Tuple[IP, IPNet, String]:
    var bad = "invalid CIDR address: " + s
    return Tuple(
        _nil_ip(), IPNet(_nil_ip(), IPMask(0, SIMD[DType.uint8, 16]())), bad
    )


def parse_cidr(s: String) -> Tuple[IP, IPNet, String]:
    """Go `net.ParseCIDR`: (ip, network, error; error "" when ok)."""
    var n = s.byte_length()
    var slash = -1
    var i = 0
    while i < n:
        if Int(s.unsafe_ptr()[unsafe_offset=i]) == 0x2F:
            slash = i
            break
        i += 1
    if slash < 0:
        return _bad_cidr(s)
    var addr = String(s[byte=0:slash])
    var mask = String(s[byte=slash + 1 : n])
    var ip: IP
    var iplen: Int
    var has_colon = False
    for j in range(addr.byte_length()):
        if Int(addr.unsafe_ptr()[unsafe_offset=j]) == 0x3A:
            has_colon = True
    if has_colon:
        var p6 = _parse_ipv6(addr)
        if not p6[1]:
            return _bad_cidr(s)
        ip = p6[0]
        iplen = 16
    else:
        var p4 = _parse_ipv4(addr)
        if not p4[1]:
            return _bad_cidr(s)
        ip = p4[0]
        iplen = 4
    var triple = _dtoi(mask)
    if not triple[2] or triple[1] != mask.byte_length():
        return _bad_cidr(s)
    var ones = triple[0]
    if ones < 0 or ones > 8 * iplen:
        return _bad_cidr(s)
    var m = _cidr_mask(ones, 8 * iplen)
    var net_ip = _ip_mask(ip, m)
    return Tuple(ip, IPNet(net_ip, m), "")


def _cidr_mask(ones: Int, bits: Int) -> IPMask:
    """Go `net.CIDRMask`."""
    var l = bits // 8
    var v = SIMD[DType.uint8, 16]()
    var i = 0
    while i < l:
        var remaining = ones - i * 8
        var byte: Int
        if remaining <= 0:
            byte = 0
        elif remaining >= 8:
            byte = 0xFF
        else:
            byte = (0xFF << (8 - remaining)) & 0xFF
        v[i] = UInt8(byte)
        i += 1
    return IPMask(l, v)


def _ip_mask(ip: IP, m: IPMask) -> IP:
    """Go `IP.Mask` (bitwise and; lengths must match)."""
    if ip.n != m.n:
        return _nil_ip()
    return IP(ip.n, ip.v & m.v)


def parse_ipv4_mask(s: String) -> Tuple[IPMask, Bool]:
    """`pflag.ParseIPv4Mask`: dotted IPv4, v4-mapped IPv6, or 8 hex
    digits."""
    var p = parse_ip(s)
    if p[1]:
        if p[0].n == 4:
            return Tuple(IPMask(p[0].n, p[0].v), True)
        if _is_v4_mapped(p[0]):
            return Tuple(_slice_mask(IPMask(p[0].n, p[0].v), 12, 4), True)
    if s.byte_length() == 8:
        var ok = True
        var v = SIMD[DType.uint8, 16]()
        var i = 0
        var bi = 0
        while i < 8:
            var hi = _hex_digit(Int(s.unsafe_ptr()[unsafe_offset=i]))
            var lo = _hex_digit(Int(s.unsafe_ptr()[unsafe_offset=i + 1]))
            if hi < 0 or lo < 0:
                ok = False
                break
            v[bi] = UInt8(hi * 16 + lo)
            bi += 1
            i += 2
        if ok:
            return Tuple(IPMask(4, v), True)
    return Tuple(IPMask(0, SIMD[DType.uint8, 16]()), False)


def _slice_mask(m: IPMask, start: Int, count: Int) -> IPMask:
    var v = SIMD[DType.uint8, 16]()
    for i in range(count):
        v[i] = m.v[start + i]
    return IPMask(count, v)


def _hex_byte_str(v: Int) -> String:
    var h = "0123456789abcdef"
    return String(h[byte=(v >> 4) : (v >> 4) + 1]) + String(
        h[byte=(v & 0xF) : (v & 0xF) + 1]
    )


def mask_string(m: IPMask) -> String:
    """Go `IPMask.String`: lowercase hex of the 4 bytes."""
    if m.n == 4:
        var out = String()
        for i in range(4):
            out += _hex_byte_str(Int(m.v[i]))
        return out
    if m.n == 16:
        var out16 = String()
        for i in range(16):
            out16 += _hex_byte_str(Int(m.v[i]))
        return out16
    return "<nil>"


def _mask_ones(m: IPMask) -> Int:
    """Count of leading one bits."""
    var ones = 0
    var i = 0
    while i < m.n:
        var byte = Int(m.v[i])
        var bit = 7
        while bit >= 0:
            if (byte >> bit) & 1 == 1:
                ones += 1
            else:
                return ones
            bit -= 1
        i += 1
    return ones


def _mask_is_v4_form(m: IPMask) -> Bool:
    """Whether the 16-byte mask is the v4-in-v6 form (first 12 bytes
    all 0xff)."""
    if m.n != 16:
        return False
    var i = 0
    while i < 12:
        if m.v[i] != UInt8(0xFF):
            return False
        i += 1
    return True


def net_string(net: IPNet) -> String:
    """Go `IPNet.String`: `<ip>/<prefix>`; v4-in-v6 nets print dotted
    with a 32-bit prefix."""
    if net.ip.n == 0 or net.mask.n == 0:
        return "<nil>"
    if net.ip.n == 16 and _is_v4_mapped(net.ip) and _mask_is_v4_form(
        net.mask
    ):
        var m4 = _slice_mask(net.mask, 12, 4)
        return _dotted(_slice_ip(net.ip, 12, 4)) + "/" + String(
            _mask_ones(m4)
        )
    return ip_string(net.ip) + "/" + String(_mask_ones(net.mask))


def ip_is_v4(ip: IP) -> Bool:
    """Whether the address is in the IPv4 form (4 bytes, or v4-mapped)."""
    if ip.n == 4:
        return True
    return _is_v4_mapped(ip)
