"""tui.style.layout — join, place and the whitespace renderer (task W2.7).

Mojo port of `charm.land/lipgloss/v2` `join.go` (`JoinHorizontal`,
`JoinVertical`), `position.go` (`Place`, `PlaceHorizontal`, `PlaceVertical`)
and `whitespace.go` (the whitespace renderer), pinned through lipgloss
`a79c946` (task W2.7, tui-landscape spec 01 §4.14). Upstream is read for
behaviour only (README rule): the port reproduces the goldens committed
under `tests/goldens/lipgloss` (D16) and measures widths with this repo's
own tables (W0.3, decision D5).

Design notes:
- Positions are the `tui.style.style.Position` value type. Exact 0.0 / 1.0
  positions take upstream's `Top`/`Bottom`/`Left`/`Right` switch arms; any
  other value (including out-of-range ones, which are clamped for the
  fraction) takes the "somewhere in the middle" arm (STY-170).
- The middle arms split with Go's `math.Round` (half away from zero), not
  Mojo's half-to-even `round`: `JoinVertical(0.25, "A", "BBBB")` and
  `Place(8, 4, 0.5, ., "ab\\ncde")` both hinge on `round(2.5) == 3`.
- The whitespace renderer (`whitespace.go render`) always renders its
  cycled runes through the whitespace style, even the zero style: the
  zero-style `Render` is what converts tabs to 4 spaces, which is exactly
  how upstream turns 5 tab chars plus a 5-space short fill into 25 spaces
  (`place/chars_tab.golden`). Zero-width runes (tab, ZWJ) advance the
  cycle by at least one cell so they cannot loop forever, and a wide
  final rune that overshoots the width is kept whole.
- `PlaceHorizontal` writes the `getLines`-converted lines (tabs to 4
  spaces, `\\r\\n` folded, STY-177), while `PlaceVertical` counts height
  on the raw string and writes it unchanged, exactly like upstream.
- `Place` is `PlaceVertical(PlaceHorizontal(...))` with the same
  whitespace options applied to both axes (STY-168).
"""

from std.collections import List

from tui.style.render import _repeat_str, get_lines
from tui.style.style import Position, Style
from tui.term.width import WidthTables, string_width


# ---------------------------------------------------------------------------
# Position helpers (position.go value(), math.Round)


def _clamp_pos(p: Float64) -> Float64:
    """`Position.value()`: clamp to [0, 1] (STY-170)."""
    if p < 0.0:
        return 0.0
    if p > 1.0:
        return 1.0
    return p


def _go_round(x: Float64) -> Int:
    """Go `math.Round`: half away from zero (Mojo `round` is half-to-even)."""
    if x >= 0.0:
        return Int(x + 0.5)
    return -Int(-x + 0.5)


# ---------------------------------------------------------------------------
# Whitespace renderer (whitespace.go)


struct WhitespaceOptions(Copyable, Movable):
    """`WithWhitespaceChars` / `WithWhitespaceStyle` as one struct (§3.2).

    `chars` defaults to `""` (the renderer uses a single space); `style`
    defaults to the zero style, whose `Render` performs tab conversion
    only (STY-102) — the exact behaviour of upstream's zero `Style`.
    """

    var chars: String
    var style: Style

    def __init__(out self, chars: String = "", style: Style = Style()):
        self.chars = chars
        self.style = style.copy()


def _whitespace_render(t: WidthTables, ws: WhitespaceOptions, width: Int) -> String:
    """`whitespace.render(width)` (STY-169).

    Cycle the chars, advancing by each rune's width but at least 1 (tabs
    and zero-width runes cannot loop forever); pad with spaces if the
    accumulated string is short; render through the whitespace style.
    """
    var chars = ws.chars
    if chars == "":
        chars = " "
    var runes = List[Codepoint]()
    for cp in chars.codepoints():
        runes.append(cp)
    var out = String()
    var filled = 0
    var i = 0
    var nr = len(runes)
    while filled < width:
        var rs = String(runes[i % nr])
        out += rs
        var w = string_width(t, rs)
        if w < 1:
            w = 1
        filled += w
        i += 1
    var short = width - string_width(t, out)
    if short > 0:
        out += _repeat_str(" ", short)
    return ws.style.render(out)


# ---------------------------------------------------------------------------
# Join (join.go)


def join_horizontal(pos: Position, *strs: String) -> String:
    """`JoinHorizontal(pos, ...)` (STY-165, STY-170, STY-177).

    0 args -> `""`, 1 arg unchanged; shorter blocks are padded with empty
    lines (Top appends, Bottom prepends, otherwise `split = round(n*pos)`
    empty lines above and the rest below); every line is padded right with
    spaces to its own block's widest width.
    """
    var t = WidthTables()
    var blocks = List[List[String]]()
    var max_widths = List[Int]()
    var max_height = 0
    for s in strs:
        var info = get_lines(t, s)
        blocks.append(info.lines.copy())
        max_widths.append(info.widest)
        if len(info.lines) > max_height:
            max_height = len(info.lines)

    # Add extra lines so every block is the same height.
    var p = pos.value
    for b_idx in range(len(blocks)):
        var block = blocks[b_idx].copy()
        var missing = max_height - len(block)
        if missing <= 0:
            continue
        var split = _go_round(Float64(missing) * _clamp_pos(p))
        # Lines above = split (the last `split` extra lines go on top),
        # lines below = missing - split (STY-165's "1 above, 2 below" at
        # pos 0.25 with 3 missing lines).
        var above = split
        var below = missing - split
        var grown = List[String]()
        for _ in range(above):
            grown.append(String(""))
        for line in block:
            grown.append(line)
        for _ in range(below):
            grown.append(String(""))
        blocks[b_idx] = grown^

    var out = String()
    for row in range(max_height):
        for b_idx in range(len(blocks)):
            var line = blocks[b_idx][row]
            out += line
            var pad = max_widths[b_idx] - string_width(t, line)
            if pad > 0:
                out += _repeat_str(" ", pad)
        if row < max_height - 1:
            out += "\n"
    return out


def join_vertical(pos: Position, *strs: String) -> String:
    """`JoinVertical(pos, ...)` (STY-166, STY-170, STY-177).

    0 args -> `""`, 1 arg unchanged; each line is padded to the overall
    widest: Left pads right, Right pads left, otherwise
    `split = round(w*pos)`, `right = w - split`, `left = w - right`.
    """
    var t = WidthTables()
    var blocks = List[List[String]]()
    var max_width = 0
    for s in strs:
        var info = get_lines(t, s)
        blocks.append(info.lines.copy())
        if info.widest > max_width:
            max_width = info.widest

    var p = pos.value
    var out = String()
    for b_idx in range(len(blocks)):
        var block = blocks[b_idx].copy()
        for j in range(len(block)):
            var line = block[j]
            var w = max_width - string_width(t, line)
            if p == 0.0:
                # Left: pad right.
                out += line
                if w > 0:
                    out += _repeat_str(" ", w)
            elif p == 1.0:
                # Right: pad left.
                if w > 0:
                    out += _repeat_str(" ", w)
                out += line
            else:
                # Somewhere in the middle.
                if w < 1:
                    out += line
                else:
                    var split = _go_round(Float64(w) * _clamp_pos(p))
                    var right = w - split
                    var left = w - right
                    if left > 0:
                        out += _repeat_str(" ", left)
                    out += line
                    if right > 0:
                        out += _repeat_str(" ", right)
            if not (b_idx == len(blocks) - 1 and j == len(block) - 1):
                out += "\n"
    return out


# ---------------------------------------------------------------------------
# Place (position.go)


def _place_horizontal(
    t: WidthTables,
    width: Int,
    pos: Position,
    s: String,
    ws: WhitespaceOptions,
) -> String:
    """`PlaceHorizontal` (STY-167, STY-170).

    No-op when `width <= widest`; otherwise each line gets `gap + short`
    whitespace: Left all on the right, Right all on the left, otherwise
    `split = round(totalGap*pos)` with `left = totalGap - split`.
    """
    var info = get_lines(t, s)
    var content_width = info.widest
    var gap = width - content_width
    if gap <= 0:
        return s

    var p = pos.value
    var out = String()
    var lines = info.lines.copy()
    for i in range(len(lines)):
        var l = lines[i]
        var lw = string_width(t, l)
        var short = content_width - lw
        if short < 0:
            short = 0
        if p == 0.0:
            out += l
            out += _whitespace_render(t, ws, gap + short)
        elif p == 1.0:
            out += _whitespace_render(t, ws, gap + short)
            out += l
        else:
            var total_gap = gap + short
            var split = _go_round(Float64(total_gap) * _clamp_pos(p))
            var left = total_gap - split
            var right = total_gap - left
            out += _whitespace_render(t, ws, left)
            out += l
            out += _whitespace_render(t, ws, right)
        if i < len(lines) - 1:
            out += "\n"
    return out


def place_horizontal(
    width: Int, pos: Position, s: String, ws: WhitespaceOptions = WhitespaceOptions()
) -> String:
    """`PlaceHorizontal(width, pos, str, opts...)` (STY-167)."""
    return _place_horizontal(WidthTables(), width, pos, s, ws)


def _place_vertical(
    t: WidthTables,
    height: Int,
    pos: Position,
    s: String,
    ws: WhitespaceOptions,
) -> String:
    """`PlaceVertical` (STY-168, STY-170).

    No-op when `height <= lines`; otherwise `gap` whitespace lines of the
    block width: Top below, Bottom above, otherwise
    `split = round(gap*pos)` with `top = gap - split`.
    """
    var content_height = s.count("\n") + 1
    var gap = height - content_height
    if gap <= 0:
        return s

    var empty_line = _whitespace_render(t, ws, get_lines(t, s).widest)
    var p = pos.value
    var out = String()
    if p == 0.0:
        # Top: the gap goes below.
        out += s
        for _ in range(gap):
            out += "\n"
            out += empty_line
    elif p == 1.0:
        # Bottom: the gap goes above.
        for _ in range(gap):
            out += empty_line
            out += "\n"
        out += s
    else:
        # Somewhere in the middle.
        var split = _go_round(Float64(gap) * _clamp_pos(p))
        var top = gap - split
        var bottom = gap - top
        for _ in range(top):
            out += empty_line
            out += "\n"
        out += s
        for _ in range(bottom):
            out += "\n"
            out += empty_line
    return out


def place_vertical(
    height: Int, pos: Position, s: String, ws: WhitespaceOptions = WhitespaceOptions()
) -> String:
    """`PlaceVertical(height, pos, str, opts...)` (STY-168)."""
    return _place_vertical(WidthTables(), height, pos, s, ws)


def place(
    width: Int,
    height: Int,
    hpos: Position,
    vpos: Position,
    s: String,
    ws: WhitespaceOptions = WhitespaceOptions(),
) -> String:
    """`Place(width, height, hPos, vPos, str, opts...)` (STY-167, STY-168).

    `PlaceVertical(PlaceHorizontal(...))` over one shared width-table set.
    """
    var t = WidthTables()
    return _place_vertical(
        t, height, vpos, _place_horizontal(t, width, hpos, s, ws), ws
    )
