"""tui.log.caller: caller formatters (LOG-150 .. LOG-152)."""


def trim_caller_path(path: String, n: Int) -> String:
    """LOG-151: keep the last `n` `/`-separated segments. `n <= 0`, no `/`, or
    fewer than `n` segments returns the path unchanged; only `/` splits."""
    if n <= 0:
        return path
    var count = 0
    var i = path.byte_length() - 1
    while i >= 0:
        if Int(path.unsafe_ptr()[unsafe_offset=i]) == 0x2F:
            count += 1
            if count == n:
                return String(path[byte = i + 1 : path.byte_length()])
        i -= 1
    return path


def short_caller_formatter(file: String, line: Int, fn_name: String) -> String:
    """LOG-150: last two path segments, `:`, line."""
    return trim_caller_path(file, 2) + ":" + String(line)


def long_caller_formatter(file: String, line: Int, fn_name: String) -> String:
    """LOG-152: the full path, `:`, line."""
    return file + ":" + String(line)


comptime CALLER_SHORT: UInt8 = 0
comptime CALLER_LONG: UInt8 = 1
comptime CALLER_FIXED: UInt8 = 2


struct CallerFormatter(Copyable, Movable):
    """Closed replacement for upstream `CallerFormatter` (issue #124): a kind
    plus data. Short and long are the LOG-150/152 formatters; fixed reports
    constant text, even when empty. A new behaviour is a new kind."""

    var kind: UInt8
    var text: String

    def __init__(out self):
        self.kind = CALLER_SHORT
        self.text = String()

    def __init__(out self, kind: UInt8, text: String = ""):
        self.kind = kind
        self.text = text

    @staticmethod
    def short() -> Self:
        return Self(CALLER_SHORT)

    @staticmethod
    def long() -> Self:
        return Self(CALLER_LONG)

    @staticmethod
    def fixed(text: String) -> Self:
        return Self(CALLER_FIXED, text)

    def is_fixed(self) -> Bool:
        return self.kind == CALLER_FIXED

    def format(self, file: String, line: Int, fn_name: String = "") -> String:
        if self.kind == CALLER_FIXED:
            return self.text
        if self.kind == CALLER_LONG:
            return long_caller_formatter(file, line, fn_name)
        return short_caller_formatter(file, line, fn_name)
