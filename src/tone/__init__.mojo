"""tui.tone: colour palettes (Charm tone). Implemented from scratch in Mojo;
upstream is read for behaviour only.

Task W2.1 (spec 07-tone.md): the 79-key CharmTone palette with names, hex
values, RGBA() semantics, group listings, predicates, reverse lookup
(name_from_hex), deprecated Charcoal/Ash aliases, and the palette-file
renderers behind the charmtone CLI (css/scss/vim). The palette guide CLI
command and the style-layer wiring (Key -> style.Color, monokai_spectrum)
are W2.10 / elviskahoro/tui#74.

Typical use:

    from tui.tone import Charple, Sash, keys, name_from_hex

    Charple.name()      # "Charple"
    Charple.hex()       # "#6B50FF"
    Charple.rgba16()    # Go color.Color semantics
    name_from_hex("#6b50ff")  # "Charple"
"""

from tui.tone.key import (
    Key,
    keys,
    spectrum,
    neutrals,
    charples,
    additions,
    deletions,
    name_from_hex,
)
from tui.tone.cli import render_css, render_scss, render_vim
from tui.tone.constants import *  # Cumin .. Sakura, Charcoal, Ash (TONE-005)
