"""tui.term.cellwidth: display width with a fast path.

Building `WidthTables` is expensive, so text made only of printable Latin
and a few known single-cell symbols (arrows, bullets, check mark, box bar)
is measured without them; anything else falls back to `string_width`.
"""

from tui.term.width import WidthTables, string_width


def _simple(c: Int) -> Bool:
    if c >= 0x20 and c < 0x7F:
        return True
    if c >= 0xA0 and c < 0x300:
        return True
    if c == 0x2022 or c == 0x2026 or c == 0x2713 or c == 0x2503:
        return True
    return c >= 0x2190 and c <= 0x2193


def cell_width(s: String) -> Int:
    var n = 0
    for cp in s.codepoint_slices():
        if not _simple(Int(ord(cp))):
            var t = WidthTables()
            return string_width(t, s)
        n += 1
    return n
