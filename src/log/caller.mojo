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
