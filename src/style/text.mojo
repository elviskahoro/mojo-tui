"""tui.style.text — width/size, wrapping and range styling (task W2.7).

Mojo port of `charm.land/lipgloss/v2` `size.go` (`Width`, `Height`,
`Size`), the public `Wrap`/`WrapWriter` API of `wrap.go` (the word-wrap
half lives in `tui.style.render.wrap`, W2.5), `runes.go` (`StyleRunes`)
and `ranges.go` (`StyleRanges`, with its `x/ansi` helpers `Strip`, `Cut`
and `TruncateLeft`), pinned through lipgloss `a79c946` (task W2.7,
tui-landscape spec 01 §4.15). Upstream is read for behaviour only
(README rule): the port reproduces the goldens committed under
`tests/goldens/lipgloss` (D16) and measures widths with this repo's own
tables (W0.3, decision D5).

Design notes:
- `Width` splits on `\n` only and measures each raw line: tabs and other
  C0 controls contribute 0 cells (`"a\\tb"` is 2 wide), unlike the
  internal `getLines` (STY-177) which converts tabs first. `Height` is
  `count("\\n") + 1`, so `""` has height 1 (STY-175, STY-176).
- `StyleRunes` groups by RUNE (codepoint) index, not grapheme cluster,
  exactly like upstream's `[]rune` walk: matching index 0 of `"e\\u0301x"`
  styles only the `e` (STY-181).
- `StyleRanges` indices are CELL positions measured on the
  ANSI-stripped string; `Cut` = `Truncate` to `end` then `TruncateLeft`
  from `start`, so wide clusters are never split and the range that
  crosses a wide cluster keeps it whole (STY-182).
- `WrapWriter` is the incremental form of `tui.style.render`'s
  wrap-writer pass: pen style and link state accumulate across writes,
  each `\\n` closes then re-opens them (link first, then SGR), `Close`
  closes any open state, and `Write` after `Close` is a no-op returning
  `len(p)` (STY-178, STY-179). Upstream wraps an `io.Writer`; Mojo has
  no writer trait in scope, so the writer accumulates into an internal
  buffer exposed by `output()`. An escape sequence split across two
  `Write` calls is held back (upstream's parser holds the partial
  sequence) and emitted once complete, so the byte order matches.
"""

from std.collections import List

from tui.style.render import (
    ESC_BYTE,
    LinkState,
    RESET_STYLE,
    PenState,
    _bslice,
    _truncate,
    reset_hyperlink,
    set_hyperlink,
    split_lines,
    truncate,
)
from tui.style.style import Style
from tui.term.width import (
    WidthTables,
    _bytes_of,
    cluster_width,
    next_cluster_len,
    skip_escape,
    string_width,
)


# ---------------------------------------------------------------------------
# Size (size.go)


def width(s: String) -> Int:
    """`Width(str)`: max ANSI-stripped cell width over `\\n` lines (STY-175)."""
    var t = WidthTables()
    var w = 0
    for l in split_lines(s):
        var lw = string_width(t, l)
        if lw > w:
            w = lw
    return w


def height(s: String) -> Int:
    """`Height(str)`: `count("\\n") + 1`; `""` is 1 tall (STY-175)."""
    return s.count("\n") + 1


def size(s: String) -> Tuple[Int, Int]:
    """`Size(str)`: `(Width(str), Height(str))` (STY-175)."""
    return (width(s), height(s))


# ---------------------------------------------------------------------------
# WrapWriter (wrap.go)


def _escape_complete(b: List[UInt8], i: Int, end: Int) -> Bool:
    """Whether the escape starting at `i` and skipping to `end` is whole.

    `skip_escape` returns the buffer end when a sequence is unterminated,
    which is indistinguishable from a sequence that ends exactly at the
    buffer end, so the terminator byte is re-checked here.
    """
    var n = len(b)
    if end > n or end <= i + 1:
        return False
    var c1 = Int(b[i + 1])
    if c1 == 0x5B:  # CSI: final byte 0x40-0x7E, at least one byte after [
        return end - i >= 3 and Int(b[end - 1]) >= 0x40 and Int(b[end - 1]) <= 0x7E
    if c1 == 0x5D:  # OSC: BEL or ESC \\ terminator
        if end - i >= 3 and Int(b[end - 1]) == 0x07:
            return True
        return end - i >= 4 and Int(b[end - 2]) == ESC_BYTE and Int(b[end - 1]) == 0x5C
    if c1 == 0x50 or c1 == 0x58 or c1 == 0x5E or c1 == 0x5F:
        # DCS/SOS/PM/APC: ESC \\ terminator
        return end - i >= 4 and Int(b[end - 2]) == ESC_BYTE and Int(b[end - 1]) == 0x5C
    # Two-character escape.
    return end - i == 2


struct WrapWriter(Copyable, Movable):
    """`WrapWriter`: wraps writes, re-opening pen style and link per line."""

    var buf: String
    var pen: PenState
    var link: LinkState
    var closed: Bool
    var pending: String

    def __init__(out self):
        self.buf = String("")
        self.pen = PenState()
        self.link = LinkState()
        self.closed = False
        self.pending = String("")

    def write(mut self, p: String) -> Int:
        """`Write(p)`: forward runs, close/re-open state at newlines.

        Returns `len(p)` (the byte length). After `Close` this is a no-op
        that still returns `len(p)` (STY-179).
        """
        if self.closed:
            return p.byte_length()
        var data = self.pending + p
        self.pending = String("")
        var b = _bytes_of(data)
        var n = len(b)
        var start = 0
        var i = 0
        while i < n:
            var c = Int(b[i])
            if c == ESC_BYTE:
                var end = skip_escape(b, i)
                if not _escape_complete(b, i, end):
                    # Incomplete escape: hold it for the next write.
                    if i > start:
                        self.buf += _bslice(data, start, i)
                    self.pending = _bslice(data, i, n)
                    return p.byte_length()
                if end - i >= 3 and Int(b[i + 1]) == 0x5B and Int(b[end - 1]) == 0x6D:
                    self.pen.read_sgr(_bslice(data, i + 2, end - 1))
                elif (
                    end - i >= 5
                    and Int(b[i + 1]) == 0x5D
                    and Int(b[i + 2]) == 0x38
                    and Int(b[i + 3]) == 0x3B
                ):
                    var term = 1
                    if Int(b[end - 1]) == ESC_BYTE:
                        term = 2
                    self.link.read_osc8(_bslice(data, i + 4, end - term))
                i = end
                continue
            if c == 0x0A:
                if i > start:
                    self.buf += _bslice(data, start, i)
                if not self.pen.is_zero():
                    self.buf += RESET_STYLE
                if self.link.is_active():
                    self.buf += reset_hyperlink()
                self.buf += "\n"
                start = i + 1
                if self.link.is_active():
                    self.buf += set_hyperlink(self.link.url, self.link.params)
                if not self.pen.is_zero():
                    self.buf += self.pen.to_string()
            i += 1
        if start < n:
            self.buf += _bslice(data, start, n)
        return p.byte_length()

    def close(mut self):
        """`Close`: close any open style/link; writes after this are no-ops."""
        if self.pending != "":
            self.buf += self.pending
            self.pending = String("")
        if not self.pen.is_zero():
            self.buf += RESET_STYLE
        if self.link.is_active():
            self.buf += reset_hyperlink()
        self.closed = True

    def output(self) -> String:
        """The wrapped bytes accumulated so far (the upstream io.Writer)."""
        return self.buf


# ---------------------------------------------------------------------------
# ANSI helpers for StyleRanges (x/ansi strip.go / truncate.go)


def strip_ansi(s: String) -> String:
    """`ansi.Strip`: remove ANSI escape sequences, keep everything else."""
    var b = _bytes_of(s)
    var n = len(b)
    var out = String()
    var start = 0
    var i = 0
    while i < n:
        if Int(b[i]) == ESC_BYTE:
            if i > start:
                out += _bslice(s, start, i)
            i = skip_escape(b, i)
            start = i
            continue
        i += 1
    if start < n:
        out += _bslice(s, start, n)
    return out


def _truncate_left(t: WidthTables, s: String, n: Int, prefix: String) -> String:
    """`ansi.TruncateLeft`: drop the first `n` cells, keep escapes (STY-182).

    The cluster that crosses the `n` boundary is kept whole (a wide
    cluster is never split), escape sequences pass through even while
    cells are being dropped, and everything after the crossing point is
    copied verbatim.
    """
    if n <= 0:
        return s
    var b = _bytes_of(s)
    var bn = len(b)
    var out = String()
    var cur = 0
    var ignoring = True
    var i = 0
    while i < bn:
        if not ignoring:
            out += _bslice(s, i, bn)
            break
        var c = Int(b[i])
        if c == ESC_BYTE:
            var end = skip_escape(b, i)
            out += _bslice(s, i, end)
            i = end
            continue
        if c >= 0x80:
            var clen = next_cluster_len(t, b, i)
            var w = cluster_width(t, b, i, clen, False)
            var cluster = _bslice(s, i, i + clen)
            i += clen
            cur += w
            if cur > n and ignoring:
                ignoring = False
                out += prefix
            if cur > n:
                out += cluster
            continue
        if c >= 0x20 and c <= 0x7E:
            cur += 1
            if cur > n and ignoring:
                ignoring = False
                out += prefix
            if ignoring:
                i += 1
                continue
            out += String(Codepoint(UInt8(c)))
            i += 1
            continue
        # Control bytes: dropped while ignoring, kept afterwards.
        if ignoring:
            i += 1
            continue
        out += String(Codepoint(UInt8(c)))
        i += 1
    return out


def _cut(t: WidthTables, s: String, left: Int, right: Int) -> String:
    """`ansi.Cut(s, left, right)`: the `[left, right)` cell range (STY-182).

    `Truncate` to `right`, then `TruncateLeft` from `left`; wide clusters
    that cross a boundary are kept whole.
    """
    if right <= left:
        return String("")
    if left == 0:
        return _truncate(t, s, right, "")
    return _truncate_left(t, _truncate(t, s, right, ""), left, "")


# ---------------------------------------------------------------------------
# StyleRunes (runes.go)


def _int_in(lst: List[Int], v: Int) -> Bool:
    for x in lst:
        if x == v:
            return True
    return False


def style_runes(
    s: String, indices: List[Int], matched: Style, unmatched: Style
) -> String:
    """`StyleRunes(str, indices, matched, unmatched)` (STY-181).

    Groups consecutive RUNES (codepoints) by matched/unmatched membership
    at that rune index and renders each group with its style; indices out
    of bounds are ignored.
    """
    var runes = List[Codepoint]()
    for cp in s.codepoints():
        runes.append(cp)
    var n = len(runes)
    var out = String()
    var group = String("")
    for i in range(n):
        group += String(runes[i])
        var matches = _int_in(indices, i)
        var next_matches = _int_in(indices, i + 1)
        if matches != next_matches or i == n - 1:
            if matches:
                out += matched.render(group)
            else:
                out += unmatched.render(group)
            group = String("")
    return out


# ---------------------------------------------------------------------------
# StyleRanges (ranges.go)


struct StyleRange(Copyable, Movable):
    """`lipgloss.Range`: `[Start, End)` cell range with its style (STY-182)."""

    var start: Int
    var end: Int
    var style: Style

    def __init__(out self, start: Int, end: Int, style: Style):
        self.start = start
        self.end = end
        self.style = style.copy()


def new_range(start: Int, end: Int, style: Style) -> StyleRange:
    """`NewRange(start, end, style)` (STY-182)."""
    return StyleRange(start, end, style)


def style_ranges(s: String, *ranges: StyleRange) -> String:
    """`StyleRanges(s, ranges...)` (STY-182).

    No ranges -> `s` unchanged. Otherwise, for each range in order: copy
    the original ANSI-preserving text before it via `Cut`, render the
    range's stripped text with its style, and append the remainder via
    `TruncateLeft`. Ranges should be sorted and non-overlapping.
    """
    var count = 0
    for _ in ranges:
        count += 1
    if count == 0:
        return s

    var t = WidthTables()
    var buf = String()
    var last_idx = 0
    var stripped = strip_ansi(s)
    for r in ranges:
        if r.start > last_idx:
            buf += _cut(t, s, last_idx, r.start)
        buf += r.style.render(_cut(t, stripped, r.start, r.end))
        last_idx = r.end
    buf += _truncate_left(t, s, last_idx, "")
    return buf
