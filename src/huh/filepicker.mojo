"""tui.huh.filepicker: the open file list of the FilePicker field (FORM-165,
169..172). Directory listings are data (no filesystem access): the caller
supplies `dirs`, a map from directory path to its entries.
"""


from tui.style import Style, color


def english_list(items: List[String]) -> String:
    """`a`, `a and b`, `a, b, and c` (FORM-168)."""
    var n = len(items)
    if n == 0:
        return String()
    if n == 1:
        return items[0]
    if n == 2:
        return items[0] + " and " + items[1]
    var out = String()
    for i in range(n - 1):
        out += items[i] + ", "
    return out + "and " + items[n - 1]


struct FileEntry(Copyable, Movable):
    var name: String
    var is_dir: Bool
    var mode: String  # e.g. "drwxr-xr-x"

    def __init__(out self, name: String, is_dir: Bool, mode: String):
        self.name = name
        self.is_dir = is_dir
        self.mode = mode


struct FilePickerState(Copyable, Movable):
    var dirs: Dict[String, List[FileEntry]]
    var dir: String
    var cursor: Int
    var picking: Bool
    var selected: String
    var show_hidden: Bool
    var show_permissions: Bool
    var allowed_types: List[String]
    var cursor_text: String  # Cursor("→"); default `> `
    var touched: Bool  # a key was handled after opening (hides the description)
    var height: Int  # FORM-170: picker rows set by with_height (0 = unset)
    var err: String  # FORM-168/169: cleared by every update, set on a bad pick

    def __init__(out self, root: String, var dirs: Dict[String, List[FileEntry]]):
        self.dirs = dirs^
        self.dir = root
        self.cursor = 0
        self.picking = False
        self.selected = String()
        self.show_hidden = False
        self.show_permissions = True
        self.allowed_types = List[String]()
        self.cursor_text = "> "
        self.touched = False
        self.err = String()
        self.height = 0

    @staticmethod
    def empty() -> FilePickerState:
        return FilePickerState(".", Dict[String, List[FileEntry]]())

    def with_height(mut self, h: Int, title_rows: Int, description_rows: Int):
        """FORM-170: `with_height(0)` changes nothing; otherwise the picker
        height is `h - title rows - description rows - 1` (the picker's help
        row). Only the stored height is modelled; the form's file view still
        pads to its fixed height."""
        if h == 0:
            return
        self.height = h - title_rows - description_rows - 1

    def open(mut self):
        self.picking = True
        self.cursor = 0

    def _listing(self) raises -> List[Int]:
        """Indexes of the visible entries: directories first, then files,
        each sorted bytewise; hidden names dropped unless shown."""
        var entries = self.dirs[self.dir].copy()
        var order = List[Int]()
        for pass_dir in range(2):
            var idx = List[Int]()
            for i in range(len(entries)):
                if entries[i].is_dir != (pass_dir == 0):
                    continue
                if not self.show_hidden and entries[i].name.startswith("."):
                    continue
                idx.append(i)
            # insertion sort by name
            for a in range(1, len(idx)):
                var x = idx[a]
                var b = a - 1
                while b >= 0 and entries[idx[b]].name > entries[x].name:
                    idx[b + 1] = idx[b]
                    b -= 1
                idx[b + 1] = x
            order.extend(idx^)
        return order^

    def down(mut self) raises:
        self.touched = True
        self.err = String()
        var n = len(self._listing())
        if self.cursor < n - 1:
            self.cursor += 1

    def up(mut self):
        self.touched = True
        self.err = String()
        if self.cursor > 0:
            self.cursor -= 1

    def _allowed(self, name: String) -> Bool:
        if len(self.allowed_types) == 0:
            return True
        for ext in self.allowed_types:
            if name.endswith(ext):
                return True
        return False

    def enter(mut self) raises -> Bool:
        """Open a directory or select a file; True when a file was selected
        (the field then closes and moves on)."""
        self.touched = True
        self.err = String()  # FORM-169
        var order = self._listing()
        if self.cursor >= len(order):
            return False
        var entry = self.dirs[self.dir][order[self.cursor]].copy()
        if entry.is_dir:
            self.dir = self.dir + "/" + entry.name if self.dir != "." else entry.name
            self.cursor = 0
            return False
        if not self._allowed(entry.name):
            self.err = english_list(self.allowed_types) + " files only"  # FORM-168
            return False
        self.selected = entry.name if self.dir == "." else self.dir + "/" + entry.name
        self.picking = False
        return True

    def esc(mut self):
        self.touched = True
        self.err = String()
        self.picking = False

    def rows(self) raises -> List[String]:
        """Entry rows: cursor, permissions (optional) and name."""
        var out = List[String]()
        var order = self._listing()
        for i in range(len(order)):
            var e = self.dirs[self.dir][order[i]].copy()
            var row = self.cursor_text if i == self.cursor else "  "
            if self.show_permissions:
                row += e.mode + " "
            row += e.name
            out.append(row)
        return out^

    def rows_styled(self) raises -> List[String]:
        """The rows drawn with the bubbles filepicker's default styles
        (huh leaves them in place unless a theme is applied to the picker)."""
        var cursor_style = Style().foreground(color("212"))
        var disabled_cursor = Style().foreground(color("247"))
        var selected_style = Style().foreground(color("212")).bold(True)
        var disabled_selected = Style().foreground(color("247"))
        var dir_style = Style().foreground(color("99"))
        var disabled_file = Style().foreground(color("243"))
        var perm_style = Style().foreground(color("244"))
        var cur = String(self.cursor_text.strip())
        var out = List[String]()
        var order = self._listing()
        for i in range(len(order)):
            var e = self.dirs[self.dir][order[i]].copy()
            var disabled = (not e.is_dir) and not self._allowed(e.name)
            if i == self.cursor:
                var sel = String()
                if self.show_permissions:
                    sel += " " + e.mode
                sel += " " + e.name
                if disabled:
                    out.append(
                        disabled_cursor.render(cur) + disabled_selected.render(sel)
                    )
                else:
                    out.append(cursor_style.render(cur) + selected_style.render(sel))
                continue
            var name = e.name
            if e.is_dir:
                name = dir_style.render(name)
            elif disabled:
                name = disabled_file.render(name)
            var row = cursor_style.render(" ")
            if self.show_permissions:
                row += " " + perm_style.render(e.mode)
            row += " " + name
            out.append(row)
        return out^
