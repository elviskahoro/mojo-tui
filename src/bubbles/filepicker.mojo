"""tui.bubbles.filepicker: file picker model (spec 03 CMP-FP).

Upstream: charm.land/bubbles/v2 filepicker/filepicker.go, read for behaviour
only. The model works on injected directory listings: the glue reads a
directory (stat, symlink resolution, FileMode strings) and hands `Entry`
values to `set_entries`, the equivalent of upstream's `readDirMsg`. `update_key`
returns True when the glue must read `current_directory` again. A real
directory reader is not part of this slice.
"""

from std.collections import List
from std.math import floor

from tui.style import Style, color, width as cell_width

comptime MARGIN_BOTTOM = 5
comptime FILE_SIZE_WIDTH = 7
comptime PADDING_LEFT = 2
comptime EMPTY_TEXT = "Bummer. No Files Found."


def humanize_bytes(n: Int) -> String:
    """`humanize.Bytes` (SI, base 1000) with its space removed: `999B`,
    `1.0kB`, `12kB`, `1.2MB` (CMP-FP-014)."""
    if n < 10:
        return String(n) + "B"
    var sizes = List[String]()
    sizes.append("B")
    sizes.append("kB")
    sizes.append("MB")
    sizes.append("GB")
    sizes.append("TB")
    sizes.append("PB")
    sizes.append("EB")
    var e = 0
    var base = 1
    while e + 1 < len(sizes) and n >= base * 1000:
        base *= 1000
        e += 1
    var val = floor(Float64(n) / Float64(base) * 10.0 + 0.5) / 10.0
    if val < 10.0:
        var tenths = Int(val * 10.0 + 0.5)
        return String(tenths // 10) + "." + String(tenths % 10) + sizes[e]
    return String(Int(val)) + sizes[e]


def go_dir(path: String) -> String:
    """`filepath.Dir` for the cases the picker needs."""
    if path == "" or path == ".":
        return "."
    var last = path.rfind("/").or_else(-1)
    if last < 0:
        return "."
    if last == 0:
        return "/"
    return String(path[byte=0:last])


def go_join(dir: String, name: String) -> String:
    if dir == "" or dir == ".":
        return name
    if dir.endswith("/"):
        return dir + name
    return dir + "/" + name


@fieldwise_init
struct Entry(Copyable, Movable):
    """One directory entry as the glue read it."""

    var name: String
    var mode: String  # os.FileMode.String(), e.g. "drwxr-xr-x", "Lrwxrwxrwx"
    var size: Int
    var is_dir: Bool  # DirEntry.IsDir (an lstat type; false for symlinks)
    var is_symlink: Bool
    var resolved_dir: Bool  # directory-ness after resolving symlinks
    var link_target: String  # EvalSymlinks result for symlinks


struct Styles(Copyable, Movable):
    """CMP-FP-004."""

    var disabled_cursor: Style
    var cursor: Style
    var symlink: Style
    var directory: Style
    var file: Style
    var disabled_file: Style
    var disabled_selected: Style
    var permission: Style
    var selected: Style
    var file_size: Style
    var empty_directory: Style

    def __init__(out self) raises:
        self.disabled_cursor = Style().foreground(color("247"))
        self.cursor = Style().foreground(color("212"))
        self.symlink = Style().foreground(color("36"))
        self.directory = Style().foreground(color("99"))
        self.file = Style()
        self.disabled_file = Style().foreground(color("243"))
        self.disabled_selected = Style().foreground(color("247"))
        self.permission = Style().foreground(color("244"))
        self.selected = Style().foreground(color("212")).bold(True)
        self.file_size = (
            Style()
            .foreground(color("240"))
            .width(FILE_SIZE_WIDTH)
            .align_horizontal(RIGHT)
        )
        self.empty_directory = (
            Style().foreground(color("240")).padding_left(PADDING_LEFT)
        )


from tui.style.style import RIGHT


struct Filepicker(Movable):
    var path: String
    var current_directory: String
    var allowed_types: List[String]
    var show_permissions: Bool
    var show_size: Bool
    var show_hidden: Bool
    var dir_allowed: Bool
    var file_allowed: Bool
    var auto_height: Bool
    var cursor: String
    var styles: Styles
    var _files: List[Entry]
    var _selected: Int
    var _min: Int
    var _max: Int
    var _height: Int
    var _sel_stack: List[Int]
    var _min_stack: List[Int]
    var _max_stack: List[Int]

    def __init__(out self) raises:
        """CMP-FP-001."""
        self.path = String()
        self.current_directory = "."
        self.allowed_types = List[String]()
        self.show_permissions = True
        self.show_size = True
        self.show_hidden = False
        self.dir_allowed = False
        self.file_allowed = True
        self.auto_height = True
        self.cursor = ">"
        self.styles = Styles()
        self._files = List[Entry]()
        self._selected = 0
        self._min = 0
        self._max = 0
        self._height = 0
        self._sel_stack = List[Int]()
        self._min_stack = List[Int]()
        self._max_stack = List[Int]()

    def height(self) -> Int:
        return self._height

    def _bottom_idx(self, top: Int) -> Int:
        if self._height < 1:
            return top
        return top + self._height - 1

    def set_height(mut self, h: Int):
        self._height = h
        if self._max > h - 1:
            self._max = self._min + h - 1

    def window_size(mut self, h: Int):
        """CMP-FP-008."""
        if self.auto_height:
            self._height = h - MARGIN_BOTTOM
        self._max = self._bottom_idx(self._min)

    # -- directory listing (CMP-FP-005 .. CMP-FP-007) ---------------------------------

    def set_entries(mut self, raw: List[Entry]):
        """Store a listing: drop hidden entries unless `show_hidden`, sort
        directories first then by byte order."""
        var kept = List[Entry]()
        for e in raw:
            if not self.show_hidden and e.name.startswith("."):
                continue
            kept.append(e.copy())
        for i in range(1, len(kept)):
            var j = i
            while j > 0 and _before(kept[j], kept[j - 1]):
                var tmp = kept[j].copy()
                kept[j] = kept[j - 1].copy()
                kept[j - 1] = tmp^
                j -= 1
        self._files = kept^
        var b = self._bottom_idx(self._min)
        if b > self._max:
            self._max = b

    def highlighted_path(self) -> String:
        """CMP-FP-018."""
        if self._selected < 0 or self._selected >= len(self._files):
            return String()
        return go_join(self.current_directory, self._files[self._selected].name)

    def _can_select(self, name: String) -> Bool:
        if len(self.allowed_types) == 0:
            return True
        for t in self.allowed_types:
            if name.endswith(t):
                return True
        return False

    # -- selection reporting (CMP-FP-016) -----------------------------------------------------

    def _selection_kind_ok(self, key: String) -> Bool:
        if len(self._files) == 0 or key != "enter":
            return False
        var f = self._files[self._selected].copy()
        var is_dir = f.resolved_dir if f.is_symlink else f.is_dir
        return (not is_dir and self.file_allowed) or (is_dir and self.dir_allowed)

    def did_select_file(self, key: String) -> Tuple[Bool, String]:
        if (
            self._selection_kind_ok(key)
            and self.path != ""
            and self._can_select(self.path)
        ):
            return Tuple(True, self.path)
        return Tuple(False, String())

    def did_select_disabled_file(self, key: String) -> Tuple[Bool, String]:
        if (
            self._selection_kind_ok(key)
            and self.path != ""
            and not self._can_select(self.path)
        ):
            return Tuple(True, self.path)
        return Tuple(False, String())

    # -- input (CMP-FP-003, CMP-FP-009 .. CMP-FP-011) -------------------------------------------

    def update_key(mut self, key: String) -> Bool:
        """Returns True when `current_directory` must be re-read."""
        var n = len(self._files)
        if key == "g":
            self._selected = 0
            self._min = 0
            self._max = self._height - 1
        elif key == "G":
            self._selected = n - 1
            self._min = n - self._height
            self._max = n - 1
        elif key == "j" or key == "down" or key == "ctrl+n":
            self._selected += 1
            if self._selected >= n:
                self._selected = n - 1
            if self._selected > self._max:
                self._min += 1
                self._max += 1
        elif key == "k" or key == "up" or key == "ctrl+p":
            self._selected -= 1
            if self._selected < 0:
                self._selected = 0
            if self._selected < self._min:
                self._min -= 1
                self._max -= 1
        elif key == "J" or key == "pgdown":
            self._selected += self._height
            if self._selected >= n:
                self._selected = n - 1
            self._min += self._height
            self._max += self._height
            if self._max >= n:
                self._max = n - 1
                self._min = self._max - self._height
        elif key == "K" or key == "pgup":
            self._selected -= self._height
            if self._selected < 0:
                self._selected = 0
            self._min -= self._height
            self._max -= self._height
            if self._min < 0:
                self._min = 0
                self._max = self._min + self._height
        elif key == "h" or key == "backspace" or key == "left" or key == "esc":
            self.current_directory = go_dir(self.current_directory)
            if len(self._sel_stack) > 0:
                self._selected = self._sel_stack.pop()
                self._min = self._min_stack.pop()
                self._max = self._max_stack.pop()
            else:
                self._selected = 0
                self._min = 0
                self._max = self._height - 1
            return True
        elif key == "l" or key == "right" or key == "enter":
            if n == 0:
                return False
            var f = self._files[self._selected].copy()
            var is_dir = f.resolved_dir if f.is_symlink else f.is_dir
            if (not is_dir and self.file_allowed) or (is_dir and self.dir_allowed):
                if key == "enter":
                    self.path = go_join(self.current_directory, f.name)
            if not is_dir:
                return False
            self.current_directory = go_join(self.current_directory, f.name)
            self._sel_stack.append(self._selected)
            self._min_stack.append(self._min)
            self._max_stack.append(self._max)
            self._selected = 0
            self._min = 0
            self._max = self._height - 1
            return True
        return False

    # -- view (CMP-FP-012, CMP-FP-013) -------------------------------------------------------------

    def view(self) raises -> String:
        if len(self._files) == 0:
            return (
                self.styles.empty_directory.copy()
                .height(self._height)
                .max_height(self._height)
                .render(EMPTY_TEXT)
            )
        var out = String()
        var rows = 0
        for i in range(len(self._files)):
            if i < self._min or i > self._max:
                continue
            var f = self._files[i].copy()
            var size = humanize_bytes(f.size)
            var name = f.name
            var disabled = not self._can_select(name) and not f.is_dir
            if self._selected == i:
                var sel = String()
                if self.show_permissions:
                    sel += " " + f.mode
                if self.show_size:
                    var padded = size
                    while padded.byte_length() < FILE_SIZE_WIDTH:
                        padded = " " + padded.copy()
                    sel += padded
                sel += " " + name
                if f.is_symlink:
                    sel += " → " + f.link_target
                if disabled:
                    out += self.styles.disabled_cursor.copy().render(
                        self.cursor
                    ) + self.styles.disabled_selected.copy().render(sel)
                else:
                    out += self.styles.cursor.copy().render(
                        self.cursor
                    ) + self.styles.selected.copy().render(sel)
                out += "\n"
                rows += 1
                continue
            var style = self.styles.file.copy()
            if f.is_dir:
                style = self.styles.directory.copy()
            elif f.is_symlink:
                style = self.styles.symlink.copy()
            elif disabled:
                style = self.styles.disabled_file.copy()
            var fname = style.render(name)
            out += self.styles.cursor.copy().render(" ")
            if f.is_symlink:
                fname += " → " + f.link_target
            if self.show_permissions:
                out += " " + self.styles.permission.copy().render(f.mode)
            if self.show_size:
                out += self.styles.file_size.copy().render(size)
            out += " " + fname + "\n"
            rows += 1
        var i = rows + 1
        while i <= self._height:
            out += "\n"
            i += 1
        return out^


def _before(a: Entry, b: Entry) -> Bool:
    if a.is_dir == b.is_dir:
        return a.name < b.name
    return a.is_dir
