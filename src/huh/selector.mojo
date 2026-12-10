"""A helper for selecting items (huh/internal/selector). FORM-238."""


struct Selector[T: Copyable & Deinitable](Movable):
    var items: List[Self.T]
    var index: Int

    def __init__(out self):
        self.items = List[Self.T]()
        self.index = 0

    def __init__(out self, var items: List[Self.T]):
        self.items = items^
        self.index = 0

    def append(mut self, var item: Self.T):
        self.items.append(item^)

    def next(mut self):
        """Saturates on the last item."""
        if self.index < len(self.items) - 1:
            self.index += 1

    def prev(mut self):
        """Saturates on the first item."""
        if self.index > 0:
            self.index -= 1

    def on_first(self) -> Bool:
        return self.index == 0

    def on_last(self) -> Bool:
        return self.index == len(self.items) - 1

    def selected(self) -> Self.T:
        return self.items[self.index].copy()

    def empty(self) -> Bool:
        return len(self.items) == 0

    def total(self) -> Int:
        return len(self.items)

    def set_index(mut self, i: Int):
        """Out-of-range indices are ignored."""
        if i < 0 or i >= len(self.items):
            return
        self.index = i

    def get(self, i: Int) -> Self.T:
        return self.items[i].copy()

    def set(mut self, i: Int, var item: Self.T):
        self.items[i] = item^

    def range(self, f: def(Int, Self.T) thin -> Bool):
        """Visits items in order until `f` returns False."""
        for i in range(len(self.items)):
            if not f(i, self.items[i].copy()):
                break

    def reverse_range(self, f: def(Int, Self.T) thin -> Bool):
        """Visits items in reverse until `f` returns False."""
        var i = len(self.items) - 1
        while i >= 0:
            if not f(i, self.items[i].copy()):
                break
            i -= 1
