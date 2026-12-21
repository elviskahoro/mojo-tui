"""tui.vhs.svg: terminal frames to SVG (VHS-030..033).

Layout mirrors upstream's renderer: margin fill outside, padding
inside, an optional window bar (Rings/Colorful, left or right), and
per-cell-run text with theme colours. The first frame only is
rendered as a static SVG (upstream animates; this port's SVG output
is a still — multi-frame output goes through HTML stacking).
"""

from tui.term.emulate import A_BOLD, A_REVERSE, Cell, Screen
from tui.vhs.exec import VhsSettings
from tui.vhs.theme import VhsTheme


def _f2(x: Float64) -> String:
    var neg = x < 0.0
    var ax = -x if neg else x
    var scaled = Int(ax * 100.0 + 0.5)
    var whole = scaled // 100
    var frac = scaled % 100
    var fs = String(frac)
    if frac < 10:
        var padded = "0" + fs
        fs = padded^
    var s = String(whole) + "." + fs
    if neg:
        var negated = "-" + s
        return negated^
    return s^


def _esc(s: String) -> String:
    var out = String()
    for cp in s.codepoint_slices():
        var c = String(cp)
        if c == "&":
            out += "&amp;"
        elif c == "<":
            out += "&lt;"
        elif c == ">":
            out += "&gt;"
        elif c == '"':
            out += "&quot;"
        else:
            out += c
    return out^


def _cell_colors(cell: Cell, theme: VhsTheme) -> Tuple[String, String, Bool]:
    """(fg, bg, bold) with reverse video applied."""
    var fg = theme.color(cell.fg)
    var bg = theme.color(cell.bg) if cell.bg >= 0 else theme.background
    if cell.attrs & A_REVERSE != 0:
        var swap = fg.copy()
        fg = bg
        bg = swap^
    return (fg, bg, cell.attrs & A_BOLD != 0)


def _bar_colors(bar: String) -> List[String]:
    var out = List[String]()
    var colorful = bar.startswith("Colorful")
    if colorful:
        out.append("#FF5F56")
        out.append("#FFBD2E")
        out.append("#27C93F")
    else:
        out.append("#565F89")
        out.append("#565F89")
        out.append("#565F89")
    return out^


def render_frame_svg(screen: Screen, st: VhsSettings) raises -> String:
    """VHS-030: one frame as a standalone SVG document."""
    var theme = st.theme()
    var cw = st.char_w()
    var ch = st.char_h()
    var bar_h = st.window_bar_size if st.window_bar.byte_length() > 0 else 0.0
    var pad = st.padding
    var mar = st.margin if st.margin_fill.byte_length() > 0 else 0.0
    var img_w = st.width_px
    var img_h = st.height_px
    var tx = mar
    var ty = mar
    var rx = _f2(st.border_radius)
    var out = String()
    out += '<?xml version="1.0" encoding="UTF-8"?>\n'
    out += (
        '<svg width="'
        + _f2(img_w)
        + 'px" height="'
        + _f2(img_h)
        + 'px" viewBox="0 0 '
        + _f2(img_w)
        + " "
        + _f2(img_h)
        + '" xmlns="http://www.w3.org/2000/svg">\n'
    )
    # Margin canvas then terminal window.
    out += (
        '<rect x="0" y="0" width="'
        + _f2(img_w)
        + '" height="'
        + _f2(img_h)
        + '" fill="'
        + st.margin_fill
        + '"/>\n'
    )
    out += (
        '<rect x="'
        + _f2(tx)
        + '" y="'
        + _f2(ty)
        + '" width="'
        + _f2(img_w - 2.0 * mar)
        + '" height="'
        + _f2(img_h - 2.0 * mar)
        + '" rx="'
        + rx
        + '" fill="'
        + theme.background
        + '"/>\n'
    )
    if st.window_bar.byte_length() > 0:
        var right = st.window_bar.endswith("Right")
        var cols = _bar_colors(st.window_bar)
        var start_x = tx + (img_w - 2.0 * mar) - pad - 60.0 if right else tx + pad
        var cy = ty + bar_h / 2.0
        for i in range(3):
            out += (
                '<circle cx="'
                + _f2(start_x + 10.0 + Float64(i) * 20.0)
                + '" cy="'
                + _f2(cy)
                + '" r="6" fill="'
                + cols[i]
                + '"/>\n'
            )
    var text_x0 = tx + pad
    var text_y0 = ty + bar_h + pad
    # Cell background runs first (behind text).
    for y in range(screen.rows):
        var yy = text_y0 + Float64(y) * ch
        var run_start = 0
        var run_bg = theme.background
        var x = 0
        while x <= screen.cols:
            var bg = theme.background
            var at_end = x == screen.cols
            if not at_end:
                var cc = _cell_colors(screen.at(x, y), theme)
                bg = cc[1]
            if at_end or (x > run_start and bg != run_bg):
                if run_bg != theme.background and x > run_start:
                    out += (
                        '<rect x="'
                        + _f2(text_x0 + Float64(run_start) * cw)
                        + '" y="'
                        + _f2(yy)
                        + '" width="'
                        + _f2(Float64(x - run_start) * cw)
                        + '" height="'
                        + _f2(ch)
                        + '" fill="'
                        + run_bg
                        + '"/>\n'
                    )
                run_start = x
                run_bg = bg
            x += 1
    out += (
        '<g font-family="JetBrains Mono, monospace" font-size="'
        + _f2(st.font_size)
        + 'px" xml:space="preserve">\n'
    )
    for y in range(screen.rows):
        var yy = text_y0 + Float64(y + 1) * ch - ch * 0.22
        var line = String()
        line += (
            '<text x="'
            + _f2(text_x0)
            + '" y="'
            + _f2(yy)
            + '" fill="'
            + theme.foreground
            + '">'
        )
        var run_fg = theme.foreground
        var run_bold = False
        var run_text = String()
        for x in range(screen.cols):
            var cell = screen.at(x, y)
            var cc2 = _cell_colors(cell, theme)
            if (cc2[0] != run_fg or cc2[2] != run_bold) and run_text.byte_length() > 0:
                line += _wrap_run(run_text, run_fg, run_bold)
                run_text = String()
            run_fg = cc2[0]
            run_bold = cc2[2]
            run_text += _esc(cell.ch if cell.ch.byte_length() > 0 else " ")
        if run_text.byte_length() > 0:
            line += _wrap_run(run_text, run_fg, run_bold)
        line += "</text>\n"
        out += line
    out += "</g>\n</svg>\n"
    return out^


def _wrap_run(text: String, fg: String, bold: Bool) -> String:
    var open_tag = '<tspan fill="' + fg + '"'
    if bold:
        open_tag += ' font-weight="bold"'
    open_tag += ">"
    return open_tag + text + "</tspan>"


def render_frames_svg(frames: List[Screen], st: VhsSettings) raises -> String:
    """VHS-031: static SVG of the last frame (multi-frame animation
    is not ported; HTML stacks every frame)."""
    if len(frames) == 0:
        var empty = Screen(st.grid_size()[0], st.grid_size()[1])
        return render_frame_svg(empty, st)
    return render_frame_svg(frames[len(frames) - 1].copy(), st)
