"""tui.freeze.svg: code/ANSI text to SVG (FRZ-020..026).

Geometry follows upstream freeze's main flow: character advance is
font_size/1.68 (`fontHeightToWidthRatio`), text lines sit on a
font_size*line_height leading, padding/margin expand around the
terminal rect, and the window controls, border, shadow and line
numbers decorate it. The JetBrains Mono font itself is referenced by
family name only (upstream embeds a base64 WOFF2; not ported).
"""

from tui.glamour import strip_ansi
from tui.glamour.lexer import tokenize_code
from tui.style.text import width as cell_width

from tui.freeze.config import (
    SIDE_BOTTOM,
    SIDE_LEFT,
    SIDE_RIGHT,
    SIDE_TOP,
    FreezeConfig,
)
from tui.freeze.theme import theme_for

comptime CHAR_RATIO = 1.68  # fontHeightToWidthRatio (ansi.go)


def _f2(x: Float64) -> String:
    """Two-decimal formatting like upstream's `%.2fpx` dimensions."""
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


def _escape(s: String) -> String:
    """XML text escaping (& < > and quotes in text nodes)."""
    var out = String()
    for cp in s.codepoint_slices():
        var c = String(cp)
        if c == "&":
            out += "&amp;"
        elif c == "<":
            out += "&lt;"
        elif c == ">":
            out += "&gt;"
        else:
            out += c
    return out^


def _num_width(x: Float64) -> Float64:
    return x


def render_svg(text: String, language: String, mut cfg: FreezeConfig) raises -> String:
    """FRZ-020: render `text` (already line-cut/wrapped) to a standalone
    SVG document. ANSI input is stripped to plain text (upstream's ANSI
    path replays colours itself; see FRZ-026)."""
    var theme = theme_for(cfg.theme)
    var plain_text = strip_ansi(text)
    var lines = List[String]()
    for ln in plain_text.split("\n"):
        lines.append(String(ln))
    # A trailing newline would add a phantom empty line upstream too
    # (chroma emits it); keep everything except one final empty piece
    # when the text ends with \n, matching terminal line counting.
    if len(lines) > 1 and lines[len(lines) - 1].byte_length() == 0:
        var trimmed = List[String]()
        for i in range(len(lines) - 1):
            trimmed.append(lines[i].copy())
        lines = trimmed^
    while len(lines) == 0:
        lines.append(String())

    var char_w = cfg.font_size / CHAR_RATIO
    var line_h = cfg.font_size * cfg.line_height
    var pad_top = cfg.padding[SIDE_TOP]
    var pad_right = cfg.padding[SIDE_RIGHT]
    var pad_bottom = cfg.padding[SIDE_BOTTOM]
    var pad_left = cfg.padding[SIDE_LEFT]
    var mar_top = cfg.margin[SIDE_TOP]
    var mar_right = cfg.margin[SIDE_RIGHT]
    var mar_bottom = cfg.margin[SIDE_BOTTOM]
    var mar_left = cfg.margin[SIDE_LEFT]
    if cfg.window:
        # svg.NewWindowControls(5.5, 19, 12) occupy ~19px at scale 1.
        pad_top += 19.0

    var longest = 0
    for ln in lines:
        var w = cell_width(ln.replace("\t", "    "))
        if w > longest:
            longest = w
    var gutter_w = 0.0
    if cfg.show_line_numbers:
        gutter_w = char_w * 5.0  # "%3d  " plus a separator cell

    var term_w: Float64
    var term_h = line_h * Float64(len(lines))
    if cfg.width > 0.0:
        term_w = cfg.width - mar_left - mar_right - pad_left - pad_right
    else:
        term_w = (Float64(longest + 1) * char_w) + gutter_w
    if cfg.height > 0.0:
        term_h = cfg.height - mar_top - mar_bottom - pad_top - pad_bottom
    var img_w = term_w + pad_left + pad_right + mar_left + mar_right
    var img_h = term_h + pad_top + pad_bottom + mar_top + mar_bottom
    if cfg.shadow_blur > 0.0 or cfg.shadow_x != 0.0 or cfg.shadow_y != 0.0:
        # Room for the blurred shadow silhouette.
        var grow = cfg.shadow_blur * 2.0
        img_w += grow
        img_h += grow

    var tx = mar_left
    var ty = mar_top
    var rx = _f2(cfg.border_radius)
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
    if cfg.shadow_blur > 0.0 or cfg.shadow_x != 0.0 or cfg.shadow_y != 0.0:
        out += (
            '<defs><filter id="shadow" x="-50%" y="-50%" width="200%"'
            + ' height="200%"><feGaussianBlur stdDeviation="'
            + _f2(cfg.shadow_blur / 2.0)
            + '"/></filter></defs>\n'
        )
        out += (
            '<rect x="'
            + _f2(tx + cfg.shadow_x)
            + '" y="'
            + _f2(ty + cfg.shadow_y)
            + '" width="'
            + _f2(term_w + pad_left + pad_right)
            + '" height="'
            + _f2(term_h + pad_top + pad_bottom)
            + '" rx="'
            + rx
            + '" fill="#000000" opacity="0.35" filter="url(#shadow)"/>\n'
        )
    out += (
        '<rect x="'
        + _f2(tx)
        + '" y="'
        + _f2(ty)
        + '" width="'
        + _f2(term_w + pad_left + pad_right)
        + '" height="'
        + _f2(term_h + pad_top + pad_bottom)
        + '" rx="'
        + rx
        + '" fill="'
        + cfg.background
        + '"'
    )
    if cfg.border_width > 0.0:
        out += (
            ' stroke="'
            + cfg.border_color
            + '" stroke-width="'
            + _f2(cfg.border_width)
            + '"'
        )
    out += "/>\n"
    if cfg.window:
        var cy = ty + 19.0 / 2.0 + 11.0
        var cols = List[String]()
        cols.append("#FF5F56")
        cols.append("#FFBD2E")
        cols.append("#27C93F")
        for i in range(3):
            out += (
                '<circle cx="'
                + _f2(tx + pad_left + 12.0 + Float64(i) * 20.0)
                + '" cy="'
                + _f2(cy)
                + '" r="6" fill="'
                + cols[i]
                + '"/>\n'
            )
    out += (
        '<g font-family="'
        + cfg.font_family
        + '" font-size="'
        + _f2(cfg.font_size)
        + 'px" xml:space="preserve">\n'
    )
    var text_x = tx + pad_left + gutter_w
    var max_lines = len(lines)
    if cfg.height > 0.0:
        var fits = Int(term_h / line_h)
        if fits < max_lines:
            max_lines = max(fits, 0)
    var num_w = String(len(lines)).byte_length()
    for li in range(max_lines):
        var y = ty + pad_top + Float64(li + 1) * line_h - line_h * 0.25
        out += (
            '<text x="'
            + _f2(text_x)
            + '" y="'
            + _f2(y)
            + '" fill="'
            + theme.text
            + '">'
        )
        if cfg.show_line_numbers:
            var num = String(li + 1)
            while num.byte_length() < num_w + 2:
                var padded_num = " " + num.copy()
                num = padded_num^
            var ln_fill = theme.line_numbers.copy()
            out += '<tspan fill="' + ln_fill + '">' + _escape(num + "  ") + "</tspan>"
        var tokens = tokenize_code(lines[li], language)
        for tok in tokens:
            var fill = theme.color_for(tok.kind)
            if fill == theme.text:
                out += _escape(tok.text)
            else:
                out += '<tspan fill="' + fill + '">' + _escape(tok.text) + "</tspan>"
        out += "</text>\n"
    out += "</g>\n</svg>\n"
    return out^


def svg_dimensions(svg: String) -> Tuple[Float64, Float64]:
    """FRZ-025: (width, height) parsed back out of a rendered document."""
    var w = 0.0
    var h = 0.0
    var wat = svg.find('width="')
    if wat:
        var rest = String(svg[byte = wat.value() + 7 :])
        var end = rest.find("px")
        if end:
            try:
                w = Float64(String(rest[byte = 0 : end.value()]))
            except:
                w = 0.0
    var hat = svg.find('height="')
    if hat:
        var rest2 = String(svg[byte = hat.value() + 8 :])
        var end2 = rest2.find("px")
        if end2:
            try:
                h = Float64(String(rest2[byte = 0 : end2.value()]))
            except:
                h = 0.0
    return (w, h)
