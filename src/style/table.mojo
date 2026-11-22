"""tui.style.table — styled tables (task W2.9).

Mojo port of `charm.land/lipgloss/v2` `table/` (`table.go`,
`resizing.go`, `rows.go`, `util.go`), pinned through lipgloss `a79c946`
(tui-landscape spec 01 §4.17). Upstream is read for behaviour only
(README rule): the port reproduces the goldens committed under
`tests/goldens/lipgloss` (D16).

Design notes (D2: Mojo has no storable closures):
- `StyleFunc` becomes `CellStyleFn`: a base style, an ordered
  first-match-wins branch list (row kind × column × value-contains), a
  post-branch extra style and per-column post styles. This covers every
  upstream shape — static padding, header/zebra colouring with a
  per-column alignment, fixed column widths, margin/padding combos and
  value-contains styling — as data. `StyleFunc(nil)` is
  `CellStyleFn.none_fn()` (base style only, STY-TBL-004).
- `Data`/`StringData`/`Filter` become one `TableData` value with a kind
  tag: `string` (Row/Rows append), `custom` (fixed columns, Row/Rows
  no-ops, STY-TBL-019) and `filter` (a `RowFilter` predicate
  materialised at construction, STY-TBL-021).
- STY-TBL-020 D6 deviation: upstream `StringData.At` panics on negative
  indices (recorded as `<panic>` in `table/data/string_data_at.json`);
  the spec's MUST is `""` out of range, so the port returns `""` and the
  test pins the fixed expectation (docs/spec-corrections.md).
- The resizer is ported line for line, including the median quirk (the
  first row of `allRows` — header, or first data row without headers —
  never enters the per-column rows list, so it is excluded from the
  median, STY-TBL-010), the shrink heuristics with their floors
  (STY-TBL-014) and `shrinkToMedian`'s `<= 0` check that can never pick
  column 0.
- `visibleRowIndexes` is ported exactly (STY-TBL-016), including
  `lastVisibleRowIndex = -2` meaning "all remaining rows visible".
"""

from std.collections import List

from tui.style.borders import Border, normal_border
from tui.style.render import (
    _bslice,
    _repeat_str,
    replace_all,
    split_lines,
    truncate,
    wrap,
)
from tui.style.style import Style
from tui.style.text import width


comptime TABLE_HEADER_ROW: Int = -1


def _btoi(b: Bool) -> Int:
    return 1 if b else 0


def _sum(ns: List[Int]) -> Int:
    var total = 0
    for n in ns:
        total += n
    return total


def _median(ns: List[Int]) -> Int:
    """`util.go median`: sort, odd → middle, even → floor of the mean of
    the middle two."""
    var vals = ns.copy()
    # Insertion sort (the lists are tiny).
    for i in range(1, len(vals)):
        var v = vals[i]
        var j = i - 1
        while j >= 0 and vals[j] > v:
            vals[j + 1] = vals[j]
            j -= 1
        vals[j + 1] = v
    if len(vals) <= 0:
        return 0
    if len(vals) % 2 == 0:
        var h = len(vals) // 2
        return (vals[h - 1] + vals[h]) // 2
    return vals[len(vals) // 2]


def _apply_style(dst: Style, src: Style) -> Style:
    """Copy every property set on `src` onto `dst` (used to compose the
    branch styles of a `CellStyleFn`)."""
    var out = dst.copy()
    var k: UInt64 = 1
    while k <= (UInt64(1) << 49):
        if src._is_set(k):
            out._set_from(k, src)
        k = k << 1
    return out^


# ---------------------------------------------------------------------------
# StyleFunc as data (D2)


comptime CELL_ROW_ANY: UInt8 = 0
comptime CELL_ROW_HEADER: UInt8 = 1
comptime CELL_ROW_EVEN: UInt8 = 2
comptime CELL_ROW_ODD: UInt8 = 3
comptime CELL_ROW_EXACT: UInt8 = 4


struct CellBranch(Copyable, Movable):
    """One switch branch of a Go `StyleFunc`: matches a row kind (any /
    header (-1) / even / odd / exact), optionally a column, optionally a
    substring of the cell value."""

    var row_kind: UInt8
    var row: Int
    var col: Int
    var contains: String
    var style: Style
    var early_return: Bool

    def __init__(out self, row_kind: UInt8, col: Int, style: Style):
        self.row_kind = row_kind
        self.row = 0
        self.col = col
        self.contains = ""
        self.style = style.copy()
        self.early_return = False

    def __init__(out self, row_kind: UInt8, row: Int, col: Int, style: Style):
        self.row_kind = row_kind
        self.row = row
        self.col = col
        self.contains = ""
        self.style = style.copy()
        self.early_return = False

    def __init__(out self, row_kind: UInt8, col: Int, contains: String, style: Style):
        self.row_kind = row_kind
        self.row = 0
        self.col = col
        self.contains = contains
        self.style = style.copy()
        self.early_return = False

    def with_early_return(self) -> Self:
        var out = self.copy()
        out.early_return = True
        return out^

    def copy(self) -> Self:
        var out = CellBranch(self.row_kind, self.col, self.style.copy())
        out.row = self.row
        out.contains = self.contains
        out.early_return = self.early_return
        return out^

    def matches(self, row: Int, col: Int, value: String) -> Bool:
        if self.col >= 0 and self.col != col:
            return False
        if self.contains != "" and not value.count(self.contains) > 0:
            return False
        if self.row_kind == CELL_ROW_ANY:
            return True
        if self.row_kind == CELL_ROW_HEADER:
            return row == TABLE_HEADER_ROW
        if self.row_kind == CELL_ROW_EVEN:
            return row >= 0 and row % 2 == 0
        if self.row_kind == CELL_ROW_ODD:
            return row >= 0 and row % 2 != 0
        if self.row_kind == CELL_ROW_EXACT:
            return row == self.row
        return False


struct CellStyleFn(Copyable, Movable):
    """`table.StyleFunc` as data (D2): `base` first, then the first
    matching branch, then `extra`, then the per-column post style.
    `none_fn()` is `StyleFunc(nil)` (the table's base style only)."""

    var none: Bool
    var base: Style
    var branches: List[CellBranch]
    var extra: Style
    var col_extra: List[Style]

    def __init__(out self):
        """`DefaultStyles`: an empty style for every cell."""
        self.none = False
        self.base = Style()
        self.branches = List[CellBranch]()
        self.extra = Style()
        self.col_extra = List[Style]()

    def none_fn(self) -> Self:
        var out = self.copy()
        out.none = True
        return out^

    def with_base(self, style: Style) -> Self:
        var out = self.copy()
        out.base = style.copy()
        return out^

    def with_branch(self, branch: CellBranch) -> Self:
        var out = self.copy()
        out.branches.append(branch.copy())
        return out^

    def with_extra(self, style: Style) -> Self:
        var out = self.copy()
        out.extra = style.copy()
        return out^

    def with_col_extra(self, col: Int, style: Style) -> Self:
        var out = self.copy()
        while len(out.col_extra) <= col:
            out.col_extra.append(Style())
        out.col_extra[col] = style.copy()
        return out^

    def copy(self) -> Self:
        var out = CellStyleFn()
        out.none = self.none
        out.base = self.base.copy()
        for b in self.branches:
            out.branches.append(b.copy())
        out.extra = self.extra.copy()
        for c in self.col_extra:
            out.col_extra.append(c.copy())
        return out^

    def style(self, row: Int, col: Int, value: String) -> Style:
        var s = self.base.copy()
        # First matching branch wins. An `early_return` branch mirrors a
        # Go switch arm that returns before the post-switch column
        # checks run (the generator's stylefunc_colors header).
        var early = False
        for b in self.branches:
            if b.matches(row, col, value):
                s = _apply_style(s, b.style)
                early = b.early_return
                break
        s = _apply_style(s, self.extra)
        if not early and col >= 0 and col < len(self.col_extra):
            s = _apply_style(s, self.col_extra[col])
        return s^


# ---------------------------------------------------------------------------
# Data (rows.go) — one value type, three kinds


comptime TABLE_DATA_STRING: UInt8 = 0
comptime TABLE_DATA_CUSTOM: UInt8 = 1
comptime TABLE_DATA_FILTER: UInt8 = 2


struct TableData(Copyable, Movable):
    """`Data` implementations as one value: `StringData` (kind `string`,
    Row/Rows append), a custom rows-and-fixed-columns data (kind
    `custom`, Row/Rows are no-ops) and a materialised `Filter` (kind
    `filter`, Row/Rows are no-ops)."""

    var kind: UInt8
    var rows: List[List[String]]
    var columns: Int

    def __init__(out self):
        """`NewStringData()`: empty."""
        self.kind = TABLE_DATA_STRING
        self.rows = List[List[String]]()
        self.columns = 0

    def copy(self) -> Self:
        var out = TableData()
        out.kind = self.kind
        for r in self.rows:
            out.rows.append(r.copy())
        out.columns = self.columns
        return out^

    def append(mut self, row: List[String]):
        for v in row:
            if len(row) > self.columns:
                self.columns = len(row)
        self.rows.append(row.copy())

    def item(self, *vals: String) -> Self:
        """`StringData.Item(...)`: append one row (chainable)."""
        var out = self.copy()
        var row = List[String]()
        for v in vals:
            row.append(v)
        if len(row) > out.columns:
            out.columns = len(row)
        out.rows.append(row^)
        return out^

    def at(self, row: Int, cell: Int) -> String:
        """`At(row, cell)`: `""` out of range. Negative indices return
        `""` too — the D6 fix for upstream's slice panic (STY-TBL-020,
        docs/spec-corrections.md)."""
        if row < 0 or cell < 0:
            return ""
        if row >= len(self.rows):
            return ""
        if cell >= len(self.rows[row]):
            return ""
        return self.rows[row][cell]

    def rows_count(self) -> Int:
        return len(self.rows)

    def columns_count(self) -> Int:
        return self.columns


def new_string_data(rows: List[List[String]]) -> TableData:
    """`NewStringData(rows...)`."""
    var out = TableData()
    for r in rows:
        out.append(r.copy())
    return out^


def custom_data(rows: List[List[String]], columns: Int) -> TableData:
    """A non-StringData `Data` implementation (the generator's
    `customData`): rows plus a fixed column count, `At` returns `""`
    out of range, and `Table.Row`/`Rows` are no-ops on it."""
    var out = TableData()
    out.kind = TABLE_DATA_CUSTOM
    for r in rows:
        out.rows.append(r.copy())
    out.columns = columns
    return out^


comptime FILTER_ALL: UInt8 = 0
comptime FILTER_ODD: UInt8 = 1
comptime FILTER_EVEN: UInt8 = 2
comptime FILTER_EQ: UInt8 = 3
comptime FILTER_NOT_EQ: UInt8 = 4


struct RowFilter(Copyable, Movable):
    """`Filter(func(row int) bool)` as data: every row, odd/even rows, or
    rows whose cell `col` equals / does not equal a value."""

    var kind: UInt8
    var col: Int
    var value: String

    def __init__(out self, kind: UInt8, col: Int, value: String):
        self.kind = kind
        self.col = col
        self.value = value

    def copy(self) -> Self:
        return RowFilter(self.kind, self.col, self.value)

    def matches(self, data: TableData, row: Int) -> Bool:
        if self.kind == FILTER_ODD:
            return row % 2 == 1
        if self.kind == FILTER_EVEN:
            return row % 2 == 0
        if self.kind == FILTER_EQ:
            return data.at(row, self.col) == self.value
        if self.kind == FILTER_NOT_EQ:
            return data.at(row, self.col) != self.value
        return True


def table_filter(data: TableData, f: RowFilter) -> TableData:
    """`NewFilter(data).Filter(f)`, materialised at construction (D2):
    the filtered rows are snapshot, so like the resizer the port sees a
    plain row list; the filter kind keeps Row/Rows no-ops."""
    var out = TableData()
    out.kind = TABLE_DATA_FILTER
    for i in range(data.rows_count()):
        if f.matches(data, i):
            out.rows.append(data.rows[i].copy())
    out.columns = data.columns_count()
    return out^


# ---------------------------------------------------------------------------
# Table (table.go + resizing.go)


struct Table(Copyable, Movable):
    """A styled table (upstream `*table.Table` as a value)."""

    var base_style: Style
    var style_fn: CellStyleFn
    var border: Border
    var border_top: Bool
    var border_bottom: Bool
    var border_left: Bool
    var border_right: Bool
    var border_header: Bool
    var border_column: Bool
    var border_row: Bool
    var border_style: Style
    var headers: List[String]
    var data: TableData
    var width: Int
    var fit_content: Bool
    var height: Int
    var use_manual_height: Bool
    var y_offset: Int
    var wrap: Bool
    var widths: List[Int]
    var heights: List[Int]
    var first_visible_row_index: Int
    var last_visible_row_index: Int
    var overflow_height: Int

    def __init__(out self):
        """`New()` defaults (STY-TBL-001)."""
        self.base_style = Style()
        self.style_fn = CellStyleFn()
        self.border = normal_border()
        self.border_top = True
        self.border_bottom = True
        self.border_left = True
        self.border_right = True
        self.border_header = True
        self.border_column = True
        self.border_row = False
        self.border_style = Style()
        self.headers = List[String]()
        self.data = TableData()
        self.width = 0
        self.fit_content = False
        self.height = 0
        self.use_manual_height = False
        self.y_offset = 0
        self.wrap = True
        self.widths = List[Int]()
        self.heights = List[Int]()
        self.first_visible_row_index = 0
        self.last_visible_row_index = -2
        self.overflow_height = 0

    def copy(self) -> Self:
        var out = Table()
        out.base_style = self.base_style.copy()
        out.style_fn = self.style_fn.copy()
        out.border = self.border
        out.border_top = self.border_top
        out.border_bottom = self.border_bottom
        out.border_left = self.border_left
        out.border_right = self.border_right
        out.border_header = self.border_header
        out.border_column = self.border_column
        out.border_row = self.border_row
        out.border_style = self.border_style.copy()
        out.headers = self.headers.copy()
        out.data = self.data.copy()
        out.width = self.width
        out.fit_content = self.fit_content
        out.height = self.height
        out.use_manual_height = self.use_manual_height
        out.y_offset = self.y_offset
        out.wrap = self.wrap
        out.widths = self.widths.copy()
        out.heights = self.heights.copy()
        out.first_visible_row_index = self.first_visible_row_index
        out.last_visible_row_index = self.last_visible_row_index
        out.overflow_height = self.overflow_height
        return out^

    # -- builders ------------------------------------------------------------

    def clear_rows(self) -> Self:
        var out = self.copy()
        out.data = TableData()
        return out^

    def base_style_set(self, s: Style) -> Self:
        """`BaseStyle(s)`: the border style also inherits it (STY-TBL-005)."""
        var out = self.copy()
        out.base_style = s.copy()
        out.border_style = out.border_style.inherit(s)
        return out^

    def style_func(self, style_fn: CellStyleFn) -> Self:
        var out = self.copy()
        out.style_fn = style_fn.copy()
        return out^

    def set_data(self, d: TableData) -> Self:
        var out = self.copy()
        out.data = d.copy()
        return out^

    def rows(self, rows: List[List[String]]) -> Self:
        """`Rows(rows...)`: appends only on StringData (STY-TBL-019)."""
        var out = self.copy()
        if out.data.kind == TABLE_DATA_STRING:
            for r in rows:
                out.data.append(r.copy())
        return out^

    def row(self, *cells: String) -> Self:
        """`Row(cells...)`: appends only on StringData (STY-TBL-019)."""
        var out = self.copy()
        if out.data.kind == TABLE_DATA_STRING:
            var r = List[String]()
            for c in cells:
                r.append(c)
            out.data.append(r^)
        return out^

    def set_headers(self, *hs: String) -> Self:
        var out = self.copy()
        out.headers = List[String]()
        for h in hs:
            out.headers.append(h)
        return out^

    def set_headers_list(self, hs: List[String]) -> Self:
        """`Headers(headers...)` from a list (Mojo has no variadic
        spread)."""
        var out = self.copy()
        out.headers = hs.copy()
        return out^

    def border_set(self, b: Border) -> Self:
        var out = self.copy()
        out.border = b
        return out^

    def border_top_set(self, v: Bool) -> Self:
        var out = self.copy()
        out.border_top = v
        return out^

    def border_bottom_set(self, v: Bool) -> Self:
        var out = self.copy()
        out.border_bottom = v
        return out^

    def border_left_set(self, v: Bool) -> Self:
        var out = self.copy()
        out.border_left = v
        return out^

    def border_right_set(self, v: Bool) -> Self:
        var out = self.copy()
        out.border_right = v
        return out^

    def border_header_set(self, v: Bool) -> Self:
        var out = self.copy()
        out.border_header = v
        return out^

    def border_column_set(self, v: Bool) -> Self:
        var out = self.copy()
        out.border_column = v
        return out^

    def border_row_set(self, v: Bool) -> Self:
        var out = self.copy()
        out.border_row = v
        return out^

    def border_style_set(self, s: Style) -> Self:
        """`BorderStyle(s)`: stores `s.Inherit(baseStyle)` — call order
        relative to `BaseStyle` matters (STY-TBL-005)."""
        var out = self.copy()
        out.border_style = s.inherit(out.base_style)
        return out^

    def width_set(self, w: Int) -> Self:
        var out = self.copy()
        out.width = w
        return out^

    def set_fit_content(self) -> Self:
        var out = self.copy()
        out.fit_content = True
        return out^

    def height_set(self, h: Int) -> Self:
        var out = self.copy()
        out.height = h
        out.use_manual_height = True
        return out^

    def y_offset_set(self, o: Int) -> Self:
        var out = self.copy()
        var off = o
        if off < 0:
            off = 0
        out.y_offset = off
        return out^

    def wrap_set(self, w: Bool) -> Self:
        var out = self.copy()
        out.wrap = w
        return out^

    # -- accessors -----------------------------------------------------------

    def get_y_offset(self) -> Int:
        return self.y_offset

    def first_visible_row(self) -> Int:
        return self.first_visible_row_index

    def last_visible_row(self) -> Int:
        return self.last_visible_row_index

    def visible_rows(self) -> Int:
        if self.last_visible_row_index == -2:
            return self.data.rows_count() - self.first_visible_row_index
        return self.last_visible_row_index - self.first_visible_row_index + 1

    # -- styling -------------------------------------------------------------

    def style(self, row: Int, col: Int, value: String) -> Style:
        """`t.style(row, col)`: `StyleFunc(nil)` → base only; otherwise
        `styleFunc(row, col).Inherit(baseStyle)` (STY-TBL-004)."""
        if self.style_fn.none:
            return self.base_style.copy()
        return self.style_fn.style(row, col, value).inherit(self.base_style)

    # -- String (table.go String) --------------------------------------------

    def compute_height(self) -> Int:
        var has_headers = len(self.headers) > 0
        return (
            _sum(self.heights)
            - 1
            + _btoi(has_headers)
            + _btoi(self.border_top)
            + _btoi(self.border_bottom)
            + _btoi(self.border_header)
            + self.data.rows_count() * _btoi(self.border_row)
        )

    def construct_top_border(self) -> String:
        var s = String()
        if self.border_left:
            s += self.border_style.render(self.border.top_left)
        for i in range(len(self.widths)):
            s += self.border_style.render(_repeat_str(self.border.top, self.widths[i]))
            if i < len(self.widths) - 1 and self.border_column:
                s += self.border_style.render(self.border.middle_top)
        if self.border_right:
            s += self.border_style.render(self.border.top_right)
        return s

    def construct_bottom_border(self) -> String:
        var s = String()
        if self.border_left:
            s += self.border_style.render(self.border.bottom_left)
        for i in range(len(self.widths)):
            s += self.border_style.render(
                _repeat_str(self.border.bottom, self.widths[i])
            )
            if i < len(self.widths) - 1 and self.border_column:
                s += self.border_style.render(self.border.middle_bottom)
        if self.border_right:
            s += self.border_style.render(self.border.bottom_right)
        return s

    def construct_headers(self) -> String:
        var has_headers = len(self.headers) > 0
        var height = self.heights[0]
        var cells = List[String]()
        var left = _repeat_str(
            self.border_style.render(self.border.left) + "\n", height
        )
        if self.border_left:
            cells.append(left)
        for j in range(len(self.headers)):
            var cell_style = self.style(TABLE_HEADER_ROW, j, self.headers[j])
            # Headers are always truncated to one line (STY-TBL-008).
            var header = self.truncate_cell(self.headers[j], TABLE_HEADER_ROW, j)
            cells.append(
                cell_style.height(height - cell_style.get_vertical_margins())
                .width(self.widths[j] - cell_style.get_horizontal_margins())
                .render(header)
            )
            if j < len(self.headers) - 1 and self.border_column:
                cells.append(left)
        if self.border_right:
            var right = _repeat_str(
                self.border_style.render(self.border.right) + "\n", height
            )
            cells.append(right)
        var s = String()
        var joined = _join_horizontal_top(_cells_trimmed(cells))
        s += joined + "\n"
        if self.border_header:
            if self.border_left:
                s += self.border_style.render(self.border.middle_left)
            for i in range(len(self.headers)):
                s += self.border_style.render(
                    _repeat_str(self.border.top, self.widths[i])
                )
                if i < len(self.headers) - 1 and self.border_column:
                    s += self.border_style.render(self.border.middle)
            if self.border_right:
                s += self.border_style.render(self.border.middle_right)
            s += "\n"
        return s

    def construct_row(self, index: Int, is_overflow: Bool) -> String:
        var has_headers = len(self.headers) > 0
        var cells = List[String]()
        var height = 0
        if not is_overflow:
            height = self.heights[index + _btoi(has_headers)]
        else:
            height = self.overflow_height
        var left = _repeat_str(
            self.border_style.render(self.border.left) + "\n", height
        )
        if self.border_left:
            cells.append(left)
        for c in range(self.data.columns_count()):
            var cell = "…"
            if not is_overflow:
                cell = self.data.at(index, c)
            var cell_style = self.style(index, c, cell)
            if not self.wrap:
                cell = self.truncate_cell(cell, index, c)
            cells.append(
                cell_style.height(height - cell_style.get_vertical_margins())
                .max_height(height)
                .width(self.widths[c] - cell_style.get_horizontal_margins())
                .max_width(self.widths[c])
                .render(cell)
            )
            if c < self.data.columns_count() - 1 and self.border_column:
                cells.append(left)
        if self.border_right:
            var right = _repeat_str(
                self.border_style.render(self.border.right) + "\n", height
            )
            cells.append(right)
        var s = String()
        s += _join_horizontal_top(_cells_trimmed(cells)) + "\n"
        if self.border_row and not is_overflow and index < self.data.rows_count() - 1:
            if self.border_left:
                s += self.border_style.render(self.border.middle_left)
            for i in range(len(self.widths)):
                s += self.border_style.render(
                    _repeat_str(self.border.bottom, self.widths[i])
                )
                if i < len(self.widths) - 1 and self.border_column:
                    s += self.border_style.render(self.border.middle)
            if self.border_right:
                s += self.border_style.render(self.border.middle_right)
            s += "\n"
        return s

    def truncate_cell(self, cell: String, row_index: Int, col_index: Int) -> String:
        """`truncateCell`: headers always to one line; data cells to
        `colWidth * rowHeight` (STY-TBL-008)."""
        var has_headers = len(self.headers) > 0
        var height = self.heights[row_index + _btoi(has_headers)]
        var cell_width = self.widths[col_index]
        var cell_style = self.style(row_index, col_index, cell)
        if row_index == TABLE_HEADER_ROW:
            height = 1
        var length = (
            cell_width * height
            - cell_style.get_horizontal_padding()
            - cell_style.get_horizontal_margins()
        )
        return truncate(cell, length, "…")

    def __str__(mut self) -> String:
        var has_headers = len(self.headers) > 0
        var has_rows = self.data.rows_count() > 0
        if not has_headers and not has_rows:
            return ""

        # Pad the headers with "" up to the column count (STY-TBL-003).
        # Like upstream this mutates the receiver (idempotent), and the
        # resize results (widths/heights/visibility) stay readable after
        # the render — the upstream tests assert on them.
        if has_headers:
            var i = len(self.headers)
            while i < self.data.columns_count():
                self.headers.append("")
                i += 1

        self._resize()
        var t = self.copy()

        var sb = String()
        if t.border_top:
            sb += t.construct_top_border()
            sb += "\n"
        if has_headers:
            sb += t.construct_headers()
        var bottom = ""
        if t.border_bottom:
            bottom = t.construct_bottom_border()
        if t.data.rows_count() > 0:
            var r = t.first_visible_row_index
            while r < t.data.rows_count():
                if t.last_visible_row_index != -2 and (r > t.last_visible_row_index):
                    break
                sb += t.construct_row(r, False)
                r += 1
            if t.last_visible_row_index != -2:
                sb += t.construct_row(t.last_visible_row_index + 1, True)
        sb += bottom

        var max_h = t.height
        var computed = t.compute_height()
        if computed < max_h:
            max_h = computed
        var trimmed = sb
        if trimmed.endswith("\n"):
            trimmed = _bslice(trimmed, 0, trimmed.byte_length() - 1)
        return Style().max_height(max_h).max_width(t.width).render(trimmed)

    def string(mut self) -> String:
        return self.__str__()

    def render(mut self) -> String:
        return self.__str__()

    # -- resizing (resizing.go) ----------------------------------------------

    def _resize(mut self):
        var has_headers = len(self.headers) > 0
        var rows = _data_to_matrix(self.data)
        var all_rows = List[List[String]]()
        if has_headers:
            all_rows.append(self.headers.copy())
        for r in rows:
            all_rows.append(r.copy())

        # Column stats (newResizer): the first row's cells create the
        # columns and never join the per-column rows list (STY-TBL-010).
        var col_min = List[Int]()
        var col_max = List[Int]()
        var col_rows = List[List[List[String]]]()
        var col_median = List[Int]()
        for row in all_rows:
            for i in range(len(row)):
                var cell_len = width(row[i])
                if len(col_min) <= i:
                    col_min.append(cell_len)
                    col_max.append(cell_len)
                    col_median.append(cell_len)
                    col_rows.append(List[List[String]]())
                    continue
                col_rows[i].append(row.copy())
                if cell_len < col_min[i]:
                    col_min[i] = cell_len
                if cell_len > col_max[i]:
                    col_max[i] = cell_len
        for j in range(len(col_rows)):
            var widths_list = List[Int]()
            for row in col_rows[j]:
                widths_list.append(width(row[j]))
            col_median[j] = _median(widths_list)

        # Style-driven stats (resize): xPadding, fixed widths, row heights,
        # y paddings. Like upstream this uses the raw StyleFunc result
        # (no base-style inherit) with DefaultStyles when unset.
        var x_padding = List[Int]()
        var fixed_width = List[Int]()
        for _ in range(len(col_min)):
            x_padding.append(0)
            fixed_width.append(0)
        var row_heights = List[Int]()
        for _ in range(len(all_rows)):
            row_heights.append(1)
        var y_paddings = List[List[Int]]()
        for i in range(len(all_rows)):
            var row_pad = List[Int]()
            for j in range(len(all_rows[i])):
                row_pad.append(0)
            y_paddings.append(row_pad^)

        for i in range(len(all_rows)):
            var row = all_rows[i].copy()
            for j in range(len(row)):
                var row_index = i
                if has_headers:
                    row_index -= 1
                var style = self.style_fn.style(row_index, j, row[j])
                if style.get_horizontal_frame_size() > x_padding[j]:
                    x_padding[j] = style.get_horizontal_frame_size()
                if style.get_width() > fixed_width[j]:
                    fixed_width[j] = style.get_width()
                if style.get_height() > row_heights[i]:
                    row_heights[i] = style.get_height()
                y_paddings[i][j] = style.get_vertical_frame_size()

        var table_width = self.width
        if table_width <= 0:
            table_width = _detect_table_width(
                col_min, col_max, col_rows, x_padding, fixed_width, self
            )
        elif self.fit_content:
            var cw = _detect_table_width(
                col_min, col_max, col_rows, x_padding, fixed_width, self
            )
            if cw < table_width:
                table_width = cw
        if table_width < 0:
            table_width = 0

        var col_widths: List[Int]
        if _max_total(col_max, x_padding, fixed_width) <= table_width:
            col_widths = _expand_table_width(
                col_max, x_padding, fixed_width, table_width, self
            )
        else:
            col_widths = _shrink_table_width(
                col_min,
                col_max,
                col_median,
                x_padding,
                fixed_width,
                table_width,
                self,
            )

        row_heights = _expand_row_heights(
            all_rows,
            row_heights,
            y_paddings,
            col_widths,
            x_padding,
            self.wrap,
            has_headers,
        )

        self.widths = col_widths.copy()
        self.heights = row_heights.copy()
        var vis = _visible_row_indexes(
            row_heights, y_paddings, self, has_headers, len(all_rows)
        )
        self.first_visible_row_index = vis[0]
        self.last_visible_row_index = vis[1]
        self.overflow_height = vis[2]


def _cells_trimmed(cells: List[String]) -> List[String]:
    var out = List[String]()
    for c in cells:
        var t = c
        while t.endswith("\n"):
            t = _bslice(t, 0, t.byte_length() - 1)
        out.append(t)
    return out^


def _join_horizontal_top(strs: List[String]) -> String:
    """`lipgloss.JoinHorizontal(lipgloss.Top, strs...)` for a list: pad
    shorter blocks with empty lines below, pad every line right to its
    own block's widest width, then concatenate row by row."""
    var blocks = List[List[String]]()
    var max_widths = List[Int]()
    var max_height = 0
    for s in strs:
        var lines = split_lines(s)
        blocks.append(lines.copy())
        var w = 0
        for l in lines:
            var lw = width(l)
            if lw > w:
                w = lw
        max_widths.append(w)
        if len(lines) > max_height:
            max_height = len(lines)
    for b in range(len(blocks)):
        while len(blocks[b]) < max_height:
            blocks[b].append("")
    var out = String()
    for row in range(max_height):
        for b in range(len(blocks)):
            var line = blocks[b][row]
            out += line
            var pad = max_widths[b] - width(line)
            for _ in range(pad):
                out += " "
        if row < max_height - 1:
            out += "\n"
    return out


def _data_to_matrix(data: TableData) -> List[List[String]]:
    var rows = List[List[String]]()
    for i in range(data.rows_count()):
        var row = List[String]()
        for j in range(data.columns_count()):
            row.append(data.at(i, j))
        rows.append(row^)
    return rows^


def _total_horizontal_border(t: Table, column_count: Int) -> Int:
    return (
        _btoi(t.border_left)
        + _btoi(t.border_right)
        + (column_count - 1) * _btoi(t.border_column)
    )


def _detect_table_width(
    col_min: List[Int],
    col_max: List[Int],
    col_rows: List[List[List[String]]],
    x_padding: List[Int],
    fixed_width: List[Int],
    t: Table,
) -> Int:
    var count = 0
    for j in range(len(col_max)):
        if fixed_width[j] > 0:
            count += fixed_width[j] - x_padding[j]
        else:
            count += col_max[j]
    var pad = _sum(x_padding)
    var border = _total_horizontal_border(t, len(col_max))
    return count + pad + border


def _max_column_widths(
    col_max: List[Int], x_padding: List[Int], fixed_width: List[Int]
) -> List[Int]:
    var out = List[Int]()
    for j in range(len(col_max)):
        if fixed_width[j] > 0:
            out.append(fixed_width[j])
        else:
            out.append(col_max[j] + x_padding[j])
    return out^


def _max_total(col_max: List[Int], x_padding: List[Int], fixed_width: List[Int]) -> Int:
    var total = 0
    for j in range(len(col_max)):
        if fixed_width[j] > 0:
            total += fixed_width[j]
        else:
            total += col_max[j] + x_padding[j]
    return total


def _expand_table_width(
    col_max: List[Int],
    x_padding: List[Int],
    fixed_width: List[Int],
    table_width: Int,
    t: Table,
) -> List[Int]:
    """`expandTableWidth`: grow the narrowest non-fixed column until the
    total reaches the width (STY-TBL-013)."""
    var col_widths = _max_column_widths(col_max, x_padding, fixed_width)
    while True:
        var total = _sum(col_widths) + _total_horizontal_border(t, len(col_widths))
        if total >= table_width:
            break
        var shorter_index = 0
        var shorter_width = 2_147_483_647
        for j in range(len(col_widths)):
            if col_widths[j] == fixed_width[j]:
                continue
            if col_widths[j] < shorter_width:
                shorter_width = col_widths[j]
                shorter_index = j
        col_widths[shorter_index] += 1
    return col_widths^


def _shrink_biggest(
    col_widths_in: List[Int],
    col_min: List[Int],
    x_padding: List[Int],
    fixed_width: List[Int],
    table_width: Int,
    t: Table,
    very_big_only: Bool,
    use_floor: Bool,
) -> List[Int]:
    """`shrinkBiggestColumns`: cut the widest (or widest >= width/2)
    non-fixed column until the table fits (STY-TBL-014)."""
    var col_widths = col_widths_in.copy()
    while True:
        var total = _sum(col_widths) + _total_horizontal_border(t, len(col_widths))
        if total <= table_width:
            break
        var big_index = -2_147_483_648
        var big_width = -2_147_483_648
        for j in range(len(col_widths)):
            if col_widths[j] == fixed_width[j]:
                continue
            if use_floor and col_widths[j] <= _min_width(col_min, x_padding, j):
                continue
            if very_big_only:
                if col_widths[j] >= (table_width // 2) and (col_widths[j] > big_width):
                    big_width = col_widths[j]
                    big_index = j
            else:
                if col_widths[j] > big_width:
                    big_width = col_widths[j]
                    big_index = j
        if big_index < 0 or col_widths[big_index] == 0:
            break
        col_widths[big_index] -= 1
    return col_widths^


def _shrink_to_median(
    col_widths_in: List[Int],
    col_min: List[Int],
    x_padding: List[Int],
    col_median: List[Int],
    fixed_width: List[Int],
    table_width: Int,
    t: Table,
    use_floor: Bool,
) -> List[Int]:
    """`shrinkToMedian`: cut the column with the largest positive
    `width - median`. Upstream's `<= 0` check means index 0 can never be
    picked by this step (parity quirk, STY-TBL-014)."""
    var col_widths = col_widths_in.copy()
    while True:
        var total = _sum(col_widths) + _total_horizontal_border(t, len(col_widths))
        if total <= table_width:
            break
        var biggest_diff = -2_147_483_648
        var biggest_index = -2_147_483_648
        for j in range(len(col_widths)):
            if col_widths[j] == fixed_width[j]:
                continue
            if use_floor and col_widths[j] <= _min_width(col_min, x_padding, j):
                continue
            var diff = col_widths[j] - col_median[j]
            if diff > 0 and diff > biggest_diff:
                biggest_diff = diff
                biggest_index = j
        # PARITY: upstream's `<= 0` guard can never pick index 0 here
        # (STY-TBL-014 quirk, kept for golden parity, spec Q5).
        if biggest_index <= 0 or col_widths[biggest_index] == 0:
            break
        col_widths[biggest_index] -= 1
    return col_widths^


def _min_width(col_min: List[Int], x_padding: List[Int], j: Int) -> Int:
    """`minWidth`: the shrink floor `xPadding + max(min, 1)`."""
    var m = x_padding[j]
    if col_min[j] > 1:
        m += col_min[j]
    else:
        m += 1
    return m


def _shrink_table_width(
    col_min: List[Int],
    col_max: List[Int],
    col_median: List[Int],
    x_padding: List[Int],
    fixed_width: List[Int],
    table_width: Int,
    t: Table,
) -> List[Int]:
    """`shrinkTableWidth` (STY-TBL-014): first pass respecting the
    `xPadding + max(min, 1)` floor, then — for impossible budgets like
    Width(1) — an unreserved pass without the floor."""
    var col_widths = _max_column_widths(col_max, x_padding, fixed_width)
    col_widths = _shrink_biggest(
        col_widths,
        col_min,
        x_padding,
        fixed_width,
        table_width,
        t,
        True,
        True,
    )
    col_widths = _shrink_to_median(
        col_widths,
        col_min,
        x_padding,
        col_median,
        fixed_width,
        table_width,
        t,
        True,
    )
    col_widths = _shrink_biggest(
        col_widths,
        col_min,
        x_padding,
        fixed_width,
        table_width,
        t,
        False,
        True,
    )
    if _sum(col_widths) + _total_horizontal_border(t, len(col_widths)) > (table_width):
        col_widths = _shrink_biggest(
            col_widths,
            col_min,
            x_padding,
            fixed_width,
            table_width,
            t,
            True,
            False,
        )
        col_widths = _shrink_to_median(
            col_widths,
            col_min,
            x_padding,
            col_median,
            fixed_width,
            table_width,
            t,
            False,
        )
        col_widths = _shrink_biggest(
            col_widths,
            col_min,
            x_padding,
            fixed_width,
            table_width,
            t,
            False,
            False,
        )
    return col_widths^


def _expand_row_heights(
    all_rows: List[List[String]],
    row_heights_in: List[Int],
    y_paddings: List[List[Int]],
    col_widths: List[Int],
    x_padding: List[Int],
    do_wrap: Bool,
    has_headers: Bool,
) -> List[Int]:
    """`expandRowHeights` (STY-TBL-015): with wrap on, data-row heights
    are the wrapped line counts at `colWidth - xPadding`; headers stay
    at one line (+ padding)."""
    var row_heights = row_heights_in.copy()
    if not do_wrap:
        for i in range(len(all_rows)):
            if row_heights[i] < 1:
                row_heights[i] = 1
        return row_heights^
    for i in range(len(all_rows)):
        for j in range(len(all_rows[i])):
            if has_headers and i == 0:
                row_heights[i] = 1 + y_paddings[i][j]
                continue
            var cell = all_rows[i][j]
            var w = col_widths[j] - x_padding[j]
            var h = _detect_content_height(cell, w) + y_paddings[i][j]
            if h > row_heights[i]:
                row_heights[i] = h
    return row_heights^


def _detect_content_height(content: String, w: Int) -> Int:
    """`detectContentHeight` (STY-TBL-022): `\\r\\n` folds to `\\n`, each
    line hard-wraps at `w` (width 0 → height 1)."""
    if w == 0:
        return 1
    var folded = replace_all(content, "\r\n", "\n")
    var total = 0
    for line in split_lines(folded):
        total += wrap(line, w, "").count("\n") + 1
    return total


def _visible_row_indexes(
    row_heights: List[Int],
    y_paddings: List[List[Int]],
    t: Table,
    has_headers: Bool,
    all_rows_len: Int,
) -> Tuple[Int, Int, Int]:
    """`visibleRowIndexes` (STY-TBL-016): -2 means "all remaining
    rows visible"."""
    if not t.use_manual_height:
        return (0, -2, 0)

    var last_index = all_rows_len - 1 - _btoi(has_headers)
    var available = (
        t.height
        - _btoi(t.border_top)
        - _btoi(t.border_bottom)
        - (row_heights[0] if has_headers else 0)
        - _btoi(has_headers and t.border_header)
    )
    available += _btoi(t.border_row)

    var first = t.y_offset
    var last = first - 1

    while available > 0 and last < last_index:
        var row_h = row_heights[last + 1 + _btoi(has_headers)] + _btoi(t.border_row)
        var overflow = 0
        if last + 1 < last_index:
            overflow = 1 + _btoi(t.border_row) + _ypad(y_paddings, last + 2)
        if available - row_h - overflow < 0:
            break
        last += 1
        available -= row_h

    if last == last_index:
        while available > 0 and first > 0:
            var row_h2 = row_heights[first - 1 + _btoi(has_headers)] + _btoi(
                t.border_row
            )
            if available - row_h2 < 0:
                break
            first -= 1
            available -= row_h2

    if last >= last_index:
        return (first, -2, 0)

    var overflow_h = 1 + _ypad(y_paddings, last + 1)
    return (first, last, overflow_h)


def _ypad(y_paddings: List[List[Int]], i: Int) -> Int:
    """`yPaddingForCell(i, 0)`: 0 when out of range."""
    if i < 0 or i >= len(y_paddings) or len(y_paddings[i]) == 0:
        return 0
    return y_paddings[i][0]
