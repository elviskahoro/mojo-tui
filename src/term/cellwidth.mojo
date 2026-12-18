"""tui.term.cellwidth: display width with a fast path.

Building `WidthTables` is expensive, so text made only of printable Latin
and a few known single-cell symbols (arrows, bullets, check mark, box bar)
is measured without them; anything else falls back to `string_width`.
"""

from tui.term.width import WidthTables, string_width


def _cp_int(cp: StringSlice[...]) -> Int:
    """First codepoint of `cp` as an Int (non-raising `ord`)."""
    for c in String(cp).codepoints():
        return Int(c)
    return 0


def _simple(c: Int) -> Bool:
    if c >= 0x20 and c < 0x7F:
        return True
    if c >= 0xA0 and c < 0x300:
        return True
    if c == 0x2022 or c == 0x2026 or c == 0x2713 or c == 0x2503:
        return True
    return c >= 0x2190 and c <= 0x2193


def _wide(c: Int) -> Bool:
    """East Asian wide blocks (CJK, kana, Hangul, fullwidth forms)."""
    if c >= 0x1100 and c <= 0x115F:
        return True
    if c >= 0x2E80 and c <= 0xA4CF and c != 0x303F:
        return True
    if c >= 0xAC00 and c <= 0xD7A3:
        return True
    if c >= 0xF900 and c <= 0xFAFF:
        return True
    if c >= 0xFE30 and c <= 0xFE6F:
        return True
    if c >= 0xFF00 and c <= 0xFF60:
        return True
    return c >= 0xFFE0 and c <= 0xFFE6


def cell_width(s: String) -> Int:
    var n = 0
    for cp in s.codepoint_slices():
        var c = _cp_int(cp)
        if c == 0:
            continue  # NUL occupies no cell
        if _simple(c):
            n += 1
        elif _wide(c):
            n += 2
        else:
            var t = WidthTables()
            return string_width(t, s)
    return n
