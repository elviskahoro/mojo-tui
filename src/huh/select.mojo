"""tui.huh.select: Select field state machine (FORM-102..112).

Pure state: options are keys (values are indexes), single-line rows, the
viewport is reduced to a y offset over `len(keys)` lines. Rendering and the
accessor are layered on later. The validator is a reject list (data).
"""

comptime SEL_NONE = 0
comptime SEL_NEXT_FIELD = 1
comptime SEL_PREV_FIELD = 2


struct SelectState(Copyable, Movable):
    var keys: List[String]
    var filtered: List[Int]  # indexes into keys
    var selected: Int  # cursor within `filtered`
    var offset: Int  # viewport y offset
    var height: Int  # viewport height
    var filtering: Bool
    var filter: String
    var value: Int  # index into keys, -1 none
    var err: Bool
    var reject: List[Int]  # key indexes failing validation

    def __init__(out self, keys: List[String], preselect: Int = -1):
        """FORM-103/104: preselect cursor, then write the hovered value."""
        self.keys = keys.copy()
        self.filtered = List[Int]()
        for i in range(len(keys)):
            self.filtered.append(i)
        self.selected = 0
        if preselect >= 0 and preselect < len(keys):
            self.selected = preselect
        self.offset = 0
        self.height = len(keys)
        self.filtering = False
        self.filter = String()
        self.value = -1
        self.err = False
        self.reject = List[Int]()
        self._update_value()
        self._ensure_visible()

    def _opt_lines(self, i: Int) -> Int:
        """Lines the i-th filtered option takes."""
        return self.keys[self.filtered[i]].count("\n") + 1

    def _line_start(self, i: Int) -> Int:
        var n = 0
        for j in range(i):
            n += self._opt_lines(j)
        return n

    def _total_lines(self) -> Int:
        return self._line_start(len(self.filtered))

    def hovered(self) -> Optional[Int]:
        """FORM-123: the key index under the cursor, or None when no option
        is visible (an empty or fully filtered list)."""
        if self.selected < 0 or self.selected >= len(self.filtered):
            return None
        return self.filtered[self.selected]

    def _update_value(mut self):
        if self.selected >= 0 and self.selected < len(self.filtered):
            self.value = self.filtered[self.selected]

    def _ensure_visible(mut self):
        """FORM-116: scroll the minimum needed to keep the cursor's line
        range visible (options may span several lines)."""
        if self.selected < 0 or self.selected >= len(self.filtered):
            return
        var start = self._line_start(self.selected)
        var rows = self._opt_lines(self.selected)
        if start < self.offset:
            self.offset = start
        elif start + rows > self.offset + self.height:
            self.offset = start + rows - self.height

    def _max_offset(self) -> Int:
        var m = self._total_lines() - self.height
        if m < 0:
            return 0
        return m

    def up(mut self, key: String = ""):
        """Up/Left (FORM-105/106): wraps to the bottom."""
        if self.filtering and (key == "k" or key == "h"):
            return
        self.selected -= 1
        if self.selected < 0:
            self.selected = len(self.filtered) - 1
            self.offset = self._max_offset()
        else:
            self._ensure_visible()
        self._update_value()

    def down(mut self, key: String = ""):
        if self.filtering and (key == "j" or key == "l"):
            return
        self.selected += 1
        if self.selected > len(self.filtered) - 1:
            self.selected = 0
            self.offset = 0
        else:
            self._ensure_visible()
        self._update_value()

    def goto_top(mut self):
        """FORM-107: no-op while filtering; writes the value."""
        if self.filtering:
            return
        self.selected = 0
        self.offset = 0
        self._update_value()

    def goto_bottom(mut self):
        """FORM-107: moves the cursor but upstream does NOT write the value."""
        if self.filtering:
            return
        self.selected = len(self.filtered) - 1
        self.offset = self._max_offset()

    def half_page_up(mut self):
        """FORM-108: clamped, never wraps."""
        self.selected = max(self.selected - self.height // 2, 0)
        self._ensure_visible()
        self._update_value()

    def half_page_down(mut self):
        self.selected = min(self.selected + self.height // 2, len(self.filtered) - 1)
        self._ensure_visible()
        self._update_value()

    def _validate(mut self):
        self.err = False
        for r in self.reject:
            if r == self.value:
                self.err = True

    def next(mut self) -> Int:
        """FORM-109: leave filtering, write, validate."""
        if self.selected >= len(self.filtered):
            return SEL_NONE
        self.filtering = False
        self._update_value()
        self._validate()
        if self.err:
            return SEL_NONE
        return SEL_NEXT_FIELD

    def prev(mut self) -> Int:
        if self.selected >= len(self.filtered):
            return SEL_NONE
        self._update_value()
        self._validate()
        if self.err:
            return SEL_NONE
        return SEL_PREV_FIELD

    def start_filter(mut self):
        """FORM-110: `/`."""
        self.filtering = True

    def set_filter_text(mut self, text: String):
        """FORM-111/112: case-insensitive substring; cursor resets to 0 and
        the viewport to the top when the text changed and matches exist."""
        var before = self.filter
        self.filter = text
        self.filtered = List[Int]()
        if text.byte_length() == 0:
            for i in range(len(self.keys)):
                self.filtered.append(i)
        else:
            var needle = text.lower()
            for i in range(len(self.keys)):
                if needle in self.keys[i].lower():
                    self.filtered.append(i)
        if len(self.filtered) == 0:
            return
        if text != before:
            self.selected = 0
            self.offset = 0
        else:
            self.selected = min(self.selected, len(self.filtered) - 1)
        self._ensure_visible()

    def set_filter(mut self):
        """esc while filtering: with no matches clear the text and restore."""
        if len(self.filtered) == 0:
            self.filter = String()
            self.filtered = List[Int]()
            for i in range(len(self.keys)):
                self.filtered.append(i)
        self.filtering = False

    def clear_filter(mut self):
        self.filter = String()
        self.filtered = List[Int]()
        for i in range(len(self.keys)):
            self.filtered.append(i)
        self.filtering = False

    def set_value(mut self, v: String) -> Bool:
        """FORM-127: choose by equality; the first matching option wins."""
        for i in range(len(self.filtered)):
            if self.keys[self.filtered[i]] == v:
                self.selected = i
                self._update_value()
                self._ensure_visible()
                return True
        return False

    def set_options(mut self, keys: List[String], preselect: Int = -1):
        """FORM-070/071: apply a dynamically computed option list: clear the
        filter, preselect (or keep the cursor), clamp it, reset the filtered
        list and write the hovered value."""
        self.keys = keys.copy()
        self.filter = String()
        self.filtering = False
        self.filtered = List[Int]()
        for i in range(len(keys)):
            self.filtered.append(i)
        if preselect >= 0 and preselect < len(keys):
            self.selected = preselect
        if self.selected > len(keys) - 1:
            self.selected = len(keys) - 1
        if self.selected < 0:
            self.selected = 0
        self.value = -1
        self.offset = 0
        self._update_value()
        self._ensure_visible()
