"""tui.bubbles.runeutil: input sanitizer (spec 03 CMP-RU).

Upstream: charm.land/bubbles/v2 internal/runeutil, read for behaviour only.
Operates on UTF-8 bytes: invalid sequences and U+FFFD are dropped, CR/LF map
to the newline replacement, TAB to the tab replacement, every other Unicode
control character (Cc: U+0000-001F, U+007F-009F) is dropped.
"""

from std.collections import List


struct Sanitizer(Copyable, Movable):
    var replace_newline: String
    var replace_tab: String

    def __init__(
        out self, replace_newline: String = "\n", replace_tab: String = "    "
    ):
        """Defaults per CMP-RU-001; overrides per CMP-RU-002."""
        self.replace_newline = replace_newline
        self.replace_tab = replace_tab

    def sanitize(self, s: String) -> String:
        var bs = List[UInt8]()
        for b in s.as_bytes():
            bs.append(b)
        return self.sanitize_bytes(bs)

    def sanitize_bytes(self, bs: List[UInt8]) -> String:
        """CMP-RU-003 over raw (possibly invalid) UTF-8 bytes."""
        var out = List[UInt8]()
        var nl = self.replace_newline.as_bytes()
        var tab = self.replace_tab.as_bytes()
        var i = 0
        var n = len(bs)
        while i < n:
            var b = Int(bs[i])
            if b < 0x80:
                if b == 0x0A or b == 0x0D:
                    for c in nl:
                        out.append(c)
                elif b == 0x09:
                    for c in tab:
                        out.append(c)
                elif b < 0x20 or b == 0x7F:
                    pass
                else:
                    out.append(UInt8(b))
                i += 1
                continue
            # multi-byte sequence: determine length and validate
            var need = 0
            if b >= 0xC2 and b <= 0xDF:
                need = 1
            elif b >= 0xE0 and b <= 0xEF:
                need = 2
            elif b >= 0xF0 and b <= 0xF4:
                need = 3
            if need == 0 or i + need > n - 1:
                i += 1
                continue
            var ok = True
            for k in range(1, need + 1):
                if (Int(bs[i + k]) & 0xC0) != 0x80:
                    ok = False
            if ok and need == 2:
                var b1 = Int(bs[i + 1])
                if (b == 0xE0 and b1 < 0xA0) or (b == 0xED and b1 >= 0xA0):
                    ok = False
            if ok and need == 3:
                var b1 = Int(bs[i + 1])
                if (b == 0xF0 and b1 < 0x90) or (b == 0xF4 and b1 >= 0x90):
                    ok = False
            if not ok:
                i += 1
                continue
            # C1 controls U+0080..009F are C2 80..9F; U+FFFD is EF BF BD
            if b == 0xC2 and Int(bs[i + 1]) < 0xA0:
                i += 2
                continue
            if b == 0xEF and Int(bs[i + 1]) == 0xBF and Int(bs[i + 2]) == 0xBD:
                i += 3
                continue
            for k in range(0, need + 1):
                out.append(bs[i + k])
            i += need + 1
        return String(unsafe_from_utf8=Span[UInt8](out))
