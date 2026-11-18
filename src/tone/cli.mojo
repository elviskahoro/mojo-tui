"""tui.tone.cli: the charmtone CLI's palette-file renderers (task W2.1).

Upstream: cmd/charmtone/main.go@cebf5ba (renderCSS/renderSCSS/renderVIM),
read for behaviour only. TONE-060: css prints
`--charmtone-<lowercase name>: <HEX>;` per key in Keys() order; TONE-061:
scss prints `$<lowercase name>: <HEX>;` and vim prints
`let <lowercase name> = '<HEX>'` (name lowercased, spaces to `-`).

The default command's palette guide (TONE-062) is deferred to
elviskahoro/tui#74: upstream renders it with lipgloss, i.e. the tui.style
layer, which lands with W2.2-W2.7.
"""

from std.collections import List

from tui.tone.key import Key, keys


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


def render_vim() raises -> String:
    """Vim colorscheme variables, one per key in Keys() order (TONE-061)."""
    var out = String()
    var ks = keys()
    for k in ks:
        out += "let " + _slug(k) + " = '" + k.hex() + "'\n"
    return out
