"""tui.bubbles: Ready-made components for Bubble Tea applications.

A collection of reusable components:
- Utilities: key bindings, rune sanitizer, memoization
- Leaf components: cursor, spinner, timer, stopwatch, progress, paginator, help, viewport, filepicker
- Composite: textinput, textarea, table, tree, list

Ported from charm.land/bubbles@1deada954e6eead9c054837f1cd3d669e912cd4d
"""

from tui.bubbles.key import Binding, Help, matches
from tui.bubbles.runeutil import Sanitizer
from tui.bubbles.memoization import MemoCache
from tui.bubbles.paginator import (
    Paginator,
    KeyMap as PaginatorKeyMap,
    ARABIC,
    DOTS,
    format_ints,
)
