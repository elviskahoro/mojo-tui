"""tui.log.defaultlog: the process-wide default logger and package-level
wrappers (LOG-170 .. LOG-175).

Mojo 1.2 has no global variables; the default logger lives in the stdlib's
named-global slot (`std.ffi._Global`), which creates it lazily, exactly once.
The first `default()` call builds a stderr logger with `report_timestamp=True`;
`set_default` replaces the value. LOG-145: every wrapper holds one process-wide
pthread mutex (itself in a named `_Global`, so no file-scope variable is
needed) while it touches the default logger, so concurrent set_default,
setters and log calls do not race. The sink keeps its own lock (LOG-142).
"""

from std.ffi import _Global, c_int, external_call
from std.os import abort
from std.reflection import call_location
from std.ffi import external_call

from tui.log.level import DEBUG, ERROR, FATAL, INFO, NO_LEVEL, WARN, Level
from tui.log.logger import Logger, Options, SINK_STDERR, split_location
from tui.log.value import Value, v_str
from tui.style.color import Profile


def _init_default() -> Logger:
    """LOG-170: stderr, `report_timestamp=True`, created at most once."""
    var o = Options()
    o.report_timestamp = True
    try:
        return Logger(SINK_STDERR, o)
    except e:
        # `Logger` only raises while building the default styles.
        abort("tui.log: cannot build the default logger: " + String(e))


comptime _DEFAULT = _Global["tui_log_default_logger", _init_default]


def _init_mutex() -> Int:
    var m = external_call["malloc", Int](64)  # >= sizeof(pthread_mutex_t)
    _ = external_call["pthread_mutex_init", c_int](m, Int(0))
    return m


comptime _MUTEX = _Global["tui_log_default_mutex", _init_mutex]


def _lock() raises:
    _ = external_call["pthread_mutex_lock", c_int](_MUTEX.get_or_create_ptr()[])


def _unlock() raises:
    _ = external_call["pthread_mutex_unlock", c_int](_MUTEX.get_or_create_ptr()[])


def _log_at(
    level: Level, msg: String, kvs: List[Value], file: String, line: Int
) raises:
    _lock()
    try:
        _current()[].log_at(level, v_str(msg), kvs, file, line)
    except e:
        _unlock()
        raise e^
    _unlock()


def _current() raises -> Pointer[mut=True, Logger, MutUntrackedOrigin]:
    return _DEFAULT.get_or_create_ptr()


def set_default(l: Logger) raises:
    """LOG-171: replace the default logger."""
    _lock()
    _current()[] = l.copy()
    _unlock()


def default() raises -> Logger:
    """LOG-170: the lazily created stderr logger (a handle: copies share
    the sink)."""
    _lock()
    var c = _current()[].copy()
    _unlock()
    return c^


def set_level(l: Level) raises:
    _lock()
    _current()[].set_level(l)
    _unlock()


def get_level() raises -> Level:
    _lock()
    var r = _current()[].get_level()
    _unlock()
    return r


def set_prefix(p: String) raises:
    _lock()
    _current()[].set_prefix(p)
    _unlock()


def get_prefix() raises -> String:
    _lock()
    var r = _current()[].get_prefix()
    _unlock()
    return r^


def set_formatter(f: Int) raises:
    _lock()
    _current()[].set_formatter(f)
    _unlock()


def set_report_timestamp(b: Bool) raises:
    _lock()
    _current()[].set_report_timestamp(b)
    _unlock()


def set_report_caller(b: Bool) raises:
    _lock()
    _current()[].set_report_caller(b)
    _unlock()


def set_color_profile(p: Profile) raises:
    _lock()
    _current()[].set_color_profile(p)
    _unlock()


def with_fields(fields: List[Value]) raises -> Logger:
    _lock()
    var r = _current()[].with_fields(fields)
    _unlock()
    return r^


def with_prefix(prefix: String) raises -> Logger:
    _lock()
    var r = _current()[].with_prefix(prefix)
    _unlock()
    return r^


@always_inline
def log(level: Level, msg: String, kvs: List[Value] = List[Value]()) raises:
    var loc = split_location(String(call_location()))
    _log_at(level, msg, kvs, loc[0], loc[1])


@always_inline
def debug(msg: String, kvs: List[Value] = List[Value]()) raises:
    var loc = split_location(String(call_location()))
    _log_at(DEBUG, msg, kvs, loc[0], loc[1])


@always_inline
def info(msg: String, kvs: List[Value] = List[Value]()) raises:
    var loc = split_location(String(call_location()))
    _log_at(INFO, msg, kvs, loc[0], loc[1])


@always_inline
def warn(msg: String, kvs: List[Value] = List[Value]()) raises:
    var loc = split_location(String(call_location()))
    _log_at(WARN, msg, kvs, loc[0], loc[1])


@always_inline
def error(msg: String, kvs: List[Value] = List[Value]()) raises:
    var loc = split_location(String(call_location()))
    _log_at(ERROR, msg, kvs, loc[0], loc[1])


@always_inline
def print(msg: String, kvs: List[Value] = List[Value]()) raises:
    var loc = split_location(String(call_location()))
    _log_at(NO_LEVEL, msg, kvs, loc[0], loc[1])


@always_inline
def fatal(msg: String, kvs: List[Value] = List[Value]()) raises:
    """LOG-175: log, then exit with status 1."""
    var loc = split_location(String(call_location()))
    _log_at(FATAL, msg, kvs, loc[0], loc[1])
    var _ = external_call["exit", Int](1)
