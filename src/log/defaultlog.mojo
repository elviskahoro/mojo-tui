"""tui.log.defaultlog: the process-wide default logger and package-level
wrappers (LOG-170 .. LOG-175).

Mojo 1.2 has no global variables; the default logger lives in the stdlib's
named-global slot (`std.ffi._Global`), which creates it lazily, exactly once.
The first `default()` call builds a stderr logger with `report_timestamp=True`;
`set_default` replaces the value. Replacement is not atomic across threads
(LOG-145 is not met yet).
"""

from std.ffi import _Global
from std.os import abort

from tui.log.level import Level
from tui.log.logger import Logger, Options, SINK_STDERR
from tui.log.value import Value, v_str
from tui.style.color import Profile


def _init_default() -> Logger:
    """LOG-170: stderr, `report_timestamp=True`, created at most once."""
    var o = Options()
    o.report_timestamp = True
    try:
        return Logger(SINK_STDERR, o^)
    except e:
        # `Logger` only raises while building the default styles.
        abort("tui.log: cannot build the default logger: " + String(e))


comptime _DEFAULT = _Global["tui_log_default_logger", _init_default]


def _current() raises -> Pointer[mut=True, Logger, MutUntrackedOrigin]:
    return _DEFAULT.get_or_create_ptr()


def set_default(l: Logger) raises:
    """LOG-171: replace the default logger."""
    _current()[] = l.copy()


def default() raises -> Logger:
    """LOG-170: the lazily created stderr logger (a handle: copies share
    the sink)."""
    return _current()[].copy()


def set_level(l: Level) raises:
    _current()[].set_level(l)


def get_level() raises -> Level:
    return _current()[].get_level()


def set_prefix(p: String) raises:
    _current()[].set_prefix(p)


def get_prefix() raises -> String:
    return _current()[].get_prefix()


def set_formatter(f: Int) raises:
    _current()[].set_formatter(f)


def set_report_timestamp(b: Bool) raises:
    _current()[].set_report_timestamp(b)


def set_report_caller(b: Bool) raises:
    _current()[].set_report_caller(b)


def set_color_profile(p: Profile) raises:
    _current()[].set_color_profile(p)


def with_fields(fields: List[Value]) raises -> Logger:
    return _current()[].with_fields(fields)


def with_prefix(prefix: String) raises -> Logger:
    return _current()[].with_prefix(prefix)


def log(level: Level, msg: String, kvs: List[Value] = List[Value]()) raises:
    _current()[].log(level, v_str(msg), kvs)


def debug(msg: String, kvs: List[Value] = List[Value]()) raises:
    _current()[].debug(msg, kvs)


def info(msg: String, kvs: List[Value] = List[Value]()) raises:
    _current()[].info(msg, kvs)


def warn(msg: String, kvs: List[Value] = List[Value]()) raises:
    _current()[].warn(msg, kvs)


def error(msg: String, kvs: List[Value] = List[Value]()) raises:
    _current()[].error(msg, kvs)


def print(msg: String, kvs: List[Value] = List[Value]()) raises:
    _current()[].print(msg, kvs)


def fatal(msg: String, kvs: List[Value] = List[Value]()) raises:
    """LOG-175: log, then exit with status 1."""
    _current()[].fatal(msg, kvs)
