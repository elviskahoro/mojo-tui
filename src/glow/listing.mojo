"""tui.glow.listing: directory browsing state and pager search.

The filesystem walk itself (listdir recursion) lives here over injected
directory data like huh's filepicker, so sorting/filtering/search are
pure and testable; the CLI glue supplies real `listdir` snapshots.
"""

from std.os.path import isdir


struct DocEntry(Copyable, Movable):
    var path: String  # full path from the walked root
    var title: String  # first H1 when read, else the file name

    def __init__(out self, path: String, title: String):
        self.path = path.copy()
        self.title = title.copy()


def entry_title(path: String, lines: List[String]) -> String:
    """GLOW-011: display title — the first `# Heading`, else file name."""
    for ln in lines:
        var line = String(ln)
        if line.startswith("# "):
            var t = String(String(line[byte=2:]).strip())
            # Setext-style markers and trailing hashes are not title text.
            while t.endswith("#"):
                t = String(String(t[byte = 0 : t.byte_length() - 1]).strip())
            if t.byte_length() > 0:
                return t^
        if (
            line.byte_length() > 0
            and not line.startswith("#")
            and line.strip() != "---"
        ):
            break
    var slash = path.rfind("/").or_else(-1)
    if slash >= 0:
        return String(path[byte = slash + 1 :])
    return path.copy()


def sort_entries(mut entries: List[DocEntry]):
    """GLOW-012: stable sort by path (`ui.sortMarkdowns` by Note)."""
    for a in range(1, len(entries)):
        var key = entries[a].copy()
        var b = a - 1
        while b >= 0 and entries[b].path > key.path:
            entries[b + 1] = entries[b].copy()
            b -= 1
        entries[b + 1] = key^


def filter_entries(entries: List[DocEntry], query: String) -> List[DocEntry]:
    """GLOW-013: case-insensitive substring filter over path and title."""
    var out = List[DocEntry]()
    if query.byte_length() == 0:
        for e in entries:
            out.append(e.copy())
        return out^
    var needle = query.lower()
    for e in entries:
        if needle in e.path.lower() or needle in e.title.lower():
            out.append(e.copy())
    return out^


def collect_markdown(
    root: String,
    dirs: Dict[String, List[String]],
    show_all: Bool,
) raises -> List[DocEntry]:
    """GLOW-014: flatten a `listdir` snapshot into markdown entries.

    `dirs` maps directory path -> entry names (the glue fills it with
    real listings). Hidden files/directories (leading `.`) are skipped
    unless `show_all`; `.git` is always skipped. Non-markdown files are
    included only when `show_all` (upstream shows code files then)."""
    var out = List[DocEntry]()
    var stack = List[String]()
    stack.append(root)
    var seen = 0
    while seen < len(stack) and seen < 512:
        var dir = stack[seen]
        seen += 1
        if dir not in dirs:
            continue
        for name in dirs[dir]:
            var n = String(name)
            var full = dir + "/" + n if dir != "/" else "/" + n
            var hidden = n.startswith(".")
            if hidden and not show_all:
                continue
            if n == ".git":
                continue
            if _is_dir_in(dirs, full):
                stack.append(full)
            elif show_all or _has_md_extension(n):
                out.append(DocEntry(full, n))
    sort_entries(out)
    return out^


def _is_dir_in(dirs: Dict[String, List[String]], path: String) -> Bool:
    return path in dirs


def _has_md_extension(name: String) -> Bool:
    var dot = name.rfind(".").or_else(-1)
    if dot < 0:
        return False
    var ext = String(name[byte=dot:]).lower()
    return (
        ext == ".md"
        or ext == ".mdown"
        or ext == ".mkdn"
        or ext == ".mkd"
        or ext == ".markdown"
    )


def find_next_line(lines: List[String], query: String, from_line: Int) -> Int:
    """GLOW-015: pager search — first line at/after `from_line` containing
    `query` (case-insensitive), wrapping once; -1 when absent."""
    if query.byte_length() == 0 or len(lines) == 0:
        return -1
    var needle = query.lower()
    var start = min(max(from_line, 0), len(lines) - 1)
    for off in range(len(lines)):
        var i = (start + off) % len(lines)
        if needle in String(lines[i]).lower():
            return i
    return -1


def is_directory(path: String) -> Bool:
    try:
        return isdir(path)
    except:
        return False
