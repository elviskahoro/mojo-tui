"""tui.bubbles.help: key-binding help view (spec 03 CMP-HLP).

Upstream: charm.land/bubbles/v2 help/help.go, read for behaviour only. The
`KeyMap` trait is modelled by passing the short list and the full groups to
`short_help_view` / `full_help_view` directly.
"""

from std.collections import List

from tui.bubbles.key import Binding
from tui.style import Style, color, join_horizontal, light_dark, width
from tui.style.style import TOP


struct Styles(Copyable, Movable):
    """CMP-HLP-001/002: dark-theme defaults (key #626262, desc #4A4A4A,
    separator and ellipsis #3C3C3C; Short* and Full* share them)."""

    var short_key: Style
    var short_desc: Style
    var short_separator: Style
    var ellipsis: Style
    var full_key: Style
    var full_desc: Style
    var full_separator: Style

    def __init__(out self, is_dark: Bool = True) raises:
        """`DefaultStyles(isDark)` (CMP-HLP-002, CMP-CORE-008): `LightDark`
        picks (light, dark); `Help()` uses the dark variant."""
        var ld = light_dark(is_dark)
        var key = Style().foreground(ld(color("#909090"), color("#626262")))
        var desc = Style().foreground(ld(color("#B2B2B2"), color("#4A4A4A")))
        var sep = Style().foreground(ld(color("#DADADA"), color("#3C3C3C")))
        self.short_key = key.copy()
        self.short_desc = desc.copy()
        self.short_separator = sep.copy()
        self.ellipsis = sep.copy()
        self.full_key = key^
        self.full_desc = desc^
        self.full_separator = sep^

    @no_inline
    def __deinit__(deinit self):
        pass

    @no_inline
    def __moveinit__(out self, deinit take: Self):
        self.short_key = take.short_key^
        self.short_desc = take.short_desc^
        self.short_separator = take.short_separator^
        self.ellipsis = take.ellipsis^
        self.full_key = take.full_key^
        self.full_desc = take.full_desc^
        self.full_separator = take.full_separator^

    @no_inline
    def __copyinit__(out self, existing: Self):
        self.short_key = existing.short_key.copy()
        self.short_desc = existing.short_desc.copy()
        self.short_separator = existing.short_separator.copy()
        self.ellipsis = existing.ellipsis.copy()
        self.full_key = existing.full_key.copy()
        self.full_desc = existing.full_desc.copy()
        self.full_separator = existing.full_separator.copy()


trait KeyMap:
    """CMP-HLP-010: `ShortHelp() []Binding` and `FullHelp() [][]Binding`;
    implemented by list, table and tree."""

    def short_help(self) -> List[Binding]:
        ...

    def full_help(self) -> List[List[Binding]]:
        ...


struct Help(Movable):
    var width: Int
    var show_all: Bool
    var short_separator: String
    var full_separator: String
    var ellipsis: String
    var styles: Styles

    def __init__(out self) raises:
        """CMP-HLP-001."""
        self.width = 0
        self.show_all = False
        self.short_separator = " • "
        self.full_separator = "    "
        self.ellipsis = "…"
        self.styles = Styles()

    def set_width(mut self, w: Int):
        self.width = w

    def view(self, short: List[Binding], full: List[List[Binding]]) raises -> String:
        """CMP-HLP-003."""
        if self.show_all:
            return self.full_help_view(full)
        return self.short_help_view(short)

    def view_keymap[K: KeyMap](self, keymap: K) raises -> String:
        """CMP-HLP-010: `Help.View(keyMap)`."""
        return self.view(keymap.short_help(), keymap.full_help())

    def _tail(self, total: Int, w: Int) raises -> String:
        """Upstream `shouldAddItem`: a non-empty tail means "stop here and
        append the ellipsis"; when the ellipsis does not fit the item is
        added anyway (which is why wide items can overflow the width)."""
        if self.width > 0 and total + w > self.width:
            var tail = " " + self.styles.ellipsis.copy().inline(True).render(
                self.ellipsis
            )
            if total + width(tail) < self.width:
                return tail
        return String()

    def short_help_view(self, bindings: List[Binding]) raises -> String:
        """CMP-HLP-004, CMP-HLP-005."""
        if len(bindings) == 0:
            return String()
        var out = String()
        var total = 0
        var separator = (
            self.styles.short_separator.copy().inline(True).render(self.short_separator)
        )
        for kb in bindings:
            if not kb.enabled():
                continue
            var sep = String()
            if total > 0:
                sep = separator
            var h = kb.help()
            var item = (
                sep
                + self.styles.short_key.copy().inline(True).render(h.key)
                + " "
                + self.styles.short_desc.copy().inline(True).render(h.desc)
            )
            var w = width(item)
            var tail = self._tail(total, w)
            if tail.byte_length() > 0:
                out += tail
                break
            total += w
            out += item
        return out

    def full_help_view(self, groups: List[List[Binding]]) raises -> String:
        """CMP-HLP-006, CMP-HLP-007."""
        if len(groups) == 0:
            return String()
        var cols = List[String]()
        var total = 0
        var separator = (
            self.styles.full_separator.copy().inline(True).render(self.full_separator)
        )
        for group in groups:
            var keys = List[String]()
            var descs = List[String]()
            for kb in group:
                if kb.enabled():
                    var h = kb.help()
                    keys.append(h.key)
                    descs.append(h.desc)
            if len(keys) == 0:
                continue
            var sep = String()
            if len(cols) > 0:
                sep = separator
            var key_col = self.styles.full_key.copy().render("\n".join(keys))
            var desc_col = self.styles.full_desc.copy().render("\n".join(descs))
            var col = join_horizontal(TOP, sep, key_col, " ", desc_col)
            var w = width(col)
            var tail = self._tail(total, w)
            if tail.byte_length() > 0:
                cols.append(tail)
                break
            total += w
            cols.append(col)
        var joined = String()
        for i in range(len(cols)):
            if i == 0:
                joined = cols[0]
            else:
                joined = join_horizontal(TOP, joined, cols[i])
        return joined
