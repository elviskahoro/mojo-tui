"""tui.huh.filepicker: the open file list of the FilePicker field (FORM-165,
169..172). Directory listings are data (no filesystem access): the caller
supplies `dirs`, a map from directory path to its entries.
"""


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

    @staticmethod
    def empty() -> FilePickerState:
        return FilePickerState(".", Dict[String, List[FileEntry]]())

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
        var n = len(self._listing())
        if self.cursor < n - 1:
            self.cursor += 1

    def up(mut self):
        self.touched = True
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
        var order = self._listing()
        if self.cursor >= len(order):
            return False
        var entry = self.dirs[self.dir][order[self.cursor]].copy()
        if entry.is_dir:
            self.dir = self.dir + "/" + entry.name if self.dir != "." else entry.name
            self.cursor = 0
            return False
        if not self._allowed(entry.name):
            return False
        self.selected = entry.name if self.dir == "." else self.dir + "/" + entry.name
        self.picking = False
        return True

    def esc(mut self):
        self.touched = True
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
