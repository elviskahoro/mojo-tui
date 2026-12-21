"""tui.tone.cli: the charmtone CLI's palette-file renderers (task W2.1).

Upstream: cmd/charmtone/main.go@cebf5ba (renderCSS/renderSCSS/renderVIM),
read for behaviour only. TONE-060: css prints
`--charmtone-<lowercase name>: <HEX>;` per key in Keys() order; TONE-061:
scss prints `$<lowercase name>: <HEX>;` and vim prints
`let <lowercase name> = '<HEX>'` (name lowercased, spaces to `-`).

The default command's palette guide (TONE-062, issue 74) is `render_guide`,
a port of cmd/charmtone/guide.go on top of tui.style; the caller supplies
the dark/light background decision and downsamples for the colour profile.
"""

from std.collections import List

from tui.style import Style, width as cell_width
from tui.style.borders import rounded_border
from tui.style.color import Color, blend_1d, light_dark, to_color
from tui.style.layout import join_horizontal
from tui.style.style import CENTER, RIGHT, TOP
from tui.tone.constants import (
    Bok,
    Blush,
    Butter,
    Char,
    Charple,
    Coral,
    Hazy,
    Ice,
    Malibu,
    Oyster,
    Pepper,
    Sash,
    Smoke,
    Soda,
    Squid,
    Tuna,
    Turtle,
    Uni,
    Violet,
    Zest,
)
from tui.tone.key import Key, charples, keys, spectrum


def _slug(k: Key) raises -> String:
    """Upstream: strings.ToLower(strings.ReplaceAll(k.String(), " ", "-"))."""
    return k.name().replace(" ", "-").lower()


def render_css() raises -> String:
    """CSS custom properties, one per key in Keys() order (TONE-060)."""
    var out = String()
    var ks = keys()
    for k in ks:
        out += "--charmtone-" + _slug(k) + ": " + k.hex() + ";\n"
    return out


def render_scss() raises -> String:
    """SCSS variables, one per key in Keys() order (TONE-061)."""
    var out = String()
    var ks = keys()
    for k in ks:
        out += "$" + _slug(k) + ": " + k.hex() + ";\n"
    return out


def render_list() raises -> String:
    """Palette names with hex values, one per key in Keys() order."""
    var out = String()
    var ks = keys()
    for k in ks:
        out += k.name() + " " + k.hex() + "\n"
    return out


def render_vim() raises -> String:
    """Vim colorscheme variables, one per key in Keys() order (TONE-061)."""
    var out = String()
    var ks = keys()
    for k in ks:
        out += "let " + _slug(k) + " = '" + k.hex() + "'\n"
    return out


@no_inline
def _st_logo() raises -> Style:
    return (
        Style()
        .foreground(to_color(Sash))
        .background(to_color(Charple))
        .padding(0, 1)
        .set_string("Charm™")
    )


@no_inline
def _st_fg(c: Color) -> Style:
    return Style().foreground(c)


@no_inline
def _st_key_name(widest: Int) -> Style:
    return Style().margin_left(2).width(widest).align(RIGHT)


@no_inline
def _st_bg() -> Style:
    return Style().width(8)


@no_inline
def _st_legend(subdued: Style) raises -> Style:
    return (
        subdued.border_style(rounded_border())
        .border_foreground(to_color(Char))
        .padding(0, 2)
        .margin_left(2)
    )


@no_inline
def _st_mark(c: Color, glyph: String) -> Style:
    return Style().foreground(c).set_string(glyph)


@no_inline
def _st_arrow(c: Color) -> Style:
    return Style().foreground(c).margin(0, 1).set_string("→")


@no_inline
def _st_block(w: Int) -> Style:
    return Style().align(CENTER).width(w)


@no_inline
def _st_bar_label(subdued: Style, c: Color) -> Style:
    return subdued.foreground(c)


@no_inline
def _blend_keys(size: Int, ks: List[Key]) raises -> String:
    var stops = List[Optional[Key]]()
    for k in ks:
        stops.append(Optional[Key](k))
    var out = String()
    var blended = blend_1d(size, stops)
    if blended is None:
        return out
    var cols = blended.take()
    for c in cols:
        out += Style().background(c).render(" ")
    return out


def _max_line_width(s: String) -> Int:
    var m = 0
    for line in s.split("\n"):
        var w = cell_width(String(line))
        if w > m:
            m = w
    return m


def render_guide(has_dark_bg: Bool) raises -> String:
    """The palette guide (TONE-062), truecolor output; downsample it for the
    wanted colour profile. Port of guide.go renderGuide."""
    var all_keys = keys()
    var widest = 0
    for k in all_keys:
        var w = cell_width(k.name())
        if w > widest:
            widest = w

    var ld = light_dark(has_dark_bg)
    var logo = _st_logo()
    var title = _st_fg(ld(to_color(Char), to_color(Smoke)))
    var subdued = _st_fg(ld(to_color(Squid), to_color(Oyster)))
    var fg = _st_key_name(widest)
    var bg = _st_bg()
    var hexs = _st_fg(ld(to_color(Smoke), to_color(Char)))
    var legend = _st_legend(subdued)
    var primary_mark = _st_mark(ld(to_color(Squid), to_color(Smoke)), "●")
    var secondary_mark = _st_mark(ld(to_color(Squid), to_color(Oyster)), "○")
    var arrow = _st_arrow(ld(to_color(Squid), to_color(Oyster)))

    var b = String()
    var tone_s = title.render("tone")
    var formula = subdued.render("• Formula Guide")
    b += "\n  " + logo.render() + " " + tone_s + " " + formula + "\n\n"

    var spec = spectrum()
    for i in range(len(spec)):
        b += _swatch(spec[i], fg, bg, hexs, primary_mark, secondary_mark)
        if i % 3 == 2:
            b += "\n"
        else:
            b += " "

    var total_width = _max_line_width(b)

    var grays = String()
    for i in range(Pepper.value, Soda.value + 1):
        grays += _swatch(Key(i), fg, bg, hexs, primary_mark, secondary_mark)
        if i < Soda.value:
            grays += "\n"
    var gray_width = _max_line_width(grays)

    b += "\n"

    var pm = primary_mark.render()
    var sm = secondary_mark.render()
    var primary_label = subdued.render(" Primary")
    var secondary_label = subdued.render(" Secondary")
    var legend_text = pm + primary_label + "  " + sm + secondary_label
    var legend_block = legend.render(legend_text)

    var grads = String()
    var gap = "  "
    var gap_width = cell_width(gap)
    var full_width = (total_width - gray_width) - cell_width(gap)
    if full_width % 2 != 0:
        full_width -= 1
    var half_width = full_width // gap_width

    var block = _st_block(half_width)
    var s = _st_bar_label(subdued, to_color(Squid))
    var arrow_s = arrow.render()

    var hb = List[Key]()
    hb.append(Hazy)
    hb.append(Blush)
    var left = _blend_keys(half_width, hb)
    var l1 = s.render("Hazy")
    var l2 = s.render("Blush")
    left += "\n" + block.render(l1 + arrow_s + l2)
    var bz = List[Key]()
    bz.append(Bok)
    bz.append(Zest)
    var right = _blend_keys(half_width, bz)
    var r1 = s.render("Bok")
    var r2 = s.render("Zest")
    right += "\n" + block.render(r1 + arrow_s + r2)
    grads += "\n" + join_horizontal(TOP, gap, left, right)

    block = _st_block(full_width)
    var long_keys = List[Key]()
    long_keys.append(Uni)
    long_keys.append(Coral)
    long_keys.append(Tuna)
    long_keys.append(Violet)
    long_keys.append(Malibu)
    long_keys.append(Turtle)
    var buf = _blend_keys(full_width, long_keys)
    var n1 = s.render("Uni")
    var n2 = s.render("Coral")
    var n3 = s.render("Tuna")
    var n4 = s.render("Violet")
    var n5 = s.render("Malibu")
    var n6 = s.render("Turtle")
    buf += "\n" + block.render(
        n1 + arrow_s + n2 + arrow_s + n3 + arrow_s + n4 + arrow_s + n5 + arrow_s + n6
    )
    grads += "\n\n" + join_horizontal(TOP, gap, buf)

    var charple_str = String()
    var ck = charples()
    for i in range(len(ck)):
        charple_str += _swatch(ck[i], fg, bg, hexs, primary_mark, secondary_mark)
        if i < len(ck) - 1:
            charple_str += "\n"
    var ends = _swatch(Butter, fg, bg, hexs, primary_mark, secondary_mark)
    ends += "\n"
    ends += _swatch(Ice, fg, bg, hexs, primary_mark, secondary_mark)
    grads += "\n\n" + join_horizontal(TOP, charple_str, " ", ends)

    b += join_horizontal(TOP, grays, " ", grads)
    b += "\n\n" + legend_block + "\n\n"
    return b


@no_inline
def _swatch(
    k: Key,
    fg: Style,
    bg: Style,
    hexs: Style,
    primary_mark: Style,
    secondary_mark: Style,
) raises -> String:
    var mark = String(" ")
    if k.is_primary():
        mark = primary_mark.render()
    elif k.is_secondary():
        mark = secondary_mark.render()
    var c = to_color(k)
    var name = k.name()
    var hx = k.hex()
    return (
        fg.foreground(c).render(name)
        + " "
        + mark
        + " "
        + bg.background(c).render()
        + " "
        + hexs.render(hx)
    )
