"""tui.bubbles.list: paginated list model (spec 03 CMP-LST).

Upstream: charm.land/bubbles/v2 list/list.go and defaultitem.go, read from the
pinned `charm/bubbles@1deada9` source for behaviour only. This slice covers
the unfiltered list: items, the default delegate, cursor and pagination,
title/status/pagination/help sections and `view`. Filtering (textinput,
`FilterMatchesMsg`), the spinner and status-message timers. `update(msg)` is
the concrete dispatcher; the delegate is the `DefaultDelegate` enum whose
`update` returns a `DelegateResult` (docs/decisions/w0-3-stored-callbacks.md).
"""

from std.collections import List

from tui.bubbles.help import Help as HelpModel, KeyMap
from tui.bubbles.key import Binding
from tui.bubbles.fuzzy import find as fuzzy_find, find_no_sort as fuzzy_find_no_sort
from tui.bubbles.paginator import DOTS, ARABIC, Paginator
from tui.bubbles.spinner import (
    Spinner,
    SpinnerDef,
    TickMsg as SpinnerTickMsg,
    NextTick as SpinnerNextTick,
)
from tui.bubbles.textinput import TextInput
from tui.style import (
    Style,
    color,
    join_vertical,
    style_runes,
    truncate,
    width as cell_width,
    height as cell_height,
)
from tui.style.borders import normal_border
from tui.style.style import LEFT

comptime FILTER_DEFAULT = 0
comptime FILTER_UNSORTED = 1

comptime UNFILTERED = 0
comptime FILTERING = 1
comptime FILTER_APPLIED = 2

comptime BULLET = "•"
comptime ELLIPSIS = "…"
# The Line spinner frame is one cell wide; upstream reserves it even when the
# spinner is hidden.
comptime SPINNER_WIDTH = 1


@fieldwise_init
struct ListItem(Copyable, Movable):
    """A `DefaultItem`: title, description and filter value (the title)."""

    var title: String
    var description: String

    def filter_value(self) -> String:
        return self.title


struct ItemStyles(Copyable, Movable):
    """CMP-LST-041 (dark theme)."""

    var normal_title: Style
    var normal_desc: Style
    var selected_title: Style
    var selected_desc: Style
    var dimmed_title: Style
    var dimmed_desc: Style
    var filter_match: Style

    @no_inline
    def __init__(out self) raises:
        self.normal_title = Style().foreground(color("#dddddd")).padding_left(2)
        self.normal_desc = Style().foreground(color("#777777")).padding_left(2)
        self.selected_title = (
            Style()
            .border(normal_border(), False, False, False, True)
            .border_foreground(color("#AD58B4"))
            .foreground(color("#EE6FF8"))
            .padding_left(1)
        )
        self.selected_desc = (
            Style()
            .border(normal_border(), False, False, False, True)
            .border_foreground(color("#AD58B4"))
            .foreground(color("#AD58B4"))
            .padding_left(1)
        )
        self.dimmed_title = Style().foreground(color("#777777")).padding_left(2)
        self.dimmed_desc = Style().foreground(color("#4D4D4D")).padding_left(2)
        self.filter_match = Style().underline(True)

    @no_inline
    def __deinit__(deinit self):
        pass

    @no_inline
    def __moveinit__(out self, deinit take: Self):
        self.normal_title = take.normal_title^
        self.normal_desc = take.normal_desc^
        self.selected_title = take.selected_title^
        self.selected_desc = take.selected_desc^
        self.dimmed_title = take.dimmed_title^
        self.dimmed_desc = take.dimmed_desc^
        self.filter_match = take.filter_match^

    @no_inline
    def __copyinit__(out self, existing: Self):
        self.normal_title = existing.normal_title.copy()
        self.normal_desc = existing.normal_desc.copy()
        self.selected_title = existing.selected_title.copy()
        self.selected_desc = existing.selected_desc.copy()
        self.dimmed_title = existing.dimmed_title.copy()
        self.dimmed_desc = existing.dimmed_desc.copy()
        self.filter_match = existing.filter_match.copy()


comptime MSG_OTHER: UInt8 = 0
comptime MSG_KEY: UInt8 = 1
comptime MSG_FILTER_MATCHES: UInt8 = 2
comptime MSG_SPINNER_TICK: UInt8 = 3
comptime MSG_STATUS_TIMEOUT: UInt8 = 4

comptime STATUS_MESSAGE_LIFETIME_NS = 1_000_000_000


struct ListMsg(Copyable, Movable):
    """CMP-LST-023: the messages `ListModel.update` dispatches, as a closed
    kind plus data (docs/decisions/w0-3-stored-callbacks.md). `MSG_OTHER`
    stands for any other message the app routes to the list (it only reaches
    the delegate, CMP-LST-025); `tag` identifies it to the delegate."""

    var kind: UInt8
    var key: String
    var text: String
    var tick_time_ns: Int
    var tick_id: Int
    var tick_tag: Int
    var match_index: List[Int]
    var match_runes: List[List[Int]]
    var tag: Int

    def __init__(out self, kind: UInt8):
        self.kind = kind
        self.key = String()
        self.text = String()
        self.tick_time_ns = 0
        self.tick_id = 0
        self.tick_tag = 0
        self.match_index = List[Int]()
        self.match_runes = List[List[Int]]()
        self.tag = 0

    @staticmethod
    def other(tag: Int) -> ListMsg:
        var m = ListMsg(MSG_OTHER)
        m.tag = tag
        return m^

    @staticmethod
    def key_press(key: String, text: String = "") -> ListMsg:
        var m = ListMsg(MSG_KEY)
        m.key = key
        m.text = text
        return m^

    @staticmethod
    def filter_matches(var index: List[Int], var runes: List[List[Int]]) -> ListMsg:
        """`FilterMatchesMsg` (CMP-LST-018)."""
        var m = ListMsg(MSG_FILTER_MATCHES)
        m.match_index = index^
        m.match_runes = runes^
        return m^

    @staticmethod
    def spinner_tick(time_ns: Int, id: Int, tag: Int) -> ListMsg:
        var m = ListMsg(MSG_SPINNER_TICK)
        m.tick_time_ns = time_ns
        m.tick_id = id
        m.tick_tag = tag
        return m^

    @staticmethod
    def status_timeout() -> ListMsg:
        return ListMsg(MSG_STATUS_TIMEOUT)


struct ListCmd(Copyable, Movable):
    """CMP-LST-023: what `ListModel.update` asks the runtime to do, the
    flattened `tea.Batch` (pure data, like `Cmd`). `delegate_tag` is a cmd
    the delegate asked for, opaque to the list."""

    var quit: Bool
    var blink: Bool
    var spinner_tick: Bool
    var spinner_delay_ns: Int
    var spinner_id: Int
    var spinner_tag: Int
    var status_timeout_ns: Int
    var delegate_tag: Int

    def __init__(out self):
        self.quit = False
        self.blink = False
        self.spinner_tick = False
        self.spinner_delay_ns = 0
        self.spinner_id = 0
        self.spinner_tag = 0
        self.status_timeout_ns = 0
        self.delegate_tag = 0

    def is_empty(self) -> Bool:
        return (
            not self.quit
            and not self.blink
            and not self.spinner_tick
            and self.status_timeout_ns == 0
            and self.delegate_tag == 0
        )


struct DelegateResult(Copyable, Movable):
    """CMP-LST-045: what `delegate.update(msg)` hands back instead of the
    upstream `ItemDelegate.Update(msg, *Model)` mutating the list: a cmd tag,
    a status message, an item to remove / select / replace. Owner-approved
    (#372) in place of a generic `ItemDelegate` trait."""

    var cmd_tag: Int
    var has_status: Bool
    var status_message: String
    var remove_index: Int
    var select_index: Int
    var set_index: Int
    var set_item: ListItem

    def __init__(out self):
        self.cmd_tag = 0
        self.has_status = False
        self.status_message = String()
        self.remove_index = -1
        self.select_index = -1
        self.set_index = -1
        self.set_item = ListItem("", "")


comptime DELEGATE_UPDATE_NONE: UInt8 = 0
comptime DELEGATE_UPDATE_STATUS_ON_KEY: UInt8 = 1
comptime DELEGATE_UPDATE_REMOVE_ON_KEY: UInt8 = 2


struct DefaultDelegate(Copyable, Movable):
    """CMP-LST-040, 044: upstream's `UpdateFunc`/`ShortHelpFunc`/`FullHelpFunc`
    are data: help binding lists and an update kind (docs/decisions/
    w0-3-stored-callbacks.md)."""

    var show_description: Bool
    var styles: ItemStyles
    var short_help_keys: List[Binding]
    var full_help_keys: List[List[Binding]]
    var update_kind: UInt8
    var update_key: String
    var update_status: String
    var _height: Int
    var _spacing: Int

    def __init__(out self) raises:
        self.show_description = True
        self.styles = ItemStyles()
        self.short_help_keys = List[Binding]()
        self.full_help_keys = List[List[Binding]]()
        self.update_kind = DELEGATE_UPDATE_NONE
        self.update_key = ""
        self.update_status = ""
        self._height = 2
        self._spacing = 1

    def height(self) -> Int:
        return self._height if self.show_description else 1

    def set_height(mut self, h: Int):
        self._height = h

    def spacing(self) -> Int:
        return self._spacing

    def set_spacing(mut self, s: Int):
        self._spacing = s

    def short_help(self) -> List[Binding]:
        """CMP-LST-044: empty when no help is configured."""
        return self.short_help_keys.copy()

    def full_help(self) -> List[List[Binding]]:
        return self.full_help_keys.copy()

    def update_status_for(self, key: String) -> String:
        """CMP-LST-044: the status message the update kind sets for `key`
        (empty string: no change)."""
        if self.update_kind == DELEGATE_UPDATE_STATUS_ON_KEY and key == self.update_key:
            return self.update_status
        return ""

    def update(self, msg: ListMsg, selected_index: Int) -> DelegateResult:
        """CMP-LST-045: the delegate's `Update`, as data. Only key messages
        are acted on by the built-in kinds; every message is offered."""
        var r = DelegateResult()
        if msg.kind != MSG_KEY or msg.key != self.update_key:
            return r^
        if self.update_kind == DELEGATE_UPDATE_STATUS_ON_KEY:
            r.has_status = True
            r.status_message = self.update_status
        elif self.update_kind == DELEGATE_UPDATE_REMOVE_ON_KEY:
            r.remove_index = selected_index
            if self.update_status != "":
                r.has_status = True
                r.status_message = self.update_status
        return r^


struct ListStyles(Copyable, Movable):
    """CMP-LST-003 (dark theme)."""

    var title_bar: Style
    var title: Style
    var status_bar: Style
    var status_empty: Style
    var status_bar_filter_count: Style
    var no_items: Style
    var arabic_pagination: Style
    var pagination: Style
    var help: Style
    var active_dot: Style
    var inactive_dot: Style
    var divider_dot: Style
    var spinner: Style

    @no_inline
    def __init__(out self) raises:
        var very_subdued = color("#3C3C3C")
        var subdued = color("#5C5C5C")
        self.title_bar = Style().padding(0, 0, 1, 2)
        self.title = (
            Style().background(color("62")).foreground(color("230")).padding(0, 1)
        )
        self.status_bar = Style().foreground(color("#777777")).padding(0, 0, 1, 2)
        self.status_empty = Style().foreground(subdued)
        self.status_bar_filter_count = Style().foreground(very_subdued)
        self.no_items = Style().foreground(color("#626262"))
        self.arabic_pagination = Style().foreground(subdued)
        self.pagination = Style().padding_left(2)
        self.help = Style().padding(1, 0, 0, 2)
        self.active_dot = Style().foreground(color("#979797")).set_string(BULLET)
        self.inactive_dot = Style().foreground(very_subdued).set_string(BULLET)
        self.divider_dot = (
            Style().foreground(very_subdued).set_string(" " + BULLET + " ")
        )
        self.spinner = Style().foreground(color("#747373"))

    @no_inline
    def __deinit__(deinit self):
        pass

    @no_inline
    def __moveinit__(out self, deinit take: Self):
        self.title_bar = take.title_bar^
        self.title = take.title^
        self.status_bar = take.status_bar^
        self.status_empty = take.status_empty^
        self.status_bar_filter_count = take.status_bar_filter_count^
        self.no_items = take.no_items^
        self.arabic_pagination = take.arabic_pagination^
        self.pagination = take.pagination^
        self.help = take.help^
        self.active_dot = take.active_dot^
        self.inactive_dot = take.inactive_dot^
        self.divider_dot = take.divider_dot^
        self.spinner = take.spinner^

    @no_inline
    def __copyinit__(out self, existing: Self):
        self.title_bar = existing.title_bar.copy()
        self.title = existing.title.copy()
        self.status_bar = existing.status_bar.copy()
        self.status_empty = existing.status_empty.copy()
        self.status_bar_filter_count = existing.status_bar_filter_count.copy()
        self.no_items = existing.no_items.copy()
        self.arabic_pagination = existing.arabic_pagination.copy()
        self.pagination = existing.pagination.copy()
        self.help = existing.help.copy()
        self.active_dot = existing.active_dot.copy()
        self.inactive_dot = existing.inactive_dot.copy()
        self.divider_dot = existing.divider_dot.copy()
        self.spinner = existing.spinner.copy()


def _b(keys: String, hk: String, hd: String) -> Binding:
    var ks = List[String]()
    for k in keys.split(","):
        ks.append(String(k))
    return Binding(ks, hk, hd)


struct ListKeys(Movable):
    """CMP-LST-002 as in the pinned source."""

    var cursor_up: Binding
    var cursor_down: Binding
    var prev_page: Binding
    var next_page: Binding
    var go_to_start: Binding
    var go_to_end: Binding
    var filter: Binding
    var clear_filter: Binding
    var cancel_while_filtering: Binding
    var accept_while_filtering: Binding
    var show_full_help: Binding
    var close_full_help: Binding
    var quit: Binding
    var force_quit: Binding

    def __init__(out self):
        self.cursor_up = _b("up,k", "↑/k", "up")
        self.cursor_down = _b("down,j", "↓/j", "down")
        self.prev_page = _b("left,h,pgup,b,u", "←/h/pgup", "prev page")
        self.next_page = _b("right,l,pgdown,f,d", "→/l/pgdn", "next page")
        self.go_to_start = _b("home,g", "g/home", "go to start")
        self.go_to_end = _b("end,G", "G/end", "go to end")
        self.filter = _b("/", "/", "filter")
        self.clear_filter = _b("esc", "esc", "clear filter")
        self.cancel_while_filtering = _b("esc", "esc", "cancel")
        self.accept_while_filtering = _b(
            "enter,tab,shift+tab,ctrl+k,up,ctrl+j,down", "enter", "apply filter"
        )
        self.show_full_help = _b("?", "?", "more")
        self.close_full_help = _b("?", "?", "close help")
        self.quit = _b("v", "v", "select")
        self.force_quit = _b("ctrl+c", "", "")


def _clamp(v: Int, low: Int, high: Int) -> Int:
    var x = v if v > low else low
    return x if x < high else high


struct List_(KeyMap, Movable):
    var title: String
    var items: List[ListItem]
    var delegate: DefaultDelegate
    var styles: ListStyles
    var keys: ListKeys
    var help: HelpModel
    var paginator: Paginator
    var infinite_scrolling: Bool
    var filter_kind: Int
    var additional_short_help: List[Binding]
    var additional_full_help: List[Binding]
    var _disable_quit: Bool
    var filter_state: Int
    var filter_input: TextInput
    var _filtered_index: List[Int]
    var _filtered_matches: List[List[Int]]
    var _has_filtered: Bool
    var status_message: String
    var spinner: Spinner
    var _show_spinner: Bool
    var _cursor: Int
    var _width: Int
    var _height: Int
    var _show_title: Bool
    var _show_filter: Bool
    var _show_status_bar: Bool
    var _show_pagination: Bool
    var _show_help: Bool
    var _filtering_enabled: Bool
    var _item_singular: String
    var _item_plural: String

    def __init__(
        out self,
        var items: List[ListItem],
        var delegate: DefaultDelegate,
        width: Int,
        height: Int,
    ) raises:
        """CMP-LST-001."""
        self.title = "List"
        self.items = items^
        self.delegate = delegate^
        self.styles = ListStyles()
        self.keys = ListKeys()
        self.help = HelpModel()
        self.paginator = Paginator()
        self.paginator.type = DOTS
        self.paginator.active_dot = self.styles.active_dot.copy().render()
        self.paginator.inactive_dot = self.styles.inactive_dot.copy().render()
        self.infinite_scrolling = False
        self.filter_kind = FILTER_DEFAULT
        self.additional_short_help = List[Binding]()
        self.additional_full_help = List[Binding]()
        self._disable_quit = False
        self.filter_state = UNFILTERED
        self.filter_input = TextInput()
        self.filter_input.prompt = "Filter: "
        self.filter_input.char_limit = 64
        _ = self.filter_input.focus()
        self._filtered_index = List[Int]()
        self._filtered_matches = List[List[Int]]()
        self._has_filtered = False
        self.status_message = String()
        self.spinner = Spinner()
        self.spinner.style = self.styles.spinner.copy()
        self._show_spinner = False
        self._cursor = 0
        self._width = width
        self._height = height
        self._show_title = True
        self._show_filter = True
        self._show_status_bar = True
        self._show_pagination = True
        self._show_help = True
        self._filtering_enabled = True
        self._item_singular = "item"
        self._item_plural = "items"
        self._update_pagination()
        self._update_keybindings()

    # -- accessors (CMP-LST-008, 012, 031) --------------------------------------

    def visible_items(self) -> List[ListItem]:
        """CMP-LST-012."""
        if self.filter_state == UNFILTERED:
            return self.items.copy()
        var out = List[ListItem]()
        for i in self._filtered_index:
            out.append(self.items[i].copy())
        return out^

    def _visible_count(self) -> Int:
        if self.filter_state == UNFILTERED:
            return len(self.items)
        return len(self._filtered_index)

    def matches_for_item(self, index: Int) -> List[Int]:
        """CMP-LST-016."""
        if not self._has_filtered or index >= len(self._filtered_matches):
            return List[Int]()
        return self._filtered_matches[index].copy()

    def filter_value(self) -> String:
        """CMP-LST-022."""
        return self.filter_input.value()

    def setting_filter(self) -> Bool:
        """CMP-LST-022: `filter_state == FILTERING`."""
        return self.filter_state == FILTERING

    def is_filtered(self) -> Bool:
        """CMP-LST-022: `filter_state == FILTER_APPLIED`."""
        return self.filter_state == FILTER_APPLIED

    def filtering_enabled(self) -> Bool:
        """CMP-LST-022."""
        return self._filtering_enabled

    def index(self) -> Int:
        return self.paginator.page * self.paginator.per_page + self._cursor

    def cursor(self) -> Int:
        return self._cursor

    def selected_item(self) -> Optional[ListItem]:
        var i = self.index()
        var items = self.visible_items()
        if i < 0 or i >= len(items):
            return None
        return Optional[ListItem](items[i].copy())

    def set_show_title(mut self, v: Bool) raises:
        self._show_title = v
        self._update_pagination()

    def set_show_filter(mut self, v: Bool) raises:
        self._show_filter = v
        self._update_pagination()

    def set_show_status_bar(mut self, v: Bool) raises:
        self._show_status_bar = v
        self._update_pagination()

    def set_show_pagination(mut self, v: Bool) raises:
        self._show_pagination = v
        self._update_pagination()

    def set_show_help(mut self, v: Bool) raises:
        self._show_help = v
        self._update_pagination()

    def set_filtering_enabled(mut self, v: Bool) raises:
        self._filtering_enabled = v
        self._update_pagination()

    def disable_quit_keybindings(mut self):
        """CMP-LST-006."""
        self._disable_quit = True
        self.keys.quit.set_enabled(False)
        self.keys.force_quit.set_enabled(False)

    def set_status_message(mut self, msg: String):
        """CMP-LST-028 (the timeout timer is the glue's job)."""
        self.status_message = msg

    def hide_status_message(mut self):
        self.status_message = String()

    def new_status_message(mut self, msg: String) -> ListCmd:
        """CMP-LST-028: set the message and ask for the timeout message."""
        self.status_message = msg
        var c = ListCmd()
        c.status_timeout_ns = STATUS_MESSAGE_LIFETIME_NS
        return c^

    # -- spinner (CMP-LST-029) --------------------------------------------------------

    def set_spinner(mut self, var s: SpinnerDef):
        self.spinner.spinner = s^

    def show_spinner(self) -> Bool:
        return self._show_spinner

    def start_spinner(mut self) -> ListCmd:
        """Shows the spinner and returns its first tick command."""
        self._show_spinner = True
        var t = self.spinner.tick()
        var c = ListCmd()
        c.spinner_tick = True
        c.spinner_delay_ns = 0
        c.spinner_id = t.id
        c.spinner_tag = t.tag
        return c^

    def stop_spinner(mut self):
        self._show_spinner = False

    def toggle_spinner(mut self) -> ListCmd:
        if not self._show_spinner:
            return self.start_spinner()
        self.stop_spinner()
        return ListCmd()

    def set_items(mut self, var items: List[ListItem]) raises:
        """CMP-LST-013."""
        self.items = items^
        if self.filter_state != UNFILTERED:
            self._run_filter()
        self._update_pagination()
        self._update_keybindings()

    def set_item(mut self, index: Int, var item: ListItem) raises:
        """CMP-LST-014."""
        self.items[index] = item^
        if self.filter_state != UNFILTERED:
            self._run_filter()
        self._update_pagination()

    def insert_item(mut self, index: Int, var item: ListItem) raises:
        var i = index
        if i < 0:
            i = 0
        var out = List[ListItem]()
        if i >= len(self.items):
            for it in self.items:
                out.append(it.copy())
            out.append(item^)
        else:
            for k in range(len(self.items)):
                if k == i:
                    out.append(item.copy())
                out.append(self.items[k].copy())
        self.items = out^
        if self.filter_state != UNFILTERED:
            self._run_filter()
        self._update_pagination()
        self._update_keybindings()

    def remove_item(mut self, index: Int) raises:
        """CMP-LST-014/015: a no-op past the end; while filtered the same
        index is also removed from the matches (upstream quirk, kept)."""
        if index < 0 or index >= len(self.items):
            return
        var out = List[ListItem]()
        for k in range(len(self.items)):
            if k != index:
                out.append(self.items[k].copy())
        self.items = out^
        if self.filter_state != UNFILTERED:
            var fi = List[Int]()
            var fm = List[List[Int]]()
            for k in range(len(self._filtered_index)):
                if k != index:
                    fi.append(self._filtered_index[k])
                    fm.append(self._filtered_matches[k].copy())
            self._filtered_index = fi^
            self._filtered_matches = fm^
            if len(self._filtered_index) == 0:
                self._reset_filtering()
        self._update_pagination()

    def enabled_key_names(self) -> List[String]:
        """The enabled `KeyMap` bindings in field order (test helper)."""
        var out = List[String]()
        if self.keys.cursor_up.enabled():
            out.append("CursorUp")
        if self.keys.cursor_down.enabled():
            out.append("CursorDown")
        if self.keys.next_page.enabled():
            out.append("NextPage")
        if self.keys.prev_page.enabled():
            out.append("PrevPage")
        if self.keys.go_to_start.enabled():
            out.append("GoToStart")
        if self.keys.go_to_end.enabled():
            out.append("GoToEnd")
        if self.keys.filter.enabled():
            out.append("Filter")
        if self.keys.clear_filter.enabled():
            out.append("ClearFilter")
        if self.keys.cancel_while_filtering.enabled():
            out.append("CancelWhileFiltering")
        if self.keys.accept_while_filtering.enabled():
            out.append("AcceptWhileFiltering")
        if self.keys.show_full_help.enabled():
            out.append("ShowFullHelp")
        if self.keys.close_full_help.enabled():
            out.append("CloseFullHelp")
        if self.keys.quit.enabled():
            out.append("Quit")
        if self.keys.force_quit.enabled():
            out.append("ForceQuit")
        return out^

    def set_status_bar_item_name(mut self, singular: String, plural: String):
        self._item_singular = singular
        self._item_plural = plural

    def set_size(mut self, w: Int, h: Int) raises:
        """CMP-LST-030 (filter input width is part of the filtering slice)."""
        self._width = w
        self._height = h
        self.help.set_width(w)
        var prompt_w = cell_width(
            self.styles.title.copy().render(self.filter_input.prompt)
        )
        self.filter_input.set_width(w - prompt_w - SPINNER_WIDTH)
        self._update_pagination()
        self._update_keybindings()

    def set_delegate(mut self, var d: DefaultDelegate) raises:
        self.delegate = d^
        self._update_pagination()

    def select(mut self, index: Int):
        """CMP-LST-011: no bounds check."""
        self.paginator.page = index // self.paginator.per_page
        self._cursor = index % self.paginator.per_page

    # -- navigation (CMP-LST-009..011) ----------------------------------------------

    def _max_cursor_index(self) -> Int:
        var n = self.paginator.items_on_page(self._visible_count()) - 1
        return n if n > 0 else 0

    def go_to_start(mut self):
        self.paginator.page = 0
        self._cursor = 0

    def go_to_end(mut self):
        var p = self.paginator.total_pages - 1
        self.paginator.page = p if p > 0 else 0
        self._cursor = self._max_cursor_index()

    def cursor_up(mut self):
        self._cursor -= 1
        if self._cursor < 0 and self.paginator.on_first_page():
            if self.infinite_scrolling:
                self.go_to_end()
                return
            self._cursor = 0
            return
        if self._cursor >= 0:
            return
        self.paginator.prev_page_()
        self._cursor = self._max_cursor_index()

    def cursor_down(mut self):
        var max_idx = self._max_cursor_index()
        self._cursor += 1
        if self._cursor <= max_idx:
            return
        if not self.paginator.on_last_page():
            self.paginator.next_page_()
            self._cursor = 0
            return
        self._cursor = max_idx if max_idx > 0 else 0
        if self.infinite_scrolling:
            self.go_to_start()

    def prev_page(mut self):
        self.paginator.prev_page_()
        self._cursor = _clamp(self._cursor, 0, self._max_cursor_index())

    def next_page(mut self):
        self.paginator.next_page_()
        self._cursor = _clamp(self._cursor, 0, self._max_cursor_index())

    # -- layout (CMP-LST-007) --------------------------------------------------------

    def _update_pagination(mut self) raises:
        var idx = self.index()
        var avail = self._height
        if self._show_title or (self._show_filter and self._filtering_enabled):
            avail -= cell_height(self._title_view())
        if self._show_status_bar:
            avail -= cell_height(self._status_view())
        if self._show_pagination:
            avail -= cell_height(self._pagination_view())
        if self._show_help:
            avail -= cell_height(self._help_view())
        var per = avail // (self.delegate.height() + self.delegate.spacing())
        self.paginator.per_page = per if per > 1 else 1
        var pages = self._visible_count()
        _ = self.paginator.set_total_pages(pages if pages >= 1 else 1)
        if pages < 1:
            self.paginator.total_pages = 1
        self.paginator.page = idx // self.paginator.per_page
        self._cursor = idx % self.paginator.per_page
        if self.paginator.page >= self.paginator.total_pages - 1:
            var p = self.paginator.total_pages - 1
            self.paginator.page = p if p > 0 else 0

    # -- keybindings and help (CMP-LST-005, 032, 033) ------------------------------------

    def short_help(self) -> List[Binding]:
        return self._short_help()

    def full_help(self) -> List[List[Binding]]:
        return self._full_help()

    def _short_help(self) -> List[Binding]:
        var out = List[Binding]()
        out.append(self.keys.cursor_up.copy())
        out.append(self.keys.cursor_down.copy())
        if self.filter_state != FILTERING:  # CMP-LST-032: delegate short help
            for kb in self.delegate.short_help():
                out.append(kb.copy())
        out.append(self.keys.filter.copy())
        out.append(self.keys.clear_filter.copy())
        out.append(self.keys.accept_while_filtering.copy())
        out.append(self.keys.cancel_while_filtering.copy())
        if self.filter_state != FILTERING:
            for kb in self.additional_short_help:
                out.append(kb.copy())
        out.append(self.keys.quit.copy())
        out.append(self.keys.show_full_help.copy())
        return out^

    def _full_help(self) -> List[List[Binding]]:
        var g1 = List[Binding]()
        g1.append(self.keys.cursor_up.copy())
        g1.append(self.keys.cursor_down.copy())
        g1.append(self.keys.next_page.copy())
        g1.append(self.keys.prev_page.copy())
        g1.append(self.keys.go_to_start.copy())
        g1.append(self.keys.go_to_end.copy())
        var g2 = List[Binding]()
        g2.append(self.keys.filter.copy())
        g2.append(self.keys.clear_filter.copy())
        g2.append(self.keys.accept_while_filtering.copy())
        g2.append(self.keys.cancel_while_filtering.copy())
        if self.filter_state != FILTERING:
            for kb in self.additional_full_help:
                g2.append(kb.copy())
        var g3 = List[Binding]()
        g3.append(self.keys.quit.copy())
        g3.append(self.keys.close_full_help.copy())
        var out = List[List[Binding]]()
        out.append(g1^)
        if self.filter_state != FILTERING:  # CMP-LST-033: delegate groups
            for grp in self.delegate.full_help():
                out.append(grp.copy())
        out.append(g2^)
        out.append(g3^)
        return out^

    def _update_keybindings(mut self):
        """CMP-LST-004, 005."""
        if self.filter_state == FILTERING:
            self.keys.cursor_up.set_enabled(False)
            self.keys.cursor_down.set_enabled(False)
            self.keys.next_page.set_enabled(False)
            self.keys.prev_page.set_enabled(False)
            self.keys.go_to_start.set_enabled(False)
            self.keys.go_to_end.set_enabled(False)
            self.keys.filter.set_enabled(False)
            self.keys.clear_filter.set_enabled(False)
            self.keys.cancel_while_filtering.set_enabled(True)
            self.keys.accept_while_filtering.set_enabled(
                self.filter_input.value() != ""
            )
            self.keys.quit.set_enabled(False)
            self.keys.show_full_help.set_enabled(False)
            self.keys.close_full_help.set_enabled(False)
            return
        var has_items = len(self.items) != 0
        self.keys.cursor_up.set_enabled(has_items)
        self.keys.cursor_down.set_enabled(has_items)
        var has_pages = self.paginator.total_pages > 1
        self.keys.next_page.set_enabled(has_pages)
        self.keys.prev_page.set_enabled(has_pages)
        self.keys.go_to_start.set_enabled(has_items)
        self.keys.go_to_end.set_enabled(has_items)
        self.keys.filter.set_enabled(self._filtering_enabled and has_items)
        self.keys.clear_filter.set_enabled(self.filter_state == FILTER_APPLIED)
        self.keys.cancel_while_filtering.set_enabled(False)
        self.keys.accept_while_filtering.set_enabled(False)
        self.keys.quit.set_enabled(not self._disable_quit)
        if self.help.show_all:
            self.keys.show_full_help.set_enabled(True)
            self.keys.close_full_help.set_enabled(True)
        else:
            var n = 0
            for g in self._full_help():
                for kb in g:
                    if kb.enabled():
                        n += 1
            self.keys.show_full_help.set_enabled(n > 1)
            self.keys.close_full_help.set_enabled(n > 1)

    # -- input (CMP-LST-024, browsing) ----------------------------------------------------

    def _filter_all(mut self):
        """`itemsAsFilterItems`: every item, index left at zero (upstream)."""
        self._filtered_index = List[Int]()
        self._filtered_matches = List[List[Int]]()
        for i in range(len(self.items)):
            self._filtered_index.append(i)
            self._filtered_matches.append(List[Int]())
        self._has_filtered = True

    def _run_filter(mut self):
        """CMP-LST-018: the filter command, executed synchronously."""
        if self.filter_input.value() == "" or self.filter_state == UNFILTERED:
            self._filter_all()
            return
        var targets = List[String]()
        for it in self.items:
            targets.append(it.filter_value())
        var found = fuzzy_find(self.filter_input.value(), targets)
        if self.filter_kind == FILTER_UNSORTED:
            found = fuzzy_find_no_sort(self.filter_input.value(), targets)
        self._filtered_index = List[Int]()
        self._filtered_matches = List[List[Int]]()
        for m in found:
            self._filtered_index.append(m.index)
            self._filtered_matches.append(m.matched_indexes.copy())
        self._has_filtered = True

    def _reset_filtering(mut self) raises:
        """CMP-LST-021."""
        if self.filter_state == UNFILTERED:
            return
        self.filter_state = UNFILTERED
        self.filter_input.reset()
        self._filtered_index = List[Int]()
        self._filtered_matches = List[List[Int]]()
        self._has_filtered = False
        self._update_pagination()
        self._update_keybindings()

    def reset_filter(mut self) raises:
        self._reset_filtering()

    def set_filter_text(mut self, s: String) raises:
        """CMP-LST-020."""
        self.filter_state = FILTERING
        self.filter_input.set_value(s)
        self._run_filter()
        self.filter_state = FILTER_APPLIED
        self.go_to_start()
        self.filter_input.cursor_end()
        self._update_pagination()
        self._update_keybindings()

    def update_key(mut self, key: String, text: String = "") raises -> Bool:
        """Browsing and filtering keys; returns True when the quit key was
        pressed while browsing."""
        if self.filter_state == FILTERING:
            self._handle_filtering(key, text)
            return False
        if self.keys.clear_filter.matches(key):
            self._reset_filtering()
        elif self.keys.quit.matches(key):
            return True
        elif self.keys.cursor_up.matches(key):
            self.cursor_up()
        elif self.keys.cursor_down.matches(key):
            self.cursor_down()
        elif self.keys.prev_page.matches(key):
            self.paginator.prev_page_()
        elif self.keys.next_page.matches(key):
            self.paginator.next_page_()
        elif self.keys.go_to_start.matches(key):
            self.go_to_start()
        elif self.keys.go_to_end.matches(key):
            self.go_to_end()
        elif self.keys.filter.matches(key):
            self.hide_status_message()
            if self.filter_input.value() == "":
                self._filter_all()
            self.go_to_start()
            self.filter_state = FILTERING
            self.filter_input.cursor_end()
            _ = self.filter_input.focus()
            self._update_keybindings()
        elif self.keys.show_full_help.matches(key) or self.keys.close_full_help.matches(
            key
        ):
            self.help.show_all = not self.help.show_all
            self._update_pagination()
        self._cursor = _clamp(self._cursor, 0, self._max_cursor_index())
        return False

    def update(mut self, msg: ListMsg) raises -> ListCmd:
        """CMP-LST-023, 025: upstream `Model.Update` in upstream order:
        ForceQuit, `FilterMatchesMsg`, spinner tick (its cmd kept only while
        the spinner is shown), status-message timeout, then filtering or
        browsing. While browsing every message reaches the delegate."""
        var cmd = ListCmd()
        if msg.kind == MSG_KEY and self.keys.force_quit.matches(msg.key):
            cmd.quit = True
            return cmd^
        if msg.kind == MSG_FILTER_MATCHES:
            self._filtered_index = msg.match_index.copy()
            self._filtered_matches = msg.match_runes.copy()
            self._has_filtered = True
            return cmd^
        if msg.kind == MSG_SPINNER_TICK:
            var t = SpinnerTickMsg(msg.tick_time_ns, msg.tick_id, msg.tick_tag)
            var nxt = self.spinner.update_tick(t)
            if nxt and self._show_spinner:
                cmd.spinner_tick = True
                cmd.spinner_delay_ns = nxt.value().delay_ns
                cmd.spinner_id = nxt.value().id
                cmd.spinner_tag = nxt.value().tag
        elif msg.kind == MSG_STATUS_TIMEOUT:
            self.hide_status_message()
        if self.filter_state == FILTERING:
            if msg.kind == MSG_KEY:
                self._handle_filtering(msg.key, msg.text)
            return cmd^
        # Browsing.
        if msg.kind == MSG_KEY:
            var was_filter = self.keys.filter.matches(msg.key)
            if self.update_key(msg.key, msg.text):
                cmd.quit = True
                return cmd^
            if was_filter and self.filter_state == FILTERING:
                cmd.blink = True
        var r = self.delegate.update(msg, self.index())
        self._apply_delegate_result(r, cmd)
        self._cursor = _clamp(self._cursor, 0, self._max_cursor_index())
        return cmd^

    def _apply_delegate_result(mut self, r: DelegateResult, mut cmd: ListCmd) raises:
        """CMP-LST-045: apply what the delegate asked for, in the order a
        callback would (set, select, remove, status)."""
        if r.set_index >= 0 and r.set_index < len(self.items):
            self.set_item(r.set_index, r.set_item.copy())
        if r.select_index >= 0:
            self.select(r.select_index)
        if r.remove_index >= 0:
            self.remove_item(r.remove_index)
        if r.has_status:
            var c = self.new_status_message(r.status_message)
            cmd.status_timeout_ns = c.status_timeout_ns
        if r.cmd_tag != 0:
            cmd.delegate_tag = r.cmd_tag

    def _handle_filtering(mut self, key: String, text: String) raises:
        """CMP-LST-026, 027."""
        if self.keys.cancel_while_filtering.matches(key):
            self._reset_filtering()
            self.keys.filter.set_enabled(True)
            self.keys.clear_filter.set_enabled(False)
        elif self.keys.accept_while_filtering.matches(key):
            if len(self.items) > 0:
                if self._visible_count() == 0:
                    self._reset_filtering()
                else:
                    self.filter_input.blur()
                    self.filter_state = FILTER_APPLIED
                    self._update_keybindings()
                    if self.filter_input.value() == "":
                        self._reset_filtering()
        var before = self.filter_input.value()
        self.filter_input.update_key(key, text)
        var changed = self.filter_input.value() != before
        if changed:
            self.keys.accept_while_filtering.set_enabled(
                self.filter_input.value() != ""
            )
        self._update_pagination()
        if changed:
            # Upstream delivers the filter result as a later `FilterMatchesMsg`,
            # which replaces the matches without updating the pagination, so
            # the page count lags one keystroke behind (CMP-LST-019).
            self._run_filter()

    # -- views (CMP-LST-034..039) -----------------------------------------------------------

    def _title_view(mut self) raises -> String:
        var view = String()
        var bar = self.styles.title_bar.copy()
        # Space for the spinner is reserved even when it is hidden.
        var spinner_view = self.spinner.view()
        var spinner_width = cell_width(spinner_view)
        var on_left = bar.get_padding_left() >= spinner_width + 1 and self._show_spinner
        if self._show_filter and self.filter_state == FILTERING:
            view += self.filter_input.view()
        elif self._show_title:
            if on_left:
                view += spinner_view + " "
                bar = bar.padding_left(bar.get_padding_left() - spinner_width - 1)
            view += self.styles.title.copy().render(self.title)
            if self.filter_state != FILTERING:
                view += "  " + self.status_message
                view = truncate(view, self._width - spinner_width, ELLIPSIS)
        if self._show_spinner and not on_left:
            var avail = self._width - cell_width(
                self.styles.title_bar.copy().render(view)
            )
            if avail > spinner_width:
                view += String(" ") * (avail - spinner_width)
                view += spinner_view
        if view.byte_length() > 0:
            return bar.render(view)
        return view

    def _status_view(self) raises -> String:
        """CMP-LST-036."""
        var total = len(self.items)
        var visible = self._visible_count()
        var name = self._item_plural if visible != 1 else self._item_singular
        var display = String(visible) + " " + name
        var status = String()
        if self.filter_state == FILTERING:
            if visible == 0:
                status = self.styles.status_empty.copy().render("Nothing matched")
            else:
                status = display
        elif total == 0:
            status = self.styles.status_empty.copy().render("No " + self._item_plural)
        else:
            if self.filter_state == FILTER_APPLIED:
                var f = String(self.filter_input.value().strip())
                f = truncate(f, 10, "…")
                status += "“" + f + "” "
            status += display
        var num_filtered = total - visible
        if num_filtered > 0:
            status += self.styles.divider_dot.copy().render()
            status += self.styles.status_bar_filter_count.copy().render(
                String(num_filtered) + " filtered"
            )
        return self.styles.status_bar.copy().render(status)

    def _pagination_view(self) raises -> String:
        if self.paginator.total_pages < 2:
            return String()
        var s = self.paginator.view()
        if cell_width(s) > self._width:
            var arabic = Paginator(self.paginator.per_page, self.paginator.total_pages)
            arabic.page = self.paginator.page
            arabic.type = ARABIC
            s = self.styles.arabic_pagination.copy().render(arabic.view())
        var style = self.styles.pagination.copy()
        if self.delegate.spacing() == 0:
            style = style.margin_top(1)
        return style.render(s)

    def _help_view(self) raises -> String:
        var text = self.help.view(self._short_help(), self._full_help())
        return self.styles.help.copy().render(text)

    def _render_item(self, index: Int, item: ListItem) raises -> String:
        if self._width <= 0:
            return String()
        var s = self.delegate.styles.copy()
        var textwidth = self._width - 2
        var title = truncate(item.title, textwidth, ELLIPSIS)
        var desc = String()
        if self.delegate.show_description:
            var lines = List[String]()
            var i = 0
            for line in item.description.split("\n"):
                if i >= self.delegate._height - 1:
                    break
                lines.append(truncate(String(line), textwidth, ELLIPSIS))
                i += 1
            desc = "\n".join(lines)
        var is_selected = index == self.index()
        var empty_filter = (
            self.filter_state == FILTERING and self.filter_input.value() == ""
        )
        var is_filtered = (
            self.filter_state == FILTERING or self.filter_state == FILTER_APPLIED
        )
        var matched = List[Int]()
        if is_filtered and index < len(self._filtered_index):
            matched = self.matches_for_item(index)
        if empty_filter:
            title = s.dimmed_title.copy().render(title)
            desc = s.dimmed_desc.copy().render(desc)
        elif is_selected and self.filter_state != FILTERING:
            if is_filtered:
                var unmatched = s.selected_title.copy().inline(True)
                var hit = unmatched.copy().inherit(s.filter_match)
                title = style_runes(title, matched, hit, unmatched)
            title = s.selected_title.copy().render(title)
            desc = s.selected_desc.copy().render(desc)
        else:
            if is_filtered:
                var unmatched = s.normal_title.copy().inline(True)
                var hit = unmatched.copy().inherit(s.filter_match)
                title = style_runes(title, matched, hit, unmatched)
            title = s.normal_title.copy().render(title)
            desc = s.normal_desc.copy().render(desc)
        if self.delegate.show_description:
            return title + "\n" + desc
        return title

    def _populated_view(self) raises -> String:
        var items = self.visible_items()
        if len(items) == 0:
            if self.filter_state == FILTERING:
                return String()
            return self.styles.no_items.copy().render("No " + self._item_plural + ".")
        var out = String()
        var b = self.paginator.slice_bounds(len(items))
        for i in range(b[0], b[1]):
            out += self._render_item(i, items[i])
            if i != b[1] - 1:
                for _ in range(self.delegate.spacing() + 1):
                    out += "\n"
        var on_page = self.paginator.items_on_page(len(items))
        if on_page < self.paginator.per_page:
            var n = (self.paginator.per_page - on_page) * (
                self.delegate.height() + self.delegate.spacing()
            )
            for _ in range(n):
                out += "\n"
        return out^

    def view(mut self) raises -> String:
        var sections = List[String]()
        var avail = self._height
        if self._show_title or (self._show_filter and self._filtering_enabled):
            var v = self._title_view()
            avail -= cell_height(v)
            sections.append(v)
        if self._show_status_bar:
            var v = self._status_view()
            avail -= cell_height(v)
            sections.append(v)
        var pagination = String()
        if self._show_pagination:
            pagination = self._pagination_view()
            avail -= cell_height(pagination)
        var help = String()
        if self._show_help:
            help = self._help_view()
            avail -= cell_height(help)
        sections.append(Style().height(avail).render(self._populated_view()))
        if self._show_pagination:
            sections.append(pagination)
        if self._show_help:
            sections.append(help)
        var out = String()
        for i in range(len(sections)):
            if i == 0:
                out = sections[0]
            else:
                out = join_vertical(LEFT, out, sections[i])
        return out^


def filter_state_string(state: Int) -> String:
    """`FilterState.String()` (CMP-LST-022)."""
    if state == UNFILTERED:
        return "unfiltered"
    if state == FILTERING:
        return "filtering"
    if state == FILTER_APPLIED:
        return "filter applied"
    return ""
