"""tui.freeze: code/ANSI screenshots (Charm freeze), SVG output.

Port notes: PNG/WebP conversion (upstream libsvg/resvg) and the embedded
JetBrains Mono WOFF2 are not ported — SVG text references the font family
by name. ANSI-coloured input renders as stripped plain text (upstream
replays SGR itself in a second pass). Upstream Go is read for behaviour
only.

Requirements (each pinned by a test with the same id):

- FRZ-001: padding/margin expansion for 1, 2, 4 values (else zero).
- FRZ-002: `cut_lines` window selection.
- FRZ-003: hard wrapping at a column width.
- FRZ-004: defaults from configurations/base.json.
- FRZ-005: base/default/full template configs.
- FRZ-010: the `charm` theme carries upstream style.go colours.
- FRZ-011: unknown themes fall back to charm; dracula/tokyo-night/
  monokai/github/solarized-dark resolve.
- FRZ-020: rendered SVG has the xml prolog, an <svg> root sized by
  padding+margin+longest line, and a background rect.
- FRZ-021: token tspans carry theme fills; plain runs stay unspanned.
- FRZ-022: window controls render three circles when window=True.
- FRZ-023: border radius/width and shadow filter are emitted when set.
- FRZ-024: line numbers gutter appears when requested.
- FRZ-025: `svg_dimensions` parses width/height back out.
- FRZ-026: ANSI input is stripped in the output text.
"""

from tui.freeze.config import (
    SIDE_BOTTOM,
    SIDE_LEFT,
    SIDE_RIGHT,
    SIDE_TOP,
    FreezeConfig,
    cut_lines,
    expand_padding,
    template_config,
    wrap_lines,
)
from tui.freeze.svg import render_svg, svg_dimensions
from tui.freeze.theme import FreezeTheme, charm_theme, theme_for
