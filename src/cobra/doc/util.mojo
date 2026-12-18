"""tui.cobra.doc.util: the shared pieces of the doc generators
(doc/util.go and the cross-generator environment).

- `force_multi_line` is util.go's workaround for the yaml lib's long-string
  handling (COB-394): strings longer than 60 bytes without a newline get a
  trailing `\n`.
- `DocEnv` carries what Mojo 1.2 cannot observe itself: the wall clock
  (`std.time` is monotonic only, so every date a doc generator renders is
  supplied by the caller) and the raw `SOURCE_DATE_EPOCH` string (COB-393:
  cobra reads the environment inside `fillHeader`; the port keeps the env
  read at the caller's edge).
- `DocFile` is one output of a tree generator: the basename cobra derives
  from `CommandPath`, the dir-joined path the file prepender receives, and
  the rendered bytes. Tree generators return lists of these instead of
  writing to disk so the golden tests can compare them in memory.
"""

from tui.cobra.doc.gotime import GoTime


def force_multi_line(s: String) -> String:
    """util.go `forceMultiLine`: append a newline to strings longer than 60
    bytes that do not already contain one (COB-394)."""
    if s.byte_length() > 60 and s.find("\n").or_else(-1) < 0:
        return s + "\n"
    return s


struct DocEnv(Copyable, ImplicitlyCopyable, Movable):
    """The caller-supplied environment the doc generators render with."""

    var now: GoTime
    var source_date_epoch: String

    def __init__(out self, now: GoTime, source_date_epoch: String = ""):
        self.now = now
        self.source_date_epoch = source_date_epoch


struct DocFile(Copyable, ImplicitlyCopyable, Movable):
    """One file a tree generator produces (GenManTree and friends write
    these to disk upstream; the port returns them)."""

    var name: String
    var path: String
    var content: String

    def __init__(out self, name: String, path: String, content: String):
        self.name = name
        self.path = path
        self.content = content


def path_join(dir: String, name: String) -> String:
    """`filepath.Join(dir, name)` for the doc generators' inputs (a possibly
    empty dir and a clean basename)."""
    if dir == "":
        return name
    if dir.endswith("/"):
        return dir + name
    return dir + "/" + name


def path_base(p: String) -> String:
    """`filepath.Base` for the paths the doc generators see."""
    if p == "":
        return "."
    var s = p
    while s.byte_length() > 1 and s.endswith("/"):
        var cut = String(s[byte = 0 : s.byte_length() - 1])
        s = cut^
    var i = s.rfind("/").or_else(-1)
    if i < 0:
        return s
    return String(s[byte = i + 1 : s.byte_length()])


def replace_all(s: String, old: String, new: String) -> String:
    """`strings.ReplaceAll`."""
    return s.replace(old, new)
