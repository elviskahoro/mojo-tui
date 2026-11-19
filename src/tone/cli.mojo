"""tui.tone.cli: the charmtone CLI text renderers (07 §4 CLI, task W2.1).

Ports the `css`, `scss` and `vim` subcommands of cmd/charmtone @ cebf5ba
(TONE-060, TONE-061): one line per key in `Keys()` order, name lowercased.
The palette-guide default command (TONE-062) renders with the style layer
(lipgloss borders, blends, adaptive light/dark) and is deferred until the
style render pipeline lands (W2.5+); its committed goldens are
tests/goldens/tone/cli/guide.*.golden.

Also defines the `monokai_spectrum` default palette (README D8, TONE-063).
"""

from std.collections import List

from tui.tone.key import Key, keys


def _lower(name: String) -> String:
    var out = String()
    for cp in name.codepoints():
        var v = Int(cp)
        if v >= 65 and v <= 90:
            v += 32
        out += String(Codepoint(unsafe_unchecked_codepoint=UInt32(v)))
    return out


def render_css() raises -> String:
    """TONE-060: `--charmtone-<name>: #RRGGBB;` per key, Keys() order."""
    var out = String()
    for k in keys():
        out += "--charmtone-"
        out += _lower(k.name())
        out += ": "
        out += k.hex()
        out += ";\n"
    return out


def render_scss() raises -> String:
    """TONE-061: `$<name>: #RRGGBB;` per key, Keys() order."""
    var out = String()
    for k in keys():
        out += "$"
        out += _lower(k.name())
        out += ": "
        out += k.hex()
        out += ";\n"
    return out


def render_vim() raises -> String:
    """TONE-061: `let <name> = '#RRGGBB'` per key, Keys() order."""
    var out = String()
    for k in keys():
        out += "let "
        out += _lower(k.name())
        out += " = '"
        out += k.hex()
        out += "'\n"
    return out


# ---------------------------------------------------------------------------
# monokai_spectrum (README D8, TONE-063)
# ---------------------------------------------------------------------------


@fieldwise_init
struct MonokaiSpectrum(Copyable, Movable, ImplicitlyCopyable):
    """The default palette roles (README D8; TONE-063).

    Dark-first: `light_dark(is_dark)` resolves eagerly, so a single set of
    role values serves both modes in v0.
    """

    var background: String
    var foreground: String
    var red: String
    var orange: String
    var yellow: String
    var green: String
    var blue: String
    var purple: String
    var dimmed: String
    var gray: String

    def __eq__(self, other: MonokaiSpectrum) -> Bool:
        return (
            self.background == other.background
            and self.foreground == other.foreground
            and self.red == other.red
            and self.orange == other.orange
            and self.yellow == other.yellow
            and self.green == other.green
            and self.blue == other.blue
            and self.purple == other.purple
            and self.dimmed == other.dimmed
            and self.gray == other.gray
        )


def monokai_spectrum() -> MonokaiSpectrum:
    """TONE-063: the Monokai Pro Filter Spectrum role values (D8)."""
    return MonokaiSpectrum(
        "#222222",
        "#f7f1ff",
        "#fc618d",
        "#fd9353",
        "#fce566",
        "#7bd88f",
        "#5ad4e6",
        "#948ae3",
        "#8b888f",
        "#69676c",
    )
