"""tui.huh.nav: form/group navigation state machine (FORM-017..049).

Pure data port of huh's Form/Group selectors. Commands become return codes
(`NAV_*`), hide funcs become the caller-maintained `hidden` flag (FORM-039:
set it right before navigating), and fields are reduced to their `skip` flag.
"""

from tui.huh.results import Results

comptime NAV_NONE = 0
comptime NAV_NEXT_GROUP = 1
comptime NAV_PREV_GROUP = 2

comptime STATE_NORMAL = 0
comptime STATE_COMPLETED = 1
comptime STATE_ABORTED = 2


struct NavGroup(Copyable, Movable):
    var skips: List[Bool]
    var hidden: Bool
    var has_error: Bool
    var index: Int
    var active: Bool
    var focused: Int  # field index last focused, -1 none
    var blur_count: Int
    var focus_count: Int
    var keys: List[String]  # field keys (FORM-013)
    var values: List[String]  # current field values (string stand-in)

    def __init__(out self, skips: List[Bool]):
        self.skips = skips.copy()
        self.hidden = False
        self.has_error = False
        self.index = 0
        self.active = False
        self.focused = -1
        self.blur_count = 0
        self.focus_count = 0
        self.keys = List[String]()
        self.values = List[String]()
        for _ in range(len(skips)):
            self.keys.append(String())
            self.values.append(String())

    def is_hidden(self) -> Bool:
        """FORM-038: no fields, or the hide flag."""
        return len(self.skips) == 0 or self.hidden

    def _blur(mut self):
        self.blur_count += 1
        self.focused = -1

    def _focus(mut self):
        self.focus_count += 1
        self.focused = self.index

    def next_field(mut self) -> Int:
        """FORM-042."""
        var n = len(self.skips)
        if n == 0:
            return NAV_NEXT_GROUP
        self._blur()
        if self.index == n - 1:
            return NAV_NEXT_GROUP
        self.index += 1
        while self.skips[self.index]:
            if self.index == n - 1:
                return NAV_NEXT_GROUP
            self.index += 1
        self._focus()
        return NAV_NONE

    def prev_field(mut self) -> Int:
        var n = len(self.skips)
        if n == 0:
            return NAV_PREV_GROUP
        self._blur()
        if self.index == 0:
            return NAV_PREV_GROUP
        self.index -= 1
        while self.skips[self.index]:
            if self.index == 0:
                return NAV_PREV_GROUP
            self.index -= 1
        self._focus()
        return NAV_NONE

    def init(mut self) -> Int:
        """FORM-041: step off a skippable selected field; focus if active."""
        var n = len(self.skips)
        if n == 0:
            return NAV_NONE
        if self.skips[self.index]:
            if self.index == n - 1:
                return self.prev_field()
            elif self.index == 0:
                return self.next_field()
            return NAV_NONE
        if self.active:
            self._focus()
        return NAV_NONE


struct Position(Copyable, Movable):
    var group: Int
    var field: Int
    var first_field: Int
    var last_field: Int
    var first_group: Int
    var last_group: Int

    def __init__(
        out self,
        group: Int,
        field: Int,
        first_field: Int,
        last_field: Int,
        first_group: Int,
        last_group: Int,
    ):
        self.group = group
        self.field = field
        self.first_field = first_field
        self.last_field = last_field
        self.first_group = first_group
        self.last_group = last_group

    def is_first(self) -> Bool:
        """FORM-046."""
        return self.field == self.first_field and self.group == self.first_group

    def is_last(self) -> Bool:
        return self.field == self.last_field and self.group == self.last_group


struct FormNav(Copyable, Movable):
    var groups: List[NavGroup]
    var index: Int
    var state: Int
    var quitting: Bool
    var aborted: Bool
    var results: Results

    def __init__(out self, var groups: List[NavGroup]):
        self.groups = groups^
        self.index = 0
        self.state = STATE_NORMAL
        self.quitting = False
        self.aborted = False
        self.results = Results()

    def init(mut self) -> Bool:
        """FORM-018/019. Returns True when a `nextGroup` must follow because
        the first group is hidden."""
        if len(self.groups) == 0:
            self.quitting = True
            self.state = STATE_COMPLETED
            return False
        self.groups[0].active = True
        for i in range(len(self.groups)):
            _ = self.groups[i].init()
        return self.groups[self.index].is_hidden()

    def _submit(mut self) -> Int:
        self.quitting = True
        self.state = STATE_COMPLETED
        return NAV_NONE

    def next_group(mut self) -> Int:
        """FORM-033..037."""
        if self.state != STATE_NORMAL or len(self.groups) == 0:
            return NAV_NONE
        if self.groups[self.index].has_error:
            return NAV_NONE
        var total = len(self.groups)
        if self.index == total - 1:
            return self._submit()
        var i = self.index + 1
        while i < total:
            if not self.groups[i].is_hidden():
                self.index = i
                break
            if i == total - 1:
                return self._submit()
            i += 1
        self.groups[self.index].active = True
        return self.groups[self.index].init()

    def prev_group(mut self) -> Int:
        if self.state != STATE_NORMAL or len(self.groups) == 0:
            return NAV_NONE
        if self.groups[self.index].has_error:
            return NAV_NONE
        var i = self.index - 1
        while i >= 0:
            if not self.groups[i].is_hidden():
                self.index = i
                break
            i -= 1
        self.groups[self.index].active = True
        return self.groups[self.index].init()

    def next_field(mut self) -> Int:
        """FORM-017: group action, then the form reacts to the result."""
        if self.state != STATE_NORMAL or len(self.groups) == 0:
            return NAV_NONE
        # FORM-013/014: nextField stores the focused field's value under its
        # key (the empty key included); moving backwards never stores.
        var gi = self.groups[self.index].index
        if len(self.groups[self.index].skips) > 0:
            self.results.set_string(
                self.groups[self.index].keys[gi], self.groups[self.index].values[gi]
            )
        var a = self.groups[self.index].next_field()
        if a == NAV_NEXT_GROUP:
            return self.next_group()
        return a

    def prev_field(mut self) -> Int:
        if self.state != STATE_NORMAL or len(self.groups) == 0:
            return NAV_NONE
        var a = self.groups[self.index].prev_field()
        if a == NAV_PREV_GROUP:
            return self.prev_group()
        return a

    def quit(mut self):
        """FORM-025: the Quit key."""
        if self.state != STATE_NORMAL or len(self.groups) == 0:
            return
        self.aborted = True
        self.quitting = True
        self.state = STATE_ABORTED

    def position(self, g: Int, f: Int) -> Position:
        """FORM-045."""
        var first_group = 0
        var last_group = len(self.groups) - 1
        for i in range(len(self.groups)):
            if not self.groups[i].is_hidden():
                break
            first_group += 1
        for i in range(len(self.groups) - 1, -1, -1):
            if not self.groups[i].is_hidden():
                break
            last_group -= 1
        ref grp = self.groups[g]
        var n = len(grp.skips)
        var first_field = 0
        for i in range(n):
            if not grp.skips[i] or n == 1:
                break
            first_field += 1
        var last_field = 0
        for i in range(n - 1, -1, -1):
            last_field = i
            if not grp.skips[i] or n == 1:
                break
        return Position(g, f, first_field, last_field, first_group, last_group)
