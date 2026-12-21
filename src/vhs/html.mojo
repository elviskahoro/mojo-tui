"""tui.vhs.html: frames to a standalone HTML page (VHS-032).

Every recorded frame becomes a styled <pre> block (cell runs as
<span style>), stacked in playback order on the theme background.
"""

from tui.term.emulate import A_BOLD, A_REVERSE, Screen
from tui.vhs.exec import VhsSettings
from tui.vhs.svg import _cell_colors, _esc
from tui.vhs.theme import VhsTheme


def render_frames_html(frames: List[Screen], st: VhsSettings) raises -> String:
    """VHS-032: all frames as <pre> snapshots in one document."""
    var theme = st.theme()
    var out = String()
    out += '<!DOCTYPE html>\n<html><head><meta charset="utf-8">\n'
    out += "<title>vhs recording</title>\n"
    out += (
        "<style>body{background:"
        + st.margin_fill
        + ";margin:0;padding:24px;font-family:monospace}"
        + "pre{background:"
        + theme.background
        + ";color:"
        + theme.foreground
        + ";padding:16px;margin:0 auto 16px;max-width:fit-content;"
        + "font-size:"
        + String(Int(st.font_size))
        + "px;line-height:"
        + String(st.line_height)
        + ";overflow:auto}</style>\n</head><body>\n"
    )
    for fr in frames:
        out += "<pre>"
        for y in range(fr.rows):
            var run_fg = theme.foreground
            var run_bg = theme.background
            var run_bold = False
            var run_text = String()
            var started = False
            for x in range(fr.cols):
                var cell = fr.at(x, y)
                var cc = _cell_colors(cell, theme)
                if started and (
                    cc[0] != run_fg or cc[1] != run_bg or cc[2] != run_bold
                ):
                    out += _span(run_text, run_fg, run_bg, run_bold, theme)
                    run_text = String()
                started = True
                run_fg = cc[0]
                run_bg = cc[1]
                run_bold = cc[2]
                run_text += cell.ch if cell.ch.byte_length() > 0 else " "
            if run_text.byte_length() > 0:
                out += _span(run_text, run_fg, run_bg, run_bold, theme)
            out += "\n"
        out += "</pre>\n"
    out += "</body></html>\n"
    return out^


def _span(text: String, fg: String, bg: String, bold: Bool, theme: VhsTheme) -> String:
    var style = String("color:" + fg)
    if bg != theme.background:
        style += ";background:" + bg
    if bold:
        style += ";font-weight:bold"
    return '<span style="' + style + '">' + _esc(text) + "</span>"
