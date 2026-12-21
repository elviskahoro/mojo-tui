"""tui.vhs.exec: tape execution over a PTY (VHS-020..026).

Settings (Set/Output/Env/Require/Shell) are applied in a pre-pass
like upstream's evaluator, the shell is spawned at the computed grid
size, and each remaining command is driven into the emulator,
snapshotting a Frame after every (visible) command. Wait patterns
match as substrings (upstream uses regexps). ScrollUp/Down shift the
frame view copy (no scrollback buffer in this port).
"""

from std.ffi import c_int, external_call
from std.os import getenv as _std_getenv

from tui.term.emulate import Screen
from tui.term.spawn import PtyChild, pty_close, pty_read_into, pty_write, spawn_pty
from tui.term.tty import poll_fd, set_window_size_fd
from tui.vhs.tape import TapeCommand, parse_tape
from tui.vhs.theme import VhsTheme, default_theme, theme_for


def _sleep_ms(ms: Int):
    if ms <= 0:
        return
    _ = external_call["usleep", c_int](c_int(ms * 1000))


struct VhsSettings(Copyable, Movable):
    var width_px: Float64
    var height_px: Float64
    var padding: Float64
    var margin: Float64
    var margin_fill: String
    var border_radius: Float64
    var window_bar: String
    var window_bar_size: Float64
    var font_size: Float64
    var line_height: Float64
    var typing_speed_ms: Int
    var shell: String
    var theme_name: String
    var columns: Int  # explicit ROWS/COLUMNS overrides (0 = auto)
    var rows: Int
    var wait_timeout_ms: Int

    def __init__(out self):
        self.width_px = 1200.0
        self.height_px = 600.0
        self.padding = 60.0
        self.margin = 0.0
        self.margin_fill = "#171717"
        self.border_radius = 0.0
        self.window_bar = ""
        self.window_bar_size = 30.0
        self.font_size = 22.0
        self.line_height = 1.0
        self.typing_speed_ms = 50
        var sh = _std_getenv("SHELL")
        self.shell = "bash"
        if sh.byte_length() > 0:
            var slash = sh.rfind("/").or_else(-1)
            self.shell = String(sh[byte = slash + 1 :]) if slash >= 0 else sh
        self.theme_name = "default"
        self.columns = 0
        self.rows = 0
        self.wait_timeout_ms = 15000

    def theme(self) -> VhsTheme:
        return theme_for(self.theme_name)

    def char_w(self) -> Float64:
        return self.font_size / 1.68

    def char_h(self) -> Float64:
        return self.font_size * self.line_height

    def grid_size(self) -> Tuple[Int, Int]:
        """VHS-020: cols/rows from pixel size minus padding/margin/bar,
        or the explicit Rows/Columns settings."""
        var bar = self.window_bar_size if self.window_bar.byte_length() > 0 else 0.0
        var cols = self.columns
        var rows = self.rows
        if cols <= 0:
            cols = Int(
                (self.width_px - 2.0 * self.padding - 2.0 * self.margin) / self.char_w()
            )
        if rows <= 0:
            rows = Int(
                (self.height_px - 2.0 * self.padding - 2.0 * self.margin - bar)
                / self.char_h()
            )
        return (max(cols, 1), max(rows, 1))


struct Frame(Copyable, Movable):
    var screen: Screen
    var at_ms: Int

    def __init__(out self, var screen: Screen, at_ms: Int):
        self.screen = screen^
        self.at_ms = at_ms


struct ExecResult(Movable):
    var frames: List[Frame]
    var outputs: List[String]
    var settings: VhsSettings
    var errors: List[String]
    var clipboard: String
    var screenshots: List[Tuple[String, Screen]]

    def __init__(out self):
        self.frames = List[Frame]()
        self.outputs = List[String]()
        self.settings = VhsSettings()
        self.errors = List[String]()
        self.clipboard = String()
        self.screenshots = List[Tuple[String, Screen]]()


def _apply_set(mut st: VhsSettings, cmd: TapeCommand, mut errors: List[String]):
    var opt = cmd.options
    var v = cmd.args
    if opt == "Width":
        st.width_px = _atof(v)
    elif opt == "Height":
        st.height_px = _atof(v)
    elif opt == "Padding":
        st.padding = _atof(v)
    elif opt == "Margin":
        st.margin = _atof(v)
    elif opt == "MarginFill":
        st.margin_fill = v
    elif opt == "BorderRadius":
        st.border_radius = _atof(v)
    elif opt == "WindowBar":
        st.window_bar = v
    elif opt == "WindowBarSize":
        st.window_bar_size = _atof(v)
    elif opt == "FontSize":
        st.font_size = _atof(v)
    elif opt == "LineHeight":
        st.line_height = _atof(v)
    elif opt == "TypingSpeed":
        var ms = _duration_ms(v)
        if ms >= 0:
            st.typing_speed_ms = ms
    elif opt == "Shell":
        st.shell = v
    elif opt == "Theme":
        st.theme_name = v
    elif opt == "Columns":
        st.columns = _atoi(v)
    elif opt == "Rows":
        st.rows = _atoi(v)
    elif opt == "WaitTimeout":
        var ms2 = _duration_ms(v)
        if ms2 >= 0:
            st.wait_timeout_ms = ms2
    # FontFamily/LetterSpacing/Framerate/PlaybackSpeed/LoopOffset/
    # CursorBlink/WaitPattern: accepted, no effect on SVG/HTML output
    # (WaitPattern matches by substring of the literal pattern text).


def _apply_set_placeholder():
    pass


def _atof(s: String) -> Float64:
    try:
        return Float64(s)
    except:
        return 0.0


def _atoi(s: String) -> Int:
    try:
        return Int(Float64(s))
    except:
        return 0


def _duration_ms(s: String) -> Int:
    var t = String(s).strip()
    if t.byte_length() == 0:
        return -1
    try:
        if t.endswith("ms"):
            return Int(Float64(String(t[byte = 0 : t.byte_length() - 2])))
        if t.endswith("s"):
            return Int(Float64(String(t[byte = 0 : t.byte_length() - 1])) * 1000.0)
        if t.endswith("m"):
            return Int(Float64(String(t[byte = 0 : t.byte_length() - 1])) * 60000.0)
        return Int(Float64(t) * 1000.0)
    except:
        return -1


def _key_bytes(ty: String) -> String:
    if ty == "ENTER":
        return "\r"
    if ty == "TAB":
        return "\t"
    if ty == "SPACE":
        return " "
    if ty == "BACKSPACE":
        return "\x7f"
    if ty == "DELETE":
        return "\x1b[3~"
    if ty == "INSERT":
        return "\x1b[2~"
    if ty == "UP":
        return "\x1b[A"
    if ty == "DOWN":
        return "\x1b[B"
    if ty == "RIGHT":
        return "\x1b[C"
    if ty == "LEFT":
        return "\x1b[D"
    if ty == "HOME":
        return "\x1b[H"
    if ty == "END":
        return "\x1b[F"
    if ty == "PAGE_UP":
        return "\x1b[5~"
    if ty == "PAGE_DOWN":
        return "\x1b[6~"
    if ty == "ESCAPE":
        return "\x1b"
    return String()


def _ctrl_bytes(args: String) -> String:
    """Ctrl[+Alt][+Shift]+<char> args (space-joined by the parser)."""
    var alt = False
    var shift = False
    var key = String()
    for part in args.split(" "):
        var p = String(part)
        if p == "Alt":
            alt = True
        elif p == "Shift":
            shift = True
        elif p.byte_length() > 0:
            key = p
    var out = String()
    if alt:
        out += "\x1b"
    if key.byte_length() == 1:
        var b = Int(key.as_bytes()[0])
        if b >= 97 and b <= 122:
            out += chr(b - 96)
        elif b >= 65 and b <= 90:
            out += chr(b - 64)
        elif b == 91:
            out += "\x1b"
        elif b == 92:
            out += "\x1c"
        elif b == 93:
            out += "\x1d"
        elif b == 94:
            out += "\x1e"
        elif b == 95:
            out += "\x1f"
        elif b == 32:
            out += chr(0)
        elif b == 45:
            out += "\x1f"
        elif b == 64:
            out += chr(0)
        else:
            out += key
        if shift and b >= 97 and b <= 122:
            # Shift alone rarely changes control bytes; keep as-is.
            pass
        return out^
    var named = _key_bytes(key.upper())
    out += named
    return out^


def _alt_shift_bytes(args: String, is_alt: Bool) -> String:
    var out = String()
    if args == "Enter":
        out += "\x1b\r" if is_alt else "\r"
        return out^
    if args == "Tab":
        out += "\x1b\t" if is_alt else "\x1b[Z"
        return out^
    if args == "[" or args == "]":
        out += ("\x1b" if is_alt else "") + args
        return out^
    for cp in args.codepoint_slices():
        var c = String(cp)
        if is_alt:
            out += "\x1b" + c.copy()
        elif c.byte_length() == 1 and c.as_bytes()[0] >= 97 and c.as_bytes()[0] <= 122:
            out += chr(Int(c.as_bytes()[0]) - 32)
        else:
            out += c
    return out^


struct Executor(Movable):
    var child: PtyChild
    var screen: Screen
    var settings: VhsSettings
    var recording: Bool
    var clipboard: String
    var elapsed_ms: Int

    def __init__(
        out self, var child: PtyChild, var screen: Screen, var settings: VhsSettings
    ):
        self.child = child^
        self.screen = screen^
        self.settings = settings^
        self.recording = True
        self.clipboard = String()
        self.elapsed_ms = 0

    def drain(mut self, quiet_ms: Int, max_ms: Int):
        """Read until the pty is quiet for `quiet_ms` (bounded)."""
        var waited = 0
        var quiet = 0
        while waited < max_ms:
            var ready = 0
            try:
                ready = poll_fd(self.child.master_fd, 10)
            except:
                ready = 0
            if ready > 0:
                var acc = List[UInt8]()
                var n = pty_read_into(self.child, acc)
                if n > 0:
                    self.screen.feed(acc)
                    quiet = 0
                    waited += 10
                    continue
                break
            _sleep_ms(10)
            waited += 10
            quiet += 10
            if quiet >= quiet_ms:
                break

    def type_text(mut self, text: String, speed_ms: Int):
        for cp in text.codepoint_slices():
            var c = String(cp)
            _ = pty_write(self.child, c)
            if speed_ms > 0:
                _sleep_ms(speed_ms)
                self.elapsed_ms += speed_ms
        self.drain(30, 2000)

    def screen_text(self) -> String:
        var parts = List[String]()
        for y in range(self.screen.rows):
            parts.append(self.screen.line_text(y))
        return "\n".join(parts)

    def cursor_line_text(self) -> String:
        return self.screen.line_text(self.screen.cy)


def _read_file_bytes(path: String) raises -> String:
    from tui.term.ffi import string_to_c_bytes
    from std.memory import stack_allocation

    comptime U8L = Scalar[DType.uint8]
    var src = string_to_c_bytes(path)
    var buf = stack_allocation[4096, U8L]()
    if len(src) > 4096:
        raise Error("path too long: " + path)
    var i = 0
    while i < len(src):
        buf[unsafe_offset=i] = src[i]
        i += 1
    var fd = external_call["open", Int, num_fixed_args=2](
        buf.unsafe_bitcast[Scalar[DType.int64]](), c_int(0), c_int(420)
    )
    if fd < 0:
        raise Error("cannot open file: " + path)
    var acc = List[UInt8]()
    try:
        while True:
            var chunk = List[UInt8]()
            var n = _read_fd_raw(c_int(fd), chunk)
            if n <= 0:
                break
            for b in chunk:
                acc.append(b)
    except:
        pass
    _ = external_call["close", c_int](c_int(fd))
    return String(unsafe_from_utf8=Span[UInt8](acc))


def _read_fd_raw(fd: c_int, mut acc: List[UInt8]) -> Int:
    from tui.term.tty import read_fd

    try:
        return read_fd(Int(fd), acc)
    except:
        return -1


def _expand_sources(
    cmds: List[TapeCommand], mut errors: List[String]
) -> List[TapeCommand]:
    """VHS-021: inline Source tapes (excluding their Output commands,
    rejecting nesting like upstream)."""
    var out = List[TapeCommand]()
    for cmd in cmds:
        if cmd.type != "SOURCE":
            out.append(cmd.copy())
            continue
        var path = cmd.args
        if path.byte_length() == 0:
            continue
        if not path.endswith(".tape"):
            errors.append("Expected file with .tape extension: " + path)
            continue
        try:
            var text = _read_file_bytes(path)
            if text.byte_length() == 0:
                errors.append("Source tape: " + path + " is empty")
                continue
            var parsed = parse_tape(text)
            for e in parsed[1]:
                errors.append(e.__str__())
            var nested = False
            for sc in parsed[0]:
                if sc.type == "SOURCE":
                    nested = True
            if nested:
                errors.append("Nested Source detected")
                continue
            for sc in parsed[0]:
                if sc.type != "SOURCE" and sc.type != "OUTPUT":
                    out.append(sc.copy())
        except:
            errors.append("File " + path + " not found")
    return out^


def _require_ok(program: String) -> Bool:
    var probe = String("command -v " + program)
    var buf = List[UInt8]()
    for b in probe.as_bytes():
        buf.append(b)
    buf.append(0)
    var rc = Int(external_call["system", c_int](buf.unsafe_ptr()))
    return ((rc >> 8) & 255) == 0


def _shell_command(shell_name: String) -> String:
    var n = shell_name.lower()
    if n == "bash" or n == "zsh" or n == "fish" or n == "sh":
        return n
    if n == "pwsh" or n == "powershell" or n == "cmd":
        return n
    return "bash"


def run_tape(text: String) raises -> ExecResult:
    """VHS-020: execute a tape; returns frames, outputs and settings."""
    var parsed = parse_tape(text)
    var result = ExecResult()
    for e in parsed[1]:
        result.errors.append(e.__str__())
    var cmds = _expand_sources(parsed[0], result.errors)
    # Pre-pass: settings/outputs/env/require/shell (upstream evaluator
    # applies settings as it goes, then resizes before running the rest).
    var st = VhsSettings()
    var env = List[Tuple[String, String]]()
    env.append(("TERM", "xterm-256color"))
    for cmd in cmds:
        if cmd.type == "SET":
            _apply_set(st, cmd, result.errors)
        elif cmd.type == "OUTPUT":
            result.outputs.append(cmd.args)
        elif cmd.type == "ENV":
            env.append((cmd.options, cmd.args))
        elif cmd.type == "REQUIRE":
            if cmd.args.byte_length() > 0 and not _require_ok(cmd.args):
                result.errors.append(cmd.args + " is not in PATH")
        elif cmd.type == "SHELL":
            pass
    result.settings = st.copy()
    if len(result.outputs) == 0:
        result.outputs.append("demo.svg")
    var grid = st.grid_size()
    var cols = grid[0]
    var rows = grid[1]
    var child = spawn_pty(_shell_command(st.shell), cols, rows, env)
    var ex = Executor(child^, Screen(cols, rows), st.copy())
    # Shell ready: wait for quiet prompt output.
    ex.drain(100, 5000)
    for cmd in cmds:
        var ty = cmd.type
        if ty in [
            "SET",
            "OUTPUT",
            "ENV",
            "REQUIRE",
            "SHELL",
            "SOURCE",
            "ILLEGAL",
        ]:
            continue
        if ty == "HIDE":
            ex.recording = False
            continue
        if ty == "SHOW":
            ex.recording = True
            continue
        if ty == "SLEEP":
            var ms = _duration_ms(cmd.args)
            if ms < 0:
                result.errors.append("failed to parse duration: " + cmd.args)
                continue
            ex.drain(30, ms)
            ex.elapsed_ms += ms
        elif ty == "TYPE":
            var spd = st.typing_speed_ms
            if cmd.options.byte_length() > 0:
                var oms = _duration_ms(cmd.options)
                if oms >= 0:
                    spd = oms
            ex.type_text(cmd.args, spd)
        elif ty == "COPY":
            ex.clipboard = cmd.args
        elif ty == "PASTE":
            var clip = ex.clipboard.copy()
            ex.type_text(clip, st.typing_speed_ms)
        elif ty == "CTRL":
            _ = pty_write(ex.child, _ctrl_bytes(cmd.args))
            _sleep_ms(st.typing_speed_ms)
            ex.elapsed_ms += st.typing_speed_ms
            ex.drain(30, 2000)
        elif ty == "ALT":
            _ = pty_write(ex.child, _alt_shift_bytes(cmd.args, True))
            ex.drain(30, 2000)
        elif ty == "SHIFT":
            _ = pty_write(ex.child, _alt_shift_bytes(cmd.args, False))
            ex.drain(30, 2000)
        elif ty == "WAIT":
            _exec_wait(ex, cmd, result.errors)
        elif ty == "SCREENSHOT":
            var dest = cmd.args
            if dest.endswith(".png"):
                var stem = String(dest[byte = 0 : dest.byte_length() - 4])
                dest = stem + ".svg"
            result.screenshots.append((dest, ex.screen.copy()))
            continue
        elif ty in [
            "SCROLL_UP",
            "SCROLL_DOWN",
            "SPACE",
            "BACKSPACE",
            "DELETE",
            "INSERT",
            "ENTER",
            "ESCAPE",
            "TAB",
            "DOWN",
            "LEFT",
            "RIGHT",
            "UP",
            "PAGE_UP",
            "PAGE_DOWN",
            "HOME",
            "END",
        ]:
            var count = _atoi(cmd.args) if cmd.args.byte_length() > 0 else 1
            if count <= 0:
                count = 1
            var spd2 = st.typing_speed_ms
            if cmd.options.byte_length() > 0:
                var oms2 = _duration_ms(cmd.options)
                if oms2 >= 0:
                    spd2 = oms2
            for _ in range(count):
                if ty == "SCROLL_UP":
                    ex.screen._scroll_up_region(1)
                elif ty == "SCROLL_DOWN":
                    ex.screen._scroll_down_region(1)
                else:
                    _ = pty_write(ex.child, _key_bytes(ty))
                _sleep_ms(spd2)
                ex.elapsed_ms += spd2
            ex.drain(30, 2000)
        if ex.recording:
            result.frames.append(Frame(ex.screen.copy(), ex.elapsed_ms))
    result.clipboard = ex.clipboard
    _ = pty_write(ex.child, "exit\n")
    ex.drain(30, 300)
    pty_close(ex.child)
    return result^


def _exec_wait(mut ex: Executor, cmd: TapeCommand, mut errors: List[String]):
    var scope = String("Line")
    var pattern = String()
    var sp = cmd.args.find(" ")
    if sp:
        scope = String(cmd.args[byte = 0 : sp.value()])
        pattern = String(cmd.args[byte = sp.value() + 1 :])
    var timeout_ms = ex.settings.wait_timeout_ms
    if cmd.options.byte_length() > 0:
        var oms = _duration_ms(cmd.options)
        if oms >= 0:
            timeout_ms = oms
    var waited = 0
    while waited <= timeout_ms:
        ex.drain(20, 50)
        var hay = ex.screen_text() if scope == "Screen" else ex.cursor_line_text()
        if pattern.byte_length() == 0 or pattern in hay:
            return
        _sleep_ms(10)
        waited += 60
    errors.append(
        "timeout waiting for "
        + cmd.args
        + " to match; last value was: "
        + (ex.screen_text() if scope == "Screen" else ex.cursor_line_text())
    )
