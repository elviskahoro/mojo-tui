"""tui.log.logger: levels, options, record assembly and the three
formatters (spec 05 §4.1-§4.6, issue W5.1).

Scope of this slice: leveled filtering, `Options`, the shared sink, record
assembly in upstream order, and the Text, JSON and logfmt formatters.
Fields/sub-loggers beyond `with_fields`/`with_prefix`, locking, caller
capture, the global logger and the std-lib/slog adapters belong to W5.2.
"""

from std.ffi import c_int, external_call
from std.memory import ArcPointer
from std.reflection import call_location
from std.ffi import external_call
from tui.tea.ffi import wall_ns

from tui.gocompat import GoTime, days_from_civil, go_time_format_rfc3339nano
from tui.gocompat.gotime import go_time_is_zero
from tui.style import Style, Profile, color, detect_profile, profile_write
from tui.style.color import PROFILE_NOTTY, PROFILE_TRUECOLOR
from tui.term.tty import write_fd
from tui.log.caller import CallerFormatter
from tui.log.encode import (
    drop_invalid_bytes,
    escape_text,
    json_string,
    logfmt_key,
    logfmt_value,
    needs_quoting,
)
from tui.log.level import DEBUG, ERROR, FATAL, INFO, NO_LEVEL, WARN, Level
from tui.log.timefmt import civil_from_days, go_time_format
from tui.log.value import (
    K_LEVEL,
    K_NONE,
    K_STR,
    K_TIME,
    Value,
    v_err,
    v_level,
    v_str,
    v_time,
)

comptime DEFAULT_TIME_FORMAT = "2006/01/02 15:04:05"

comptime TEXT = 0
comptime JSON = 1
comptime LOGFMT = 2

comptime _MUTEX_BYTES = 64  # >= sizeof(pthread_mutex_t) on Linux and macOS

comptime SINK_BUFFER = 0
comptime SINK_STDOUT = 1
comptime SINK_STDERR = 2
comptime SINK_DISCARD = 3


# ---------------------------------------------------------------------------
# Styles (LOG-061, LOG-089)
# ---------------------------------------------------------------------------


struct Styles(Copyable, Movable):
    """Text formatter styles. `levels`/`keys`/`values` are association lists
    (Mojo has no Dict[Int, Style] we rely on here; lookups are by linear scan)."""

    var timestamp: Style
    var caller: Style
    var prefix: Style
    var message: Style
    var key: Style
    var value: Style
    var separator: Style
    var level_ids: List[Int]
    var level_styles: List[Style]
    var key_names: List[String]
    var key_styles: List[Style]
    var value_names: List[String]
    var value_styles: List[Style]

    def __init__(out self):
        self.timestamp = Style()
        self.caller = Style()
        self.prefix = Style()
        self.message = Style()
        self.key = Style()
        self.value = Style()
        self.separator = Style()
        self.level_ids = List[Int]()
        self.level_styles = List[Style]()
        self.key_names = List[String]()
        self.key_styles = List[Style]()
        self.value_names = List[String]()
        self.value_styles = List[Style]()

    def set_level_style(mut self, level: Int, style: Style):
        for i in range(len(self.level_ids)):
            if self.level_ids[i] == level:
                self.level_styles[i] = style.copy()
                return
        self.level_ids.append(level)
        self.level_styles.append(style.copy())

    def remove_level_style(mut self, level: Int):
        var ids = List[Int]()
        var sts = List[Style]()
        for i in range(len(self.level_ids)):
            if self.level_ids[i] != level:
                ids.append(self.level_ids[i])
                sts.append(self.level_styles[i].copy())
        self.level_ids = ids^
        self.level_styles = sts^

    def has_level_style(self, level: Int) -> Bool:
        for i in range(len(self.level_ids)):
            if self.level_ids[i] == level:
                return True
        return False

    def level_style(self, level: Int) -> Style:
        for i in range(len(self.level_ids)):
            if self.level_ids[i] == level:
                return self.level_styles[i].copy()
        return Style()

    def set_key_style(mut self, name: String, style: Style):
        for i in range(len(self.key_names)):
            if self.key_names[i] == name:
                self.key_styles[i] = style.copy()
                return
        self.key_names.append(name)
        self.key_styles.append(style.copy())

    def set_value_style(mut self, name: String, style: Style):
        for i in range(len(self.value_names)):
            if self.value_names[i] == name:
                self.value_styles[i] = style.copy()
                return
        self.value_names.append(name)
        self.value_styles.append(style.copy())

    def key_style_for(self, name: String) -> Style:
        for i in range(len(self.key_names)):
            if self.key_names[i] == name:
                return self.key_styles[i].copy()
        return self.key.copy()

    def has_value_style(self, name: String) -> Bool:
        for i in range(len(self.value_names)):
            if self.value_names[i] == name:
                return True
        return False

    def value_style_for(self, name: String) -> Style:
        for i in range(len(self.value_names)):
            if self.value_names[i] == name:
                return self.value_styles[i].copy()
        return self.value.copy()


def default_styles() raises -> Styles:
    """LOG-061/089: badges are uppercase names, bold, width 5, ANSI-256
    foreground 63/86/192/204/134; key, separator, caller faint, prefix bold+faint."""
    var s = Styles()
    s.caller = Style().faint(True)
    s.prefix = Style().bold(True).faint(True)
    s.key = Style().faint(True)
    s.separator = Style().faint(True)
    s.set_level_style(
        DEBUG.value,
        Style().set_string("DEBUG").bold(True).width(5).foreground(color("63")),
    )
    s.set_level_style(
        INFO.value,
        Style().set_string("INFO").bold(True).width(5).foreground(color("86")),
    )
    s.set_level_style(
        WARN.value,
        Style().set_string("WARN").bold(True).width(5).foreground(color("192")),
    )
    s.set_level_style(
        ERROR.value,
        Style().set_string("ERROR").bold(True).width(5).foreground(color("204")),
    )
    s.set_level_style(
        FATAL.value,
        Style().set_string("FATAL").bold(True).width(5).foreground(color("134")),
    )
    return s^


# ---------------------------------------------------------------------------
# Sink and options
# ---------------------------------------------------------------------------


struct Sink(Movable):
    """The output shared by a logger and all its sub-loggers (LOG-134).
    `SINK_BUFFER` accumulates into `buf` (tests, capture)."""

    var kind: Int
    var buf: String
    var _lock: Int  # address of a malloc'd pthread_mutex_t (pinned, LOG-142)

    def __init__(out self, kind: Int):
        self.kind = kind
        self.buf = String()
        self._lock = external_call["malloc", Int](_MUTEX_BYTES)
        _ = external_call["pthread_mutex_init", c_int](self._lock, Int(0))

    def __deinit__(deinit self):
        _ = external_call["pthread_mutex_destroy", c_int](self._lock)
        # The 64-byte mutex is deliberately not freed: declaring the libc
        # `free` extern here conflicts with the stdlib's own declaration
        # in any binary that also uses `print` (docs/learnings.md).
        pass

    def lock(self):
        _ = external_call["pthread_mutex_lock", c_int](self._lock)

    def unlock(self):
        _ = external_call["pthread_mutex_unlock", c_int](self._lock)


def now_utc(t: GoTime) -> GoTime:
    """LOG-032: convert to UTC (offset folded into the civil date)."""
    var days = days_from_civil(t.year, t.month, t.day)
    var secs = t.hour * 3600 + t.minute * 60 + t.second - t.offset
    days += secs // 86400
    secs = secs % 86400
    var c = civil_from_days(days)
    return GoTime(
        c[0], c[1], c[2], secs // 3600, (secs % 3600) // 60, secs % 60, t.nanos, 0
    )


comptime TIME_NOW: UInt8 = 0
comptime TIME_FIXED: UInt8 = 1
comptime TIME_UTC: UInt8 = 2


struct TimeFunction(Copyable, Movable):
    """Closed replacement for upstream `TimeFunction` (issue #124): `now`
    reads the wall clock, `fixed` returns a constant, `utc` converts the
    result of the base clock to UTC (LOG-032). `utc_of_fixed` keeps a fixed
    time as the base of a `utc` function."""

    var kind: UInt8
    var t: GoTime
    var has_fixed: Bool

    def __init__(out self):
        self.kind = TIME_NOW
        self.t = GoTime(1, 1, 1, 0, 0, 0, 0, 0)
        self.has_fixed = False

    @staticmethod
    def now() -> Self:
        return Self()

    @staticmethod
    def fixed(t: GoTime) -> Self:
        var r = Self()
        r.kind = TIME_FIXED
        r.t = t
        r.has_fixed = True
        return r^

    @staticmethod
    def utc() -> Self:
        var r = Self()
        r.kind = TIME_UTC
        return r^

    def as_utc(self) -> Self:
        """The same base clock, reported in UTC."""
        var r = self.copy()
        r.kind = TIME_UTC
        return r^

    def is_utc(self) -> Bool:
        return self.kind == TIME_UTC

    def eval(self) -> GoTime:
        var t = _stamp_now()
        if self.has_fixed:
            t = self.t
        if self.kind == TIME_UTC:
            return now_utc(t)
        return t


struct Options(Copyable, Movable):
    """LOG-020: defaults are level Info, no prefix, no timestamp/caller,
    short caller formatter, Text formatter."""

    var level: Level
    var prefix: String
    var report_timestamp: Bool
    var report_caller: Bool
    var time_format: String
    var time_fn: TimeFunction  # replaces `TimeFunction`
    var caller_fn: CallerFormatter  # replaces `CallerFormatter`
    var caller_file: String  # reported location (no stack capture yet)
    var caller_line: Int
    var formatter: Int
    var fields: List[Value]
    # LOG-050: reserved key names ("" = default time/level/caller/prefix/msg).
    var timestamp_key: String
    var level_key: String
    var caller_key: String
    var prefix_key: String
    var message_key: String

    def __init__(out self):
        self.level = INFO
        self.prefix = String()
        self.report_timestamp = False
        self.report_caller = False
        self.time_format = String()
        self.time_fn = TimeFunction()
        self.caller_fn = CallerFormatter()
        self.caller_file = String()
        self.caller_line = 0
        self.formatter = TEXT
        self.fields = List[Value]()
        self.timestamp_key = String()
        self.level_key = String()
        self.caller_key = String()
        self.prefix_key = String()
        self.message_key = String()


# ---------------------------------------------------------------------------
# Logger
# ---------------------------------------------------------------------------


def split_location(loc: String) raises -> Tuple[String, Int]:
    """`file:line:col` -> (file, line)."""
    var parts = loc.split(":")
    var n = len(parts)
    if n < 3:
        return Tuple(loc, 0)
    var file = String()
    for i in range(n - 2):
        if i > 0:
            file += ":"
        file += String(parts[i])
    return Tuple(file, Int(String(parts[n - 2])))


def _stamp_now() -> GoTime:
    """The wall clock as UTC (CMP/LOG-160). Local time zones need a zone
    database, which `GoTime` does not carry, so records are stamped in UTC."""
    var ns = wall_ns()
    var secs = ns // 1_000_000_000
    var nanos = ns % 1_000_000_000
    var days = secs // 86400
    var rem = secs % 86400
    var c = civil_from_days(days + 719162)  # days from 0001-01-01 to 1970-01-01
    return GoTime(c[0], c[1], c[2], rem // 3600, (rem % 3600) // 60, rem % 60, nanos, 0)


@fieldwise_init
struct Record(Copyable, Movable):
    """The slog record handed to `Logger.handle` (spec 05 §3.7)."""

    var time: GoTime
    var level: Level
    var message: String
    var attrs: List[Value]


struct Logger(Copyable, Movable):
    """A cheap handle: configuration is by value (sub-loggers snapshot it,
    LOG-133), the sink is shared (LOG-134)."""

    var sink: ArcPointer[Sink]
    var level: Level
    var prefix: String
    var report_timestamp: Bool
    var report_caller: Bool
    var time_format: String
    var time_fn: TimeFunction
    var caller_fn: CallerFormatter
    var caller_file: String
    var caller_line: Int
    var formatter: Int
    var fields: List[Value]
    var styles: Styles
    var profile: Profile
    var discard: Bool
    var kt: String
    var kl: String
    var kc: String
    var kp: String
    var km: String

    def __init__(out self, kind: Int, opts: Options) raises:
        self.sink = ArcPointer(Sink(kind))
        self.level = opts.level
        self.prefix = opts.prefix
        self.report_timestamp = opts.report_timestamp
        self.report_caller = opts.report_caller
        self.time_format = (
            opts.time_format if opts.time_format != "" else DEFAULT_TIME_FORMAT
        )
        self.time_fn = opts.time_fn.copy()
        self.caller_fn = opts.caller_fn.copy()
        self.caller_file = opts.caller_file
        self.caller_line = opts.caller_line
        self.formatter = opts.formatter
        self.fields = opts.fields.copy()
        self.kt = opts.timestamp_key if opts.timestamp_key != "" else "time"
        self.kl = opts.level_key if opts.level_key != "" else "level"
        self.kc = opts.caller_key if opts.caller_key != "" else "caller"
        self.kp = opts.prefix_key if opts.prefix_key != "" else "prefix"
        self.km = opts.message_key if opts.message_key != "" else "msg"
        self.styles = default_styles()
        # LOG-025: detect from the descriptor and environment; a capture
        # buffer is not a tty, so ANSI is stripped.
        self.profile = PROFILE_NOTTY
        if kind == SINK_STDOUT:
            self.profile = detect_profile(1)
        elif kind == SINK_STDERR:
            self.profile = detect_profile(2)
        self.discard = kind == SINK_DISCARD

    # -- configuration (LOG-026, LOG-030) ----------------------------------

    def set_output(mut self, kind: Int) raises:
        """Point the logger (and its sub-loggers) at another sink kind;
        the colour profile is re-detected for that descriptor."""
        self.sink[].lock()
        self.sink[].kind = kind
        self.sink[].unlock()
        self.profile = PROFILE_NOTTY
        if kind == SINK_STDOUT:
            self.profile = detect_profile(1)
        elif kind == SINK_STDERR:
            self.profile = detect_profile(2)
        self.discard = kind == SINK_DISCARD

    def reset_output(mut self) raises:
        """LOG-027: Go `SetOutput(nil)` resets the output to stderr."""
        self.set_output(SINK_STDERR)

    def set_level(mut self, l: Level):
        self.level = l

    def get_level(self) -> Level:
        return self.level

    def set_prefix(mut self, p: String):
        self.prefix = p

    def get_prefix(self) -> String:
        return self.prefix

    def set_report_timestamp(mut self, b: Bool):
        self.report_timestamp = b

    def set_report_caller(mut self, b: Bool):
        self.report_caller = b

    def set_color_profile(mut self, p: Profile):
        self.profile = p

    def set_formatter(mut self, f: Int):
        self.formatter = f

    def set_styles(mut self, s: Styles):
        self.styles = s.copy()

    def reset_styles(mut self) raises:
        """LOG-029: `set_styles(None)` installs the defaults."""
        self.styles = default_styles()

    def set_time_format(mut self, f: String):
        self.time_format = f

    def set_fixed_time(mut self, t: GoTime):
        var u = self.time_fn.is_utc()
        self.time_fn = TimeFunction.fixed(t)
        if u:
            self.time_fn = self.time_fn.as_utc()

    def set_caller_text(mut self, text: String):
        self.caller_fn = CallerFormatter.fixed(text)

    def output(self) -> String:
        """Everything written so far (buffer sink only)."""
        return self.sink[].buf

    # -- derivation (LOG-130, LOG-133, LOG-136) ----------------------------

    def with_fields(self, fields: List[Value]) -> Logger:
        var c = self.copy()
        for i in range(len(fields)):
            c.fields.append(fields[i])
        return c^

    # -- slog handler surface (LOG-190 .. LOG-195) -----------------------

    def handle(mut self, record: Record) raises:
        """LOG-191: re-check enabled, attrs become fields in order, the
        record time goes through the time conversion, no location means no
        caller."""
        if not self.enabled(record.level):
            return
        var rec = self._assemble(
            record.level,
            v_str(record.message),
            record.attrs,
            record.time,
            True,
        )
        var out = self._format(rec)
        self._write(out)

    def with_attrs(self, attrs: List[Value]) -> Logger:
        """LOG-193: same as `with_fields`."""
        return self.with_fields(attrs)

    def with_group(self, name: String) -> Logger:
        """LOG-194/195: only the prefix changes (`prefix.name`)."""
        var c = self.copy()
        if c.prefix == "":
            c.prefix = name
        else:
            c.prefix = c.prefix + "." + name
        return c^

    def with_prefix(self, prefix: String) -> Logger:
        var c = self.copy()
        c.prefix = prefix
        return c^

    # -- emitting ----------------------------------------------------------

    def enabled(self, level: Level) -> Bool:
        return level >= self.level

    def log_at(
        mut self,
        level: Level,
        msg: Value,
        kvs: List[Value],
        file: String,
        line: Int,
    ) raises:
        """LOG-006 filter, LOG-028 discard short-circuit, then one write. An
        empty `file` means "no known location" (no caller element). Helpers
        attribute their line to their own caller by passing
        `call_location[inline_count=N]()` here (LOG-155/156)."""
        if self.discard or level < self.level:
            return
        var rec = self._assemble(level, msg, kvs, None, False, file, line)
        var out = self._format(rec)
        self._write(out)

    @always_inline
    def log(mut self, level: Level, msg: Value, kvs: List[Value]) raises:
        """Log at `level`; the caller element is the user's call site
        (LOG-154)."""
        var loc = split_location(String(call_location()))
        self.log_at(level, msg, kvs, loc[0], loc[1])

    @always_inline
    def logf(
        mut self, level: Level, fmt: String, args: List[String] = List[String]()
    ) raises:
        """LOG-054: format first (`%s`/`%v`/`%d` take the next arg, `%%` is a
        percent), then log the result as the message with no fields. The level
        is checked before formatting (output-identical optimization)."""
        if self.discard or level < self.level:
            return
        var loc = split_location(String(call_location()))
        self.log_at(level, v_str(_sprintf(fmt, args)), List[Value](), loc[0], loc[1])

    @always_inline
    def debug(mut self, msg: String, kvs: List[Value] = List[Value]()) raises:
        var loc = split_location(String(call_location()))
        self.log_at(DEBUG, v_str(msg), kvs, loc[0], loc[1])

    @always_inline
    def info(mut self, msg: String, kvs: List[Value] = List[Value]()) raises:
        var loc = split_location(String(call_location()))
        self.log_at(INFO, v_str(msg), kvs, loc[0], loc[1])

    @always_inline
    def warn(mut self, msg: String, kvs: List[Value] = List[Value]()) raises:
        var loc = split_location(String(call_location()))
        self.log_at(WARN, v_str(msg), kvs, loc[0], loc[1])

    @always_inline
    def error(mut self, msg: String, kvs: List[Value] = List[Value]()) raises:
        var loc = split_location(String(call_location()))
        self.log_at(ERROR, v_str(msg), kvs, loc[0], loc[1])

    @always_inline
    def fatal(mut self, msg: String, kvs: List[Value] = List[Value]()) raises:
        """LOG-013: log (subject to the filter), then exit with status 1
        even if the record was filtered."""
        var loc = split_location(String(call_location()))
        self.log_at(FATAL, v_str(msg), kvs, loc[0], loc[1])
        var _ = external_call["exit", Int](1)

    @always_inline
    def print(mut self, msg: String, kvs: List[Value] = List[Value]()) raises:
        """LOG-009: passes every filter, no level element."""
        var loc = split_location(String(call_location()))
        self.log_at(NO_LEVEL, v_str(msg), kvs, loc[0], loc[1])

    def _now(self) -> GoTime:
        return self.time_fn.eval()

    def _assemble(
        self,
        level: Level,
        msg: Value,
        kvs: List[Value],
        ts: Optional[GoTime] = None,
        no_caller: Bool = False,
        loc_file: String = "",
        loc_line: Int = 0,
    ) raises -> List[Value]:
        """LOG-040: timestamp, level, caller, prefix, message, logger fields,
        call-site fields. Keys are strings stored at even slots."""
        var r = List[Value]()
        if self.report_timestamp:
            var t = self._now()
            if ts:
                t = ts.value()
                if self.time_fn.is_utc():
                    t = now_utc(t)
            if not go_time_is_zero(t):
                r.append(v_str(self.kt))
                r.append(v_time(t))
        if self.styles.has_level_style(level.value):  # LOG-010
            r.append(v_str(self.kl))
            r.append(v_level(level))
        if self.report_caller and not no_caller:
            # LOG-043: gated on a known file, not on the formatted text.
            var file = self.caller_file
            var line = self.caller_line
            if file == "":
                file = loc_file
                line = loc_line
            if self.caller_fn.is_fixed() or file != "":
                var c = self.caller_fn.format(file, line, "")
                r.append(v_str(self.kc))
                r.append(v_str(c))
        if self.prefix != "":
            r.append(v_str(self.kp))
            r.append(v_str(self.prefix))
        if msg.kind != K_NONE and msg.text != "":
            r.append(v_str(self.km))
            r.append(v_str(msg.text))
        for i in range(len(self.fields)):
            r.append(self.fields[i])
        if len(self.fields) % 2 == 1:
            r.append(v_err("missing value"))
        for i in range(len(kvs)):
            r.append(kvs[i])
        if len(kvs) % 2 == 1:
            r.append(v_err("missing value"))
        return r^

    def _write(mut self, s: String) raises:
        """LOG-051: one write per record, ANSI handled by the profile."""
        var out: String
        if self.profile.value <= PROFILE_NOTTY.value:
            out = profile_write(drop_invalid_bytes(s), self.profile)
        else:
            out = profile_write(s, self.profile)
        var kind = self.sink[].kind
        # LOG-142: the whole record reaches the sink under the sink-wide lock,
        # so a logger and its sub-loggers never interleave within a line.
        self.sink[].lock()
        if kind == SINK_BUFFER:
            self.sink[].buf += out
        elif kind == SINK_STDOUT:
            _ = write_fd(1, out)
        elif kind == SINK_STDERR:
            _ = write_fd(2, out)
        self.sink[].unlock()

    def _format(self, rec: List[Value]) raises -> String:
        if self.formatter == JSON:
            return self._format_json(rec)
        if self.formatter == LOGFMT:
            return self._format_logfmt(rec)
        return self._format_text(rec)

    # -- Text (LOG-060 .. LOG-090) -------------------------------------------

    def _format_text(self, rec: List[Value]) raises -> String:
        var out = String()
        var i = 0
        var n = len(rec)
        while i + 1 < n:
            var key = rec[i].text
            var val = rec[i + 1]
            var more = i + 2 < n
            var idx = i
            i += 2
            var piece: String
            if key == self.kt:
                if val.kind != K_TIME:
                    continue
                piece = self.styles.timestamp.render(
                    go_time_format(self.time_format, val.time)
                )
            elif key == self.kl:
                if val.kind != K_LEVEL:
                    continue
                if not self.styles.has_level_style(val.level):
                    continue
                piece = self.styles.level_style(val.level).render()
                if piece == "":
                    continue
            elif key == self.kc:
                if val.kind != K_STR:
                    continue
                var c = val.text
                piece = self.styles.caller.render("<" + c + ">")
            elif key == self.kp:
                if val.kind != K_STR:
                    continue
                piece = self.styles.prefix.render(val.text + ":")
            elif key == self.km:
                piece = self.styles.message.render(val.text)
            else:
                if key == "":
                    continue
                var text = val.text
                if text == "":
                    text = '""'
                if text.find("\n").or_else(-1) >= 0 and val.text != "":
                    # Block form (LOG-082 .. LOG-085).
                    out += "\n  " + self.styles.key_style_for(key).render(key)
                    out += self.styles.separator.render("=") + "\n"
                    var segs = val.text.split("\n")
                    var m = len(segs)
                    for j in range(m):
                        var seg = String(segs[j])
                        var last = j == m - 1
                        if last and seg == "":
                            break
                        var st = self.styles.value.copy()
                        if last and self.styles.has_value_style(key):
                            st = self.styles.value_style_for(key)
                        out += self.styles.separator.render("  │ ")
                        out += st.render(escape_text(seg, False))
                        if not last:
                            out += "\n"
                    if more and not out.endswith("\n"):
                        out += "\n"
                    continue
                if val.text != "" and needs_quoting(val.text):
                    text = '"' + escape_text(val.text, True) + '"'
                piece = self.styles.key_style_for(key).render(key)
                piece += self.styles.separator.render("=")
                piece += self.styles.value_style_for(key).render(text)
            # Upstream separates by record position, so a skipped first
            # element (e.g. an empty level badge) leaves a leading space.
            if idx > 0:
                out += " "
            out += piece
        out += "\n"
        return out^

    # -- JSON (LOG-100 .. LOG-117) -------------------------------------------

    def _format_json(self, rec: List[Value]) raises -> String:
        var out = String("{")
        var first = True
        var i = 0
        var n = len(rec)
        while i + 1 < n:
            var key = rec[i].text
            var val = rec[i + 1]
            i += 2
            var vtext: String
            if key == self.kt:
                if val.kind != K_TIME:
                    continue
                vtext = json_string(go_time_format(self.time_format, val.time))
            elif key == self.kl:
                if val.kind != K_LEVEL:
                    continue
                vtext = json_string(val.text)
            elif (key == self.kc or key == self.kp) and val.kind != K_STR:
                continue
            else:
                vtext = val.json if val.json_ok else '"invalid value"'
            if not first:
                out += ","
            out += json_string(key) + ":" + vtext
            first = False
        out += "}\n"
        return out^

    # -- logfmt (LOG-120 .. LOG-128) -----------------------------------------

    def _format_logfmt(self, rec: List[Value]) raises -> String:
        var out = String()
        var first = True
        var i = 0
        var n = len(rec)
        while i + 1 < n:
            var key = rec[i].text
            var val = rec[i + 1]
            i += 2
            var v: String
            if key == self.kt and val.kind == K_TIME:
                v = go_time_format(self.time_format, val.time)
            elif key == self.kl and val.kind == K_LEVEL:
                v = val.text
            else:
                v = val.lf
            var k = logfmt_key(key)
            if k == "":
                continue
            if not first:
                out += " "
            out += k + "=" + logfmt_value(v)
            first = False
        out += "\n"
        return out^


def _sprintf(fmt: String, args: List[String]) -> String:
    """Minimal Go-style Sprintf over pre-stringified args."""
    var out = String()
    var b = fmt.as_bytes()
    var i = 0
    var k = 0
    var n = len(b)
    while i < n:
        var c = b[i]
        if c == 37 and i + 1 < n:  # '%'
            var d = b[i + 1]
            if d == 37:
                out += "%"
                i += 2
                continue
            if d == 115 or d == 118 or d == 100:  # s v d
                if k < len(args):
                    out += args[k]
                else:
                    out += "%!" + String(chr(Int(d))) + "(MISSING)"
                k += 1
                i += 2
                continue
        out += String(chr(Int(c))) if c < 128 else ""
        if c >= 128:
            # copy the whole multi-byte sequence
            var j = i
            var e = i + 1
            while e < n and (b[e] & 0xC0) == 0x80:
                e += 1
            out += String(StringSpan(unsafe_from_utf8=b[j:e]))
            i = e
            continue
        i += 1
    return out
