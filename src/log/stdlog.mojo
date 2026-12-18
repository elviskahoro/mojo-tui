"""tui.log.stdlog: the std-lib log adapter (LOG-180 .. LOG-188)."""

from tui.log.level import DEBUG, ERROR, INFO, WARN, Level
from std.reflection import call_location

from tui.log.logger import Logger, split_location
from tui.log.value import Value, v_str


def _trim_space(s: String) -> String:
    var a = 0
    var b = s.byte_length()
    while a < b and _is_ws(Int(s.unsafe_ptr()[unsafe_offset=a])):
        a += 1
    while b > a and _is_ws(Int(s.unsafe_ptr()[unsafe_offset=b - 1])):
        b -= 1
    return String(s[byte=a:b])


def _is_ws(c: Int) -> Bool:
    return c == 0x20 or (c >= 0x09 and c <= 0x0D)


struct StdLogWriter(Movable):
    """Turns each written chunk into one record. `force_level` of None means
    detect the level from a case-sensitive prefix (LOG-185: Go's zero options
    forced Info; here None is "detect" and `Level(0)` forces Info)."""

    var logger: Logger
    var has_force: Bool
    var force_level: Level

    def __init__(out self, var logger: Logger):
        self.logger = logger^
        self.has_force = False
        self.force_level = INFO

    def __init__(out self, var logger: Logger, force: Level):
        self.logger = logger^
        self.has_force = True
        self.force_level = force

    @always_inline
    def write(mut self, data: String) raises -> Int:
        """LOG-187: the caller element is the user's write call site.
        LOG-180/186: strip exactly one trailing newline; returns the full
        byte length and never raises to the caller for log content."""
        var loc = split_location(String(call_location()))
        var n = data.byte_length()
        var text = data
        if data.endswith("\n"):
            text = String(data[byte = 0 : n - 1])
        if self.has_force:
            # LOG-183; LOG-184 deviation: Fatal and custom levels log at
            # that level instead of being dropped.
            self.logger.log_at(
                self.force_level, v_str(text), List[Value](), loc[0], loc[1]
            )
            return n
        var level = INFO
        var msg = text
        if text.startswith("DEBUG"):
            level = DEBUG
            msg = _trim_space(String(text[byte = 5 : text.byte_length()]))
        elif text.startswith("INFO"):
            level = INFO
            msg = _trim_space(String(text[byte = 4 : text.byte_length()]))
        elif text.startswith("WARN"):
            level = WARN
            msg = _trim_space(String(text[byte = 4 : text.byte_length()]))
        elif text.startswith("ERROR"):
            level = ERROR
            msg = _trim_space(String(text[byte = 5 : text.byte_length()]))
        elif text.startswith("ERR"):
            level = ERROR
            msg = _trim_space(String(text[byte = 3 : text.byte_length()]))
        self.logger.log_at(level, v_str(msg), List[Value](), loc[0], loc[1])
        return n
