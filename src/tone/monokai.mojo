"""tui.tone.monokai: the monokai_spectrum default palette (task W2.10,
spec 07-tone.md TONE-063, README decision D8).

Monokai Pro (Filter Spectrum) role colours, accepted as-is by the owner
(2026-11-18). Per D8 these replace upstream charmtone's defaults in the
default themes: W5.7/W5.9/W5.1 resolve their colours from this palette
(the theme wiring itself lands with those waves). CharmTone's 79 keys
stay available unchanged (tui.tone.constants).

The roles are `tui.style.Color` RGB values built from the D8 hexes, so
monokai roles and CharmTone keys plug into the same style layer
(TONE-050; see tui.style.color's W2.10 wiring). Field order equals the
D8 table order (background .. gray); tests pin every field to its D8 hex
via `tui.style.color.color("#RRGGBB")` in tests/test_w02_10_tone_style.mojo.
"""

from tui.style.color import Color


@fieldwise_init
struct MonokaiSpectrum(Copyable, ImplicitlyCopyable, Movable):
    """The ten README D8 roles as style colours, in D8 table order."""

    var background: Color
    var foreground: Color
    var red: Color
    var orange: Color
    var yellow: Color
    var green: Color
    var blue: Color
    var purple: Color
    var dimmed: Color
    var gray: Color


comptime MONOKAI_SPECTRUM = MonokaiSpectrum(
    Color.rgba(0x22, 0x22, 0x22),  # background #222222
    Color.rgba(0xF7, 0xF1, 0xFF),  # foreground #f7f1ff
    Color.rgba(0xFC, 0x61, 0x8D),  # red #fc618d
    Color.rgba(0xFD, 0x93, 0x53),  # orange #fd9353
    Color.rgba(0xFC, 0xE5, 0x66),  # yellow #fce566
    Color.rgba(0x7B, 0xD8, 0x8F),  # green #7bd88f
    Color.rgba(0x5A, 0xD4, 0xE6),  # blue #5ad4e6
    Color.rgba(0x94, 0x8A, 0xE3),  # purple #948ae3
    Color.rgba(0x8B, 0x88, 0x8F),  # dimmed #8b888f
    Color.rgba(0x69, 0x67, 0x6C),  # gray #69676c
)


def monokai_spectrum() -> MonokaiSpectrum:
    """The default palette (TONE-063): the README D8 roles as style
    colours. A fresh copy each call, like tui.tone.keys()."""
    return MONOKAI_SPECTRUM
