"""tui.huh.layout: form layouts (FORM-007, 011, 028, 030, 200, 201).

Default, Columns(n), Stack and Grid(rows, cols). A layout is a closed data
kind. `view` takes the per-group content strings plus the selected group's
header/footer, so it needs no group objects.
"""

from tui.style.layout import join_horizontal
from tui.style.style import LEFT

comptime LAYOUT_DEFAULT = 0
comptime LAYOUT_COLUMNS = 1
comptime LAYOUT_STACK = 2
comptime LAYOUT_GRID = 3


struct Layout(Copyable, Movable):
    var kind: Int
    var rows: Int
    var columns: Int

    def __init__(out self, kind: Int = LAYOUT_DEFAULT, rows: Int = 1, columns: Int = 1):
        """FORM-201: non-positive rows/columns are clamped to 1."""
        self.kind = kind
        self.rows = max(rows, 1)
        self.columns = max(columns, 1)

    @staticmethod
    def columns_of(n: Int) -> Layout:
        return Layout(LAYOUT_COLUMNS, 1, n)

    @staticmethod
    def stack() -> Layout:
        return Layout(LAYOUT_STACK)

    @staticmethod
    def grid(rows: Int, columns: Int) -> Layout:
        return Layout(LAYOUT_GRID, rows, columns)

    def group_width(self, w: Int) -> Int:
        """FORM-007/030."""
        if self.kind == LAYOUT_COLUMNS or self.kind == LAYOUT_GRID:
            return w // self.columns
        return w

    def visible_groups(self, index: Int, total: Int) -> List[Int]:
        """Group indexes shown with `index` selected (columns / grid page)."""
        var seg = self.columns
        if self.kind == LAYOUT_GRID:
            seg = self.rows * self.columns
        elif self.kind != LAYOUT_COLUMNS:
            var one = List[Int]()
            if total > 0:
                one.append(index)
            return one^
        var start = (index // seg) * seg
        var end = min(start + seg, total)
        var o = List[Int]()
        for i in range(start, end):
            o.append(i)
        return o^

    def view(
        self,
        contents: List[String],
        index: Int,
        header: String,
        footer: String,
    ) -> String:
        """FORM-200: Columns and Grid with nothing visible render ""."""
        var total = len(contents)
        if self.kind == LAYOUT_DEFAULT:
            return contents[index] if total > 0 else String()
        if self.kind == LAYOUT_STACK:
            var parts = List[String]()
            for c in contents:
                parts.append(c)
                parts.append(String())
            if footer.byte_length() > 0:
                parts.append(footer)
            return String("\n").join(parts)
        var vis = self.visible_groups(index, total)
        if len(vis) == 0:
            return String()
        if self.kind == LAYOUT_COLUMNS:
            var cols = List[String]()
            for i in vis:
                cols.append(contents[i])
            var parts = List[String]()
            parts.append(header)
            parts.append(_join_cols(cols))
            parts.append(footer)
            return String("\n").join(parts)
        # Grid
        var rows = List[String]()
        var r = 0
        while r * self.columns < len(vis):
            var cols = List[String]()
            var s = r * self.columns
            for k in range(s, min(s + self.columns, len(vis))):
                cols.append(contents[vis[k]])
            rows.append(_join_cols(cols))
            rows.append(String())
            r += 1
        rows.append(footer)
        return String("\n").join(rows)


def _join_cols(cols: List[String]) -> String:
    """JoinHorizontal(Left, cols...) folded pairwise (no variadic list calls)."""
    if len(cols) == 0:
        return String()
    var acc = cols[0]
    for i in range(1, len(cols)):
        var b = cols[i]
        acc = join_horizontal(LEFT, acc, b)
    return acc
