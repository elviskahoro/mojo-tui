"""tui.log.level: severity levels (LOG-001 .. LOG-005)."""

from tui.gocompat import go_quote


@fieldwise_init
struct Level(Comparable, Copyable, ImplicitlyCopyable, Movable, Writable):
    """Integer severity; custom levels are any other integer (LOG-008)."""

    var value: Int

    def __eq__(self, other: Self) -> Bool:
        return self.value == other.value

    def __lt__(self, other: Self) -> Bool:
        return self.value < other.value

    def __le__(self, other: Self) -> Bool:
        return self.value <= other.value

    def __gt__(self, other: Self) -> Bool:
        return self.value > other.value

    def __ge__(self, other: Self) -> Bool:
        return self.value >= other.value

    def __ne__(self, other: Self) -> Bool:
        return self.value != other.value

    def write_to[W: Writer](self, mut writer: W):
        writer.write(self.name())

    def name(self) -> String:
        """LOG-003: `debug`/`info`/`warn`/`error`/`fatal`, else ""."""
        if self.value == -4:
            return "debug"
        if self.value == 0:
            return "info"
        if self.value == 4:
            return "warn"
        if self.value == 8:
            return "error"
        if self.value == 12:
            return "fatal"
        return ""


comptime DEBUG = Level(-4)
comptime INFO = Level(0)
comptime WARN = Level(4)
comptime ERROR = Level(8)
comptime FATAL = Level(12)
# Internal level used by print/printf: passes every filter, no badge (LOG-009).
comptime NO_LEVEL = Level(9223372036854775807)


def _lower(s: String) -> String:
    var out = String()
    for i in range(s.byte_length()):
        var c = Int(s.unsafe_ptr()[unsafe_offset=i])
        if c >= 0x41 and c <= 0x5A:
            c += 32
        out += chr(c)
    return out


def parse_level(s: String) raises -> Level:
    """LOG-004/005: case-insensitive; otherwise `invalid level: "<input>"`."""
    var l = _lower(s)
    if l == "debug":
        return DEBUG
    if l == "info":
        return INFO
    if l == "warn":
        return WARN
    if l == "error":
        return ERROR
    if l == "fatal":
        return FATAL
    raise Error("invalid level: " + go_quote(s))
