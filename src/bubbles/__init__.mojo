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
from tui.bubbles.ids import next_component_id
from tui.bubbles.paginator import (
    Paginator,
    KeyMap as PaginatorKeyMap,
    ARABIC,
    DOTS,
    format_ints,
)
from tui.bubbles.spinner import (
    Spinner,
    SpinnerDef,
    TickMsg as SpinnerTickMsg,
    NextTick as SpinnerNextTick,
    line as spinner_line,
    dot as spinner_dot,
    mini_dot as spinner_mini_dot,
    jump as spinner_jump,
    pulse as spinner_pulse,
    points as spinner_points,
    globe as spinner_globe,
    moon as spinner_moon,
    monkey as spinner_monkey,
    meter as spinner_meter,
    hamburger as spinner_hamburger,
    ellipsis as spinner_ellipsis,
)
from tui.bubbles.duration import format_duration
from tui.bubbles.timer import (
    Timer,
    TimerEffect,
    StartStopMsg as TimerStartStopMsg,
    TickMsg as TimerTickMsg,
    TimeoutMsg as TimerTimeoutMsg,
)
from tui.bubbles.stopwatch import (
    Stopwatch,
    TickCmd as StopwatchTickCmd,
    TickMsg as StopwatchTickMsg,
    StartStopMsg as StopwatchStartStopMsg,
    ResetMsg as StopwatchResetMsg,
)

from tui.bubbles.progress import Progress, format_percent
from tui.bubbles.viewport import Viewport
from tui.bubbles.cursor import BlinkCmd, Cursor, mode_string
from tui.bubbles.help import Help as HelpModel, Styles as HelpStyles
from tui.bubbles.table import Column, Table, Styles as TableStyles
from tui.bubbles.textinput import (
    ECHO_NONE,
    ECHO_NORMAL,
    ECHO_PASSWORD,
    TextInput,
    Validator,
)
from tui.bubbles.tree import Tree
from tui.bubbles.textarea import (
    LineInfo,
    PromptFunc,
    TextArea,
    wrap as wrap_text,
)
from tui.bubbles.filepicker import Entry as FileEntry, Filepicker, humanize_bytes
from tui.bubbles.fuzzy import find as fuzzy_find, find_no_sort as fuzzy_find_no_sort
from tui.bubbles.list import (
    DefaultDelegate,
    DelegateResult,
    List_ as ListModel,
    ListCmd,
    ListItem,
    ListMsg,
)
