"""The charmtone CLI: renders the CharmTone color palette (task W2.1, spec 07-tone.md).

Upstream: cmd/charmtone@cebf5ba (main.go), read for behaviour only. Upstream
wires the commands through cobra + fang, which are wave-5 ports; until they
land this is a thin hand-rolled dispatcher with the same surface:
`charmtone [css|scss|vim]`, default = the palette guide.

Byte-exact stdout for css/scss/vim is pinned by tests/goldens/tone/cli/
(D16) and compared end to end in scripts/test.sh. The palette guide
(TONE-062) is deferred: upstream renders it with lipgloss (the tui.style
layer, W2.2-W2.7); tracked in elviskahoro/tui#74.
"""

from std.sys import argv

from tui.tone import render_css, render_list, render_scss, render_vim

comptime USAGE = (
    "charmtone - CharmTone color palette tool\n"
    "\n"
    "Usage:\n"
    "  charmtone          Render the palette guide (not yet ported, see #74)\n"
    "  charmtone css      Generate CSS variables\n"
    "  charmtone scss     Print SCSS variables\n"
    "  charmtone vim      Generate Vim colorscheme\n"
    "  charmtone list     List palette names and hex values\n"
)

comptime GUIDE_DEFERRED = (
    "the palette guide is not implemented yet: it renders with the "
    "tui.style layer (wave 2), tracked in elviskahoro/tui#74"
)


def main() raises:
    var args = argv()
    if len(args) < 2:
        raise Error(GUIDE_DEFERRED)
    var cmd = args[1]
    if cmd == "css":
        print(render_css(), end="")
    elif cmd == "scss":
        print(render_scss(), end="")
    elif cmd == "vim":
        print(render_vim(), end="")
    elif cmd == "list":
        print(render_list(), end="")
    elif cmd == "help" or cmd == "--help" or cmd == "-h":
        print(USAGE, end="")
    else:
        raise Error("unknown command '" + cmd + "'\n\n" + USAGE)
