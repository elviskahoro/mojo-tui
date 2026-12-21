"""tui.huh.multiselect: MultiSelect state (FORM-129..137) and Confirm state
(FORM-147..149). Pure state; rendering/accessors come later.

FORM-133 (decision D6): the limit check uses the option being toggled, not
upstream's `options[cursor]` index bug.
"""

comptime MS_NONE = 0
comptime MS_NEXT_FIELD = 1
comptime MS_PREV_FIELD = 2


struct MultiSelectState(Copyable, Movable):
    var keys: List[String]
    var on: List[Bool]
    var filtered: List[Int]
    var cursor: Int
    var limit: Int
    var filtering: Bool
    var filter: String
    var err: Bool
    var min_selected: Int  # validator as data: fail below this many
    var offset: Int  # viewport y offset (FORM-131/143)
    var height: Int  # option rows in the viewport; 0 = all
    var ordered: Bool  # FORM-241: values() follows selection order
    var order: List[Int]  # toggle-on sequence, maintained when ordered

    def __init__(out self, keys: List[String], preselected: List[Bool]):
        """FORM-130: cursor starts on the first selected option."""
        self.keys = keys.copy()
        self.on = List[Bool]()
        self.filtered = List[Int]()
        self.cursor = 0
        var first = -1
        for i in range(len(keys)):
            var s = i < len(preselected) and preselected[i]
            self.on.append(s)
            self.filtered.append(i)
            if s and first < 0:
                first = i
        if first >= 0:
            self.cursor = first
        self.limit = 0
        self.filtering = False
        self.filter = String()
        self.err = False
        self.min_selected = 0
        self.offset = 0
        self.height = 0
        self.ordered = False
        self.order = List[Int]()
        for i in range(len(self.on)):
            if self.on[i]:
                self.order.append(i)

    def count(self) -> Int:
        var n = 0
        for s in self.on:
            if s:
                n += 1
        return n

    def values(self) -> List[Int]:
        """FORM-136: selected indexes in option order. FORM-241: when
        `ordered`, in the order the options were toggled on instead."""
        var o = List[Int]()
        if self.ordered:
            for i in self.order:
                if i < len(self.on) and self.on[i] and i not in o:
                    o.append(i)
            # Anything on but missing from the sequence (set externally)
            # keeps option order at the tail.
            for i in range(len(self.on)):
                if self.on[i] and i not in o:
                    o.append(i)
            return o^
        for i in range(len(self.on)):
            if self.on[i]:
                o.append(i)
        return o^

    def _order_set(mut self, idx: Int, on: Bool):
        var hit = -1
        for j in range(len(self.order)):
            if self.order[j] == idx:
                hit = j
        if on and hit < 0:
            self.order.append(idx)
        elif not on and hit >= 0:
            var kept = List[Int]()
            for j in range(len(self.order)):
                if j != hit:
                    kept.append(self.order[j])
            self.order = kept^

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

    def _ensure_visible(mut self):
        if self.height <= 0 or self.cursor >= len(self.filtered):
            return
        var start = self._line_start(self.cursor)
        var rows = self._opt_lines(self.cursor)
        if start < self.offset:
            self.offset = start
        elif start + rows > self.offset + self.height:
            self.offset = start + rows - self.height

    def up(mut self, key: String = ""):
        """FORM-131: clamps; k is typed while filtering."""
        if self.filtering and key == "k":
            return
        self.cursor = max(self.cursor - 1, 0)
        self._ensure_visible()

    def down(mut self, key: String = ""):
        if self.filtering and key == "j":
            return
        self.cursor = min(self.cursor + 1, len(self.filtered) - 1)
        self._ensure_visible()

    def goto_top(mut self):
        if self.filtering:
            return
        self.cursor = 0
        self.offset = 0

    def goto_bottom(mut self):
        if self.filtering:
            return
        self.cursor = max(len(self.filtered) - 1, 0)
        self._ensure_visible()

    def half_page_up(mut self):
        self.cursor = max(self.cursor - self.height // 2, 0)
        self._ensure_visible()

    def half_page_down(mut self):
        self.cursor = min(self.cursor + self.height // 2, len(self.filtered) - 1)
        self._ensure_visible()

    def toggle(mut self):
        """FORM-132/133/134: not while filtering; limit refuses turning on."""
        if self.filtering or self.cursor >= len(self.filtered):
            return
        var idx = self.filtered[self.cursor]
        var turning_on = not self.on[idx]
        if turning_on and self.limit > 0 and self.count() >= self.limit:
            return
        var key = self.keys[idx]
        for i in range(len(self.keys)):
            if self.keys[i] == key:
                self.on[i] = turning_on
                self._order_set(i, turning_on)
        self._validate()

    def select_all_or_none(mut self):
        """FORM-135: only without a limit; any unselected filtered -> all on."""
        if self.limit > 0:
            return
        var any_off = False
        for i in self.filtered:
            if not self.on[i]:
                any_off = True
        var filt = self.filtered.copy()
        for i in filt:
            self.on[i] = any_off
            self._order_set(i, any_off)
        self._validate()

    def _validate(mut self):
        self.err = self.count() < self.min_selected

    def next(mut self) -> Int:
        """FORM-137."""
        self._validate()
        if self.err:
            return MS_NONE
        return MS_NEXT_FIELD

    def prev(mut self) -> Int:
        self._validate()
        if self.err:
            return MS_NONE
        return MS_PREV_FIELD

    def set_filter_text(mut self, text: String):
        self.filter = text
        self.filtered = List[Int]()
        var needle = text.lower()
        for i in range(len(self.keys)):
            if text.byte_length() == 0 or needle in self.keys[i].lower():
                self.filtered.append(i)
        self.cursor = min(self.cursor, max(len(self.filtered) - 1, 0))


struct ConfirmState(Copyable, Movable):
    var value: Bool
    var affirmative: String
    var negative: String
    var err: Bool
    var reject_value: Int  # validator as data: -1 none, 0 rejects false, 1 true

    def __init__(out self):
        """FORM-147."""
        self.value = False
        self.affirmative = "Yes"
        self.negative = "No"
        self.err = False
        self.reject_value = -1

    def string(self) -> String:
        """FORM-153: the affirmative or negative label for the value."""
        return self.affirmative if self.value else self.negative

    def toggle(mut self):
        """FORM-148: no-op with an empty negative label."""
        if self.negative.byte_length() == 0:
            return
        self.value = not self.value

    def accept(mut self) -> Int:
        """FORM-149: sets true, emits NextField; no validation at key time."""
        self.value = True
        return MS_NEXT_FIELD

    def reject(mut self) -> Int:
        self.value = False
        return MS_NEXT_FIELD

    def blur(mut self):
        """Validation runs on blur."""
        var v = 1 if self.value else 0
        self.err = self.reject_value == v
