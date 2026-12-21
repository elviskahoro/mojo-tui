"""Gum: shell-script TUI building blocks (port of charmbracelet/gum).

Interactive UI is drawn on stderr and the result goes to stdout so
`name=$(gum input)` works. `confirm` exits 0 for yes, 1 for no, 130 on abort.

Flags are read straight from the cobra Invocation's FlagSet (typed
get_string/get_bool/get_int); `GUM_<COMMAND>_<FLAG>` env vars apply only
when the flag was not changed on the command line.
"""

from tui.cobra import Command, CommandId, CommandTree, Invocation, NoState, SLOT_RUN
from tui.log import DEBUG, JSON, LOGFMT, SINK_BUFFER, SINK_STDOUT, Logger, Options, Value, v_str
from tui.fang.execute import Settings, execute_with
from tui.pflag import FlagSet
from tui.tea.ffi import getenv
from std.ffi import c_int, external_call
from std.memory import ArcPointer, stack_allocation
from std.os import listdir
from std.os.path import exists, getsize, isdir
from std.sys import argv

from tui.bubbles.fuzzy import find, find_no_sort
from tui.bubbles.spinner import (
    SpinnerDef,
    dot as _spn_dot,
    line as _spn_line,
    mini_dot as _spn_minidot,
    jump as _spn_jump,
    pulse as _spn_pulse,
    points as _spn_points,
    globe as _spn_globe,
    moon as _spn_moon,
    monkey as _spn_monkey,
    meter as _spn_meter,
    hamburger as _spn_hamburger,
)
from tui.glamour import RenderOptions, render_markdown, highlight_code
from tui.style.table import Table
from tui.huh.filepicker import FileEntry, FilePickerState
from tui.term.ffi import open_dev_tty, string_to_c_bytes
from tui.term.tty import is_terminal
from tui.bubbles.viewport import Viewport
from tui.term.tty import (
    TermiosState,
    make_raw,
    now_ms,
    poll_fd,
    read_fd,
    restore,
    window_size_fd,
    write_fd,
)
from tui.huh.form import Form, FormField
from tui.huh.multiselect import MultiSelectState
from tui.huh.run import run_form
from tui.style import (
    Style,
    CENTER,
    LEFT,
    RIGHT,
    Position,
    color,
    join_horizontal,
    join_vertical,
    ascii_border,
    double_border,
    hidden_border,
    normal_border,
    rounded_border,
    thick_border,
    block_border,
    no_border,
    strip_ansi,
)

comptime VERSION = "0.1.0"


def exit(code: Int):
    """Exit the process (same declaration as pflag's, which std.sys.exit
    would conflict with)."""
    var _ = external_call["exit", Int](code)


def _args() -> List[String]:
    var raw = argv()
    var out = List[String]()
    for i in range(1, len(raw)):
        out.append(String(raw[i]))
    return out^


struct FlagReader(Movable):
    """Typed view over an Invocation's flags with GUM_<CMD>_<FLAG> env
    fallback (applied only when the flag itself was not changed)."""

    var cmd: String
    var fs: ArcPointer[FlagSet]

    def __init__(out self, cmd: String, var fs: ArcPointer[FlagSet]):
        self.cmd = cmd
        self.fs = fs^

    def changed(mut self, name: String) raises -> Bool:
        return self.fs[].changed(name)

    def _env(mut self, name: String) -> Optional[String]:
        var key = (
            "GUM_"
            + self.cmd.upper()
            + "_"
            + name.upper().replace("-", "_").replace(".", "_")
        )
        var ev = getenv(key)
        if not ev or ev.value().byte_length() == 0:
            return None
        return ev.value()

    def get_str(mut self, name: String) raises -> String:
        if not self.changed(name):
            var ev = self._env(name)
            if ev:
                return ev.value()
        return self.fs[].get_string(name)

    def get_bool(mut self, name: String) raises -> Bool:
        if not self.changed(name):
            var ev = self._env(name)
            if ev:
                var v = ev.value().lower()
                return v == "true" or v == "1" or v == "yes"
        return self.fs[].get_bool(name)

    def get_int(mut self, name: String) raises -> Int:
        if not self.changed(name):
            var ev = self._env(name)
            if ev:
                try:
                    return Int(ev.value())
                except:
                    pass
        return self.fs[].get_int(name)


def _str(mut fr: FlagReader, name: String) raises -> String:
    return fr.get_str(name)


def _bool(mut fr: FlagReader, name: String) raises -> Bool:
    return fr.get_bool(name)


def _int(mut fr: FlagReader, name: String) raises -> Int:
    return fr.get_int(name)


def _changed(mut fr: FlagReader, name: String) raises -> Bool:
    return fr.changed(name)


def _position(s: String) -> Position:
    if s == "center":
        return CENTER
    if s == "right" or s == "bottom":
        return RIGHT
    return LEFT


def _read_stdin() raises -> String:
    var out = String()
    try:
        while True:
            out += input() + "\n"
    except:
        pass
    return out^


def _c_open(path: String, flags: Int) raises -> Int:
    """`open(2)` by path (stack-copied NUL-terminated bytes, like
    term.ffi's open_dev_tty). The builtin `open()` cannot be used here:
    its lowering conflicts with term.ffi's `external_call["open"]`."""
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
        buf.unsafe_bitcast[Scalar[DType.int64]](), c_int(flags), 0
    )
    if fd < 0:
        raise Error("cannot open file: " + path)
    return Int(fd)


def _read_file(path: String) raises -> String:
    var fd = _c_open(path, 0)
    var acc = List[UInt8]()
    var failed = False
    try:
        while True:
            var chunk = List[UInt8]()
            var n = read_fd(fd, chunk)
            if n == 0:
                break
            for b in chunk:
                acc.append(b)
    except:
        failed = True
    _ = external_call["close", c_int](c_int(fd))
    if failed:
        raise Error("cannot read file: " + path)
    return String(unsafe_from_utf8=acc)


def _append_file(path: String, content: String) raises:
    # O_WRONLY|O_CREAT|O_APPEND on Linux (the sandbox/CI target).
    var fd = _c_open(path, 1089)
    _ = write_fd(fd, content)
    _ = external_call["close", c_int](c_int(fd))


def _split_delim(text: String, delim: String) -> List[String]:
    """Split on `delim`, dropping empty pieces (trailing-delimiter safe)."""
    var out = List[String]()
    for part in text.split(delim):
        if part.byte_length() > 0:
            out.append(String(part))
    return out^


def _wrap_form(var field: FormField, show_help: Bool = True) raises -> Form:
    var g = List[FormField]()
    g.append(field^)
    var gs = List[List[FormField]]()
    gs.append(g^)
    var form = Form(gs^)
    form.set_show_help(show_help)
    return form^


def _apply_size(mut form: Form, mut fr: FlagReader) raises:
    """Apply `--height` / `--width` (field height, form width) when set."""
    try:
        var h = _int(fr, "height")
        if h > 0:
            form.set_height(h)
    except:
        pass
    try:
        var w = _int(fr, "width")
        if w > 0:
            form.set_width(w)
    except:
        pass


def _key_fd(stdin_consumed: Bool = False) -> Int:
    """fd to read keys from: stdin, or /dev/tty when stdin carries data."""
    if not stdin_consumed or is_terminal(0):
        return 0
    try:
        return Int(open_dev_tty())
    except:
        return -1


def _timeout_ms(mut fr: FlagReader) -> Int:
    """`--timeout=5s|500ms|2m|7` (bare numbers are seconds); 0 = none."""
    var t = String()
    try:
        t = _str(fr, "timeout")
    except:
        return 0
    if t.byte_length() == 0:
        return 0
    try:
        if t.endswith("ms"):
            return Int(String(t[byte = 0 : t.byte_length() - 2]))
        if t.endswith("m"):
            return Int(String(t[byte = 0 : t.byte_length() - 1])) * 60000
        if t.endswith("s"):
            return Int(String(t[byte = 0 : t.byte_length() - 1])) * 1000
        return Int(t) * 1000
    except:
        return 0


def _run(mut form: Form, key_fd: Int = 0, timeout_ms: Int = 0) raises:
    if key_fd < 0:
        raise Error("no terminal available for interactive input")
    var res = run_form(form, key_fd, 2, timeout_ms)
    if res == "timeout":
        exit(124)
    if res != "":
        exit(130)


def _trim_lines(text: String) -> String:
    var out = List[String]()
    for line in text.split("\n"):
        out.append(String(String(line).strip()))
    return String("\n").join(out)


def _parse_box(value: String, flag: String) raises -> Tuple[Int, Int, Int, Int]:
    var nums = List[Int]()
    for part in value.split(" "):
        if part.byte_length() > 0:
            nums.append(Int(String(part)))
    if len(nums) == 1:
        return (nums[0], nums[0], nums[0], nums[0])
    if len(nums) == 2:
        return (nums[0], nums[1], nums[0], nums[1])
    if len(nums) == 4:
        return (nums[0], nums[1], nums[2], nums[3])
    raise Error(flag + " takes 1, 2 or 4 values")


def cmd_style(mut fr: FlagReader, args: List[String]) raises:
    var s = Style()
    if _bool(fr, "bold"):
        s = s.bold(True)
    if _bool(fr, "italic"):
        s = s.italic(True)
    if _bool(fr, "underline"):
        s = s.underline(True)
    if _bool(fr, "strikethrough"):
        s = s.strikethrough(True)
    if _bool(fr, "faint"):
        s = s.faint(True)
    var fg = _str(fr, "foreground")
    if fg.byte_length() > 0:
        s = s.foreground(color(fg))
    var bg = _str(fr, "background")
    if bg.byte_length() > 0:
        s = s.background(color(bg))
    var bw = _int(fr, "width")
    if bw > 0:
        s = s.width(bw)
    var bh = _int(fr, "height")
    if bh > 0:
        s = s.height(bh)
    var padding = _str(fr, "padding")
    if padding.byte_length() > 0:
        var box = _parse_box(padding, "--padding")
        s = s.padding(box[0], box[1], box[2], box[3])
    var margin = _str(fr, "margin")
    if margin.byte_length() > 0:
        var mbox = _parse_box(margin, "--margin")
        s = s.margin(mbox[0], mbox[1], mbox[2], mbox[3])
    var align = _str(fr, "align")
    if align.byte_length() > 0:
        s = s.align_horizontal(_position(align))
    var border = _str(fr, "border")
    if border.byte_length() > 0:
        if border == "double":
            s = s.border(double_border())
        elif border == "thick":
            s = s.border(thick_border())
        elif border == "rounded":
            s = s.border(rounded_border())
        elif border == "hidden":
            s = s.border(hidden_border())
        elif border == "block":
            s = s.border(block_border())
        elif border == "ascii":
            s = s.border(ascii_border())
        elif border == "normal":
            s = s.border(normal_border())
        elif border == "none":
            s = s.border(no_border())
        else:
            raise Error("unknown border: " + border)
    var bb = _str(fr, "border-background")
    if bb.byte_length() > 0:
        s = s.border_background(color(bb))
    var bf = _str(fr, "border-foreground")
    if bf.byte_length() > 0:
        s = s.border_foreground(color(bf))
    var text = String()
    if len(args) == 0:
        text = _read_stdin()
        if text.endswith("\n"):
            var n = text.byte_length() - 1
            var trimmed = String(text[byte=0:n])
            text = trimmed^
        if _bool(fr, "strip-ansi"):
            text = strip_ansi(text)
    else:
        text = String("\n").join(args)
    if _bool(fr, "trim"):
        text = _trim_lines(text)
    print(s.render(text))


def cmd_join(mut fr: FlagReader, args: List[String]) raises:
    var vertical = _bool(fr, "vertical")
    var pos = _position(_str(fr, "align"))
    if len(args) == 0:
        raise Error("join: no text given")
    var acc = args[0]
    for j in range(1, len(args)):
        var nxt = args[j]
        if vertical:
            acc = join_vertical(pos, acc, nxt)
        else:
            acc = join_horizontal(pos, acc, nxt)
    print(acc)


def cmd_confirm(mut fr: FlagReader, args: List[String]) raises:
    var prompt = _str(fr, "prompt")
    if len(args) > 0:
        prompt = args[0]
    var f = FormField.confirm_field("c")
    f.title = prompt
    f.confirm.value = _bool(fr, "default")
    f.confirm.affirmative = _str(fr, "affirmative")
    f.confirm.negative = _str(fr, "negative")
    var form = _wrap_form(f^, _bool(fr, "show-help"))
    _run(form, 0, _timeout_ms(fr))
    var yes = form.groups[0][0].value() == "true"
    if _bool(fr, "show-output"):
        var choice = _str(fr, "affirmative") if yes else _str(fr, "negative")
        _ = write_fd(2, prompt + " " + choice + "\n")
    exit(0 if yes else 1)


def _csv_split_labels(
    raw_opts: List[String], label_delim: String
) -> Tuple[List[String], List[String]]:
    """Split each option into (label, value) on the first `label_delim`."""
    var labels = List[String]()
    var values = List[String]()
    for k in range(len(raw_opts)):
        var r = raw_opts[k]
        var lab = r
        var val = r
        if label_delim.byte_length() > 0:
            var idx = r.find(label_delim)
            if idx:
                lab = String(r[byte=0 : idx.value()])
                val = String(r[byte = idx.value() + label_delim.byte_length() :])
        labels.append(lab)
        values.append(val)
    return (labels^, values^)


def cmd_choose(mut fr: FlagReader, args: List[String]) raises:
    var header = _str(fr, "header")
    var limit = _int(fr, "limit")
    var no_limit = _bool(fr, "no-limit")
    var multi = no_limit or limit != 1
    var selected = List[String]()
    var selected_raw = _str(fr, "selected")
    if selected_raw.byte_length() > 0:
        for part in selected_raw.split(","):
            selected.append(String(part))
    var input_delim = _str(fr, "input-delimiter")
    var output_delim = _str(fr, "output-delimiter")
    var label_delim = _str(fr, "label-delimiter")
    var strip = _bool(fr, "strip-ansi")
    var quiet_empty = _bool(fr, "quiet-empty")
    var cursor_flag = _str(fr, "cursor")
    var cursor_prefix_flag = _str(fr, "cursor-prefix")
    var ordered_flag = _bool(fr, "ordered")
    var selected_prefix = _str(fr, "selected-prefix")
    var unselected_prefix = _str(fr, "unselected-prefix")

    var raw_opts = List[String]()
    var from_stdin = False
    if len(args) > 0:
        for k in range(len(args)):
            raw_opts.append(args[k])
    else:
        from_stdin = True
        var text = _read_stdin()
        if strip:
            text = strip_ansi(text)
        raw_opts = _split_delim(text, input_delim)
    if len(raw_opts) == 0:
        raise Error("choose: no options provided")
    var pairs = _csv_split_labels(raw_opts, label_delim)
    var labels = pairs[0].copy()
    var values = pairs[1].copy()
    if _bool(fr, "select-if-one") and len(labels) == 1:
        var only = values[0]
        print(only)
        return
    var select_all = "*" in selected
    var f = FormField.choose("c", labels.copy())
    if multi:
        var pre = List[Bool]()
        for k in range(len(labels)):
            var hit = labels[k] in selected or values[k] in selected
            pre.append(select_all or hit or raw_opts[k] in selected)
        f = FormField.multiple("c", labels.copy())
        f.multi = MultiSelectState(labels.copy(), pre)
        f.multi.ordered = ordered_flag
        f.multi.limit = 0 if no_limit else limit
    elif len(selected) > 0:
        for k in range(len(labels)):
            var hit0 = labels[k] == selected[0] or values[k] == selected[0]
            if hit0 or raw_opts[k] == selected[0]:
                f.select.value = k
                f.select.selected = k
                break
    f.title = header
    var form = _wrap_form(f^, _bool(fr, "show-help"))
    form.cursor_prefix = cursor_flag
    if multi:
        form.on_prefix = selected_prefix
        form.off_prefix = unselected_prefix
        form.multi_cursor_prefix = cursor_prefix_flag
    _apply_size(form, fr)
    _run(form, _key_fd(from_stdin), _timeout_ms(fr))
    var val = form.groups[0][0].value()
    if multi:
        if val.byte_length() == 0:
            # quiet-empty: nothing chosen, stay silent (no blank line).
            if not quiet_empty:
                print(String())
            return
        var out = List[String]()
        for part in val.split(","):
            var p = String(part)
            var mapped = p
            for k in range(len(labels)):
                if labels[k] == p:
                    mapped = values[k]
            out.append(mapped)
        print(output_delim.join(out))
    else:
        var mapped = val
        for k in range(len(labels)):
            if labels[k] == val:
                mapped = values[k]
        print(mapped)


def _validate_cursor_mode(cmd: String, mode: String) raises:
    if mode != "" and mode != "blink" and mode != "hide" and mode != "static":
        raise Error(cmd + ": unknown cursor.mode: " + mode)


def cmd_input(mut fr: FlagReader, args: List[String]) raises:
    var f = FormField.input("i")
    f.placeholder = _str(fr, "placeholder")
    f.prompt = _str(fr, "prompt")
    _validate_cursor_mode("input", _str(fr, "cursor.mode"))
    f.text.cursor_mode = _str(fr, "cursor.mode")
    var header = _str(fr, "header")
    if header.byte_length() > 0:
        f.title = header
    var value = _str(fr, "value")
    if value.byte_length() > 0:
        f.text.value = strip_ansi(value) if _bool(fr, "strip-ansi") else value
    f.text.char_limit = _int(fr, "char-limit")
    if _bool(fr, "password"):
        f.echo_mode = 1
    var form = _wrap_form(f^, _bool(fr, "show-help"))
    _apply_size(form, fr)
    _run(form, 0, _timeout_ms(fr))
    print(form.groups[0][0].value())


def cmd_write(mut fr: FlagReader, args: List[String]) raises:
    var f = FormField.textarea("w")
    var placeholder = _str(fr, "placeholder")
    if placeholder.byte_length() > 0:
        f.placeholder = placeholder
    f.prompt = _str(fr, "prompt")
    var header = _str(fr, "header")
    if header.byte_length() > 0:
        f.title = header
    var value = _str(fr, "value")
    if value.byte_length() > 0:
        f.text.value = strip_ansi(value) if _bool(fr, "strip-ansi") else value
    f.line_numbers = _bool(fr, "show-line-numbers")
    f.text.char_limit = _int(fr, "char-limit")
    f.text.max_lines = _int(fr, "max-lines")
    f.show_cursor_line = _bool(fr, "show-cursor-line")
    _validate_cursor_mode("write", _str(fr, "cursor.mode"))
    f.text.cursor_mode = _str(fr, "cursor.mode")
    var form = _wrap_form(f^, _bool(fr, "show-help"))
    _apply_size(form, fr)
    _run(form, 0, _timeout_ms(fr))
    print(form.groups[0][0].value())


def _split_fields(line: String, sep: String) -> List[String]:
    var out = List[String]()
    for part in line.split(sep):
        out.append(String(part))
    return out^


def _split_csv_lazy(line: String) -> List[String]:
    """Quote-aware CSV split (the `--lazy-quotes` path): a quoted field may
    contain the separator, `""` is an escaped quote."""
    var out = List[String]()
    var field = String()
    var in_q = False
    var i = 0
    var n = line.byte_length()
    while i < n:
        var c = String(line[byte=i : i + 1])
        if in_q:
            if c == '"':
                if i + 1 < n and String(line[byte = i + 1 : i + 2]) == '"':
                    field += '"'
                    i += 2
                    continue
                in_q = False
                i += 1
                continue
            field += c
            i += 1
            continue
        if c == '"' and field.byte_length() == 0:
            in_q = True
        elif c == ",":
            out.append(field^)
            field = String()
        else:
            field += c
        i += 1
    out.append(field^)
    return out^


def _csv_field(v: String, sep: String) -> String:
    """encoding/csv field quoting for the interactive table result."""
    if sep in v or '"' in v or "\n" in v:
        var esc = String('"')
        for cp in v.codepoint_slices():
            var c = String(cp)
            esc += c
            if c == '"':
                esc += '"'
        esc += '"'
        return esc^
    return v.copy()


def cmd_table(mut fr: FlagReader, args: List[String]) raises:
    """Render separated rows from stdin (or --file) as a table; the first
    row is the header unless --no-header or --columns is given."""
    var sep = _str(fr, "separator")
    var width = _int(fr, "width")
    var height = _int(fr, "height")
    var columns = List[String]()
    var columns_raw = _str(fr, "columns")
    if columns_raw.byte_length() > 0:
        for part in columns_raw.split(","):
            columns.append(String(part))
    var widths = List[Int]()
    var widths_raw = _str(fr, "widths")
    if widths_raw.byte_length() > 0:
        for part in widths_raw.split(","):
            if part.byte_length() > 0:
                widths.append(Int(String(part)))
    var print_flag = _bool(fr, "print")
    var return_column = _int(fr, "return-column")
    var table_timeout = _timeout_ms(fr)
    var file = _str(fr, "file")
    var border_name = _str(fr, "border")
    var lazy = _bool(fr, "lazy-quotes")
    var fields_per_record = _int(fr, "fields-per-record")
    var no_header = _bool(fr, "no-header")

    var text = _read_file(file) if file.byte_length() > 0 else _read_stdin()
    var rows = List[List[String]]()
    for line in text.split("\n"):
        if line.byte_length() > 0:
            var l = String(line)
            if lazy and sep == ",":
                rows.append(_split_csv_lazy(l))
            else:
                rows.append(_split_fields(l, sep))
    if fields_per_record > 0:
        for r in range(len(rows)):
            if len(rows[r]) != fields_per_record:
                raise Error(
                    "table: expected "
                    + String(fields_per_record)
                    + " fields per record, got "
                    + String(len(rows[r]))
                )
    if len(rows) == 0:
        raise Error("table: no input")
    var border = rounded_border()
    if border_name == "rounded":
        border = rounded_border()
    elif border_name == "thick":
        border = thick_border()
    elif border_name == "normal":
        border = normal_border()
    elif border_name == "hidden":
        border = hidden_border()
    elif border_name == "double":
        border = double_border()
    elif border_name == "none":
        border = no_border()
    else:
        raise Error("table: unknown border: " + border_name)
    var t = Table().border_set(border)
    if width > 0:
        t = t.width_set(width)
    if height > 0:
        t = t.height_set(height)
    if len(widths) > 0:
        t.widths = widths.copy()
    var has_columns = len(columns) > 0
    var use_header = has_columns or not no_header
    var start = 0
    if use_header:
        if has_columns:
            t = t.set_headers_list(columns.copy())
        else:
            t = t.set_headers_list(rows[0].copy())
            start = 1
    var body = List[List[String]]()
    for r in range(start, len(rows)):
        body.append(rows[r].copy())
    if not print_flag and len(body) > 0:
        # Interactive mode (upstream default): pick a row on the tty and
        # print it (or one 1-based column of it). Without a terminal —
        # piped smoke tests, CI — fall through to the static render.
        var tkfd = _key_fd(file.byte_length() == 0)
        if tkfd >= 0 and is_terminal(tkfd):
            var labels = List[String]()
            for r in range(len(body)):
                labels.append(sep.join(body[r]))
            var tf = FormField.choose("t", labels.copy())
            var tform = _wrap_form(tf^)
            _apply_size(tform, fr)
            _run(tform, tkfd, table_timeout)
            var picked = tform.groups[0][0].value()
            var row = body[0].copy()
            for r in range(len(labels)):
                if labels[r] == picked:
                    row = body[r].copy()
                    break
            if return_column >= 1 and return_column <= len(row):
                print(_csv_field(row[return_column - 1], sep))
            else:
                var fields = List[String]()
                for c in range(len(row)):
                    fields.append(_csv_field(row[c], sep))
                print(sep.join(fields))
            return
    t = t.rows(body)
    print(t.render())


def cmd_filter(mut fr: FlagReader, args: List[String]) raises:
    """Fuzzy-filter lines (stdin or positional) by --value and print the
    matches, or pick interactively when no --value is given."""
    var query = _str(fr, "value")
    var limit = _int(fr, "limit")
    var no_limit = _bool(fr, "no-limit")
    var header = _str(fr, "header")
    var select_if_one = _bool(fr, "select-if-one")
    var strict = _bool(fr, "strict")
    var fuzzy = _bool(fr, "fuzzy")
    # --no-sort is the deprecated spelling of --fuzzy-sort=false.
    var fuzzy_sort = _bool(fr, "fuzzy-sort") and not _bool(fr, "no-sort")
    var input_delim = _str(fr, "input-delimiter")
    var output_delim = _str(fr, "output-delimiter")
    var selected = List[String]()
    var selected_raw = _str(fr, "selected")
    if selected_raw.byte_length() > 0:
        for part in selected_raw.split(","):
            selected.append(String(part))
    var indicator_flag = _str(fr, "indicator")
    var reverse_flag = _bool(fr, "reverse")
    var lines = List[String]()
    var from_stdin = False
    if len(args) > 0:
        for k in range(len(args)):
            lines.append(args[k])
    else:
        from_stdin = True
        var text = _read_stdin()
        if _bool(fr, "strip-ansi"):
            text = strip_ansi(text)
        lines = _split_delim(text, input_delim)
    if select_if_one and len(lines) == 1 and query.byte_length() == 0:
        var only = lines[0]
        print(only)
        return
    var kfd = _key_fd(from_stdin)
    if query.byte_length() == 0 and kfd >= 0 and len(lines) > 0:
        if reverse_flag:
            # Display from the bottom: present the list reversed; the
            # picked value is unchanged.
            var rev = List[String]()
            for k in range(len(lines) - 1, -1, -1):
                rev.append(lines[k])
            lines = rev^
        var f = FormField.choose("f", lines.copy())
        if no_limit:
            var select_all = "*" in selected
            var pre = List[Bool]()
            for k in range(len(lines)):
                pre.append(select_all or lines[k] in selected)
            f = FormField.multiple("f", lines.copy())
            f.multi = MultiSelectState(lines.copy(), pre)
            f.multi.limit = 0
            f.multi.filtering = True
        else:
            f.select.filtering = True
            if len(selected) > 0:
                for k in range(len(lines)):
                    if lines[k] == selected[0]:
                        f.select.value = k
                        f.select.selected = k
                        break
        f.title = header
        f.placeholder = _str(fr, "placeholder")
        f.prompt = _str(fr, "prompt")
        var form = _wrap_form(f^, _bool(fr, "show-help"))
        form.cursor_prefix = indicator_flag
        if no_limit:
            form.on_prefix = _str(fr, "selected-prefix")
            form.off_prefix = _str(fr, "unselected-prefix")
        _apply_size(form, fr)
        _run(form, kfd, _timeout_ms(fr))
        var picked = form.groups[0][0].value()
        if no_limit:
            var kept = List[String]()
            for part in picked.split(","):
                if part.byte_length() > 0:
                    kept.append(String(part))
            if len(kept) > 0:
                print(output_delim.join(kept))
        else:
            print(picked)
        return
    if query.byte_length() == 0:
        if len(lines) > 0:
            print(output_delim.join(lines))
        return
    var matches = List[String]()
    if fuzzy:
        var ms = find(query, lines) if fuzzy_sort else find_no_sort(query, lines)
        for m in ms:
            matches.append(m.str)
    else:
        var needle = query.lower()
        for k in range(len(lines)):
            if String(lines[k]).lower().startswith(needle):
                matches.append(lines[k])
    if select_if_one and len(matches) == 1:
        var onlym = matches[0]
        print(onlym)
        return
    if len(matches) == 0:
        # strict=false returns the filter text itself; --quiet-empty stays
        # silent either way (there is no diagnostic to suppress here).
        if not strict:
            print(query)
        return
    var eff_limit = 0 if no_limit else limit
    var shown = List[String]()
    for k in range(len(matches)):
        if eff_limit > 0 and len(shown) >= eff_limit:
            break
        shown.append(matches[k])
    print(output_delim.join(shown))


def _time_layout(name: String) -> String:
    if name == "kitchen":
        return "3:04PM"
    if name == "rfc3339":
        return "2006-01-02T15:04:05Z07:00"
    if name == "ansic":
        return "Mon Jan _2 15:04:05 2006"
    if name == "stamp":
        return "Jan _2 15:04:05"
    if name == "datetime":
        return "2006-01-02 15:04:05"
    return name


def _printf_format(fmt: String, fargs: List[String]) -> String:
    """Minimal printf: `%s`/`%v`/`%d` consume the next arg, `%%` is `%`."""
    var out = String()
    var ai = 0
    var i = 0
    var n = fmt.byte_length()
    while i < n:
        var c = String(fmt[byte=i : i + 1])
        if c == "%" and i + 1 < n:
            var nxt = String(fmt[byte = i + 1 : i + 2])
            if nxt == "%":
                out += "%"
                i += 2
                continue
            if nxt == "s" or nxt == "v" or nxt == "d":
                if ai < len(fargs):
                    out += fargs[ai]
                    ai += 1
                i += 2
                continue
        out += c
        i += 1
    return out^


def cmd_log(mut fr: FlagReader, args: List[String]) raises:
    """`gum log [--level L] [--prefix P] [--time FMT] [--formatter F]
    [--file F] [--format] msg [args...]` on top of tui.log. GUM_LOG_LEVEL
    maps onto the level default through the generic env fallback."""
    var level = _str(fr, "level")
    var prefix = _str(fr, "prefix")
    var time_name = _str(fr, "time")
    var formatter = _str(fr, "formatter")
    if not _changed(fr, "formatter") and _bool(fr, "structured"):
        formatter = "logfmt"
    var use_format = _bool(fr, "format")
    var file = _str(fr, "file")
    if len(args) == 0:
        raise Error("log: no message given")
    if (
        level != "none"
        and level != "debug"
        and level != "info"
        and level != "warn"
        and level != "error"
        and level != "fatal"
    ):
        raise Error("log: unknown level: " + level)
    var msg = args[0]
    var rest = List[String]()
    for k in range(1, len(args)):
        rest.append(args[k])
    var kvs = List[Value]()
    if use_format:
        msg = _printf_format(msg, rest)
    else:
        var j = 0
        while j + 1 < len(rest):
            kvs.append(v_str(rest[j]))
            kvs.append(v_str(rest[j + 1]))
            j += 2
    var sink = SINK_BUFFER if file.byte_length() > 0 else SINK_STDOUT
    var opts = Options()
    opts.level = DEBUG
    var lg = Logger(sink, opts^)
    if prefix.byte_length() > 0:
        lg.set_prefix(prefix)
    if time_name.byte_length() > 0:
        lg.set_report_timestamp(True)
        lg.set_time_format(_time_layout(time_name))
    if formatter == "json":
        lg.set_formatter(JSON)
    elif formatter == "logfmt":
        lg.set_formatter(LOGFMT)
    var is_fatal = level == "fatal"
    if level == "none":
        lg.print(msg, kvs)
    elif level == "debug":
        lg.debug(msg, kvs)
    elif level == "info":
        lg.info(msg, kvs)
    elif level == "warn":
        lg.warn(msg, kvs)
    elif is_fatal and file.byte_length() > 0:
        # Logger.fatal exits before a buffered file write could flush.
        lg.error(msg, kvs)
    elif is_fatal:
        lg.fatal(msg, kvs)  # exits 1 itself
    elif level == "error":
        lg.error(msg, kvs)
    if file.byte_length() > 0:
        _append_file(file, lg.output())
    if is_fatal:
        exit(1)


def _shell_quote(a: String) -> String:
    return "'" + String(a).replace("'", "'\\''") + "'"


def _system(cmd: String) -> Int:
    var buf = List[UInt8]()
    for b in cmd.as_bytes():
        buf.append(b)
    buf.append(0)
    return Int(external_call["system", c_int](buf.unsafe_ptr()))


def _spinner_def(name: String) raises -> SpinnerDef:
    if name == "line":
        return _spn_line()
    if name == "dot":
        return _spn_dot()
    if name == "minidot":
        return _spn_minidot()
    if name == "jump":
        return _spn_jump()
    if name == "pulse":
        return _spn_pulse()
    if name == "points":
        return _spn_points()
    if name == "globe":
        return _spn_globe()
    if name == "moon":
        return _spn_moon()
    if name == "monkey":
        return _spn_monkey()
    if name == "meter":
        return _spn_meter()
    if name == "hamburger":
        return _spn_hamburger()
    raise Error("spin: unknown spinner: " + name)


def _spin_animated(
    cmdline: String,
    title: String,
    frames: List[String],
    align_right: Bool,
    show_output: Bool,
    show_stdout: Bool,
    show_stderr: Bool,
    show_error: Bool,
) raises:
    """Run `cmdline` in the background, animate the spinner on stderr until
    it finishes, replay the requested streams, exit with its status."""
    var base = "/tmp/gum-spin-" + String(now_ms())
    var out_path = base + ".out"
    var err_path = base + ".err"
    var rc_path = base + ".rc"
    var script = (
        "( "
        + cmdline
        + " ) >"
        + out_path
        + " 2>"
        + err_path
        + "; echo $? >"
        + rc_path
    )
    _ = _system("sh -c " + _shell_quote(script) + " &")
    var st = Style().foreground(color("212"))
    var i = 0
    _ = write_fd(2, "\x1b[?25l")
    while not exists(rc_path):
        var frame = frames[i % len(frames)]
        var disp = title + " " + st.render(frame) if align_right else (
            st.render(frame) + " " + title
        )
        _ = write_fd(2, "\r" + disp)
        i += 1
        _ = external_call["usleep", c_int](c_int(80000))
    _ = write_fd(2, "\r\x1b[2K\x1b[?25h")
    var code = (_system("exit $(cat " + rc_path + ")") >> 8) & 255
    if show_output or show_stdout:
        _ = _system("cat " + out_path)
    if show_output or show_stderr:
        _ = _system("cat " + err_path + " >&2")
    if show_error and code != 0:
        _ = _system("cat " + out_path)
        _ = _system("cat " + err_path + " >&2")
    _ = _system("rm -f " + out_path + " " + err_path + " " + rc_path)
    exit(code)


def cmd_spin(mut fr: FlagReader, args: List[String]) raises:
    """Run `gum spin [--title T] [--show-output] -- cmd args...`.

    Output is hidden by default; --show-stdout/--show-stderr pass one
    stream through, --show-output passes both, and --show-error replays
    the captured output only when the command fails.
    """
    var title = _str(fr, "title")
    var show_output = _bool(fr, "show-output")
    var show_error = _bool(fr, "show-error")
    var show_stdout = _bool(fr, "show-stdout")
    var show_stderr = _bool(fr, "show-stderr")
    var sdef = _spinner_def(_str(fr, "spinner"))
    var align = _str(fr, "align")
    if align != "left" and align != "right":
        raise Error("spin: unknown align: " + align)
    var tmo = _timeout_ms(fr)
    if len(args) == 0:
        raise Error("spin: no command given")
    var cmdline = String()
    for k in range(len(args)):
        var a = args[k]
        cmdline += _shell_quote(a) + " "
    if tmo > 0:
        # GNU timeout kills the command at the deadline and exits 124.
        var secs = String(Float64(tmo) / 1000.0)
        var prefixed = "timeout " + secs + "s "
        prefixed += cmdline
        cmdline = prefixed^
    var frames = sdef.frames.copy()
    if is_terminal(2):
        _spin_animated(
            cmdline,
            title,
            frames.copy(),
            align == "right",
            show_output,
            show_stdout,
            show_stderr,
            show_error,
        )
    var st = Style().foreground(color("212"))
    var first = String()
    if len(frames) > 0:
        var f0 = frames[0]
        first = String(f0.strip())
    if align == "right":
        print(title + " " + st.render(first))
    else:
        print(st.render(first) + " " + title)
    if show_error and not show_output and not show_stdout and not show_stderr:
        var base = "/tmp/gum-spin-" + String(now_ms()) + ".out"
        var rc = _system(cmdline + ">" + base + " 2>&1")
        var code = (rc >> 8) & 255
        if code != 0:
            _ = _system("cat " + base)
        _ = _system("rm -f " + base)
        exit(code)
    var redir = String()
    if not show_output:
        if show_stdout and not show_stderr:
            redir = " 2>/dev/null"
        elif show_stderr and not show_stdout:
            redir = " 1>/dev/null"
        elif not show_stdout and not show_stderr:
            redir = " >/dev/null 2>&1"
    var rc2 = _system(cmdline + redir)
    exit((rc2 >> 8) & 255)


def _template_args(expr: String) -> List[String]:
    """Split `Func "a" "b"` into [Func, a, b] (double-quoted strings)."""
    var out = List[String]()
    var cur = String()
    var in_q = False
    var have = False
    for cp in expr.codepoint_slices():
        var c = String(cp)
        if c == '"':
            if in_q:
                out.append(cur^)
                cur = String()
                have = False
            in_q = not in_q
        elif c == " " and not in_q:
            if have:
                out.append(cur^)
                cur = String()
                have = False
        else:
            cur += c
            have = True
    if have:
        out.append(cur^)
    return out^


def _template_call(parts: List[String]) -> String:
    if len(parts) == 0:
        return String()
    var f = parts[0]
    var text = String(" ").join(parts[1:]) if len(parts) > 1 else String()
    if f == "Bold":
        return "\x1b[1m" + text + "\x1b[0m"
    if f == "Italic":
        return "\x1b[3m" + text + "\x1b[0m"
    if f == "Underline":
        return "\x1b[4m" + text + "\x1b[0m"
    if f == "Faint":
        return "\x1b[2m" + text + "\x1b[0m"
    if f == "Strikethrough":
        return "\x1b[9m" + text + "\x1b[0m"
    if (f == "Foreground" or f == "Background") and len(parts) >= 3:
        var body = String(" ").join(parts[2:])
        try:
            var st = Style()
            if f == "Foreground":
                st = st.foreground(color(parts[1]))
            else:
                st = st.background(color(parts[1]))
            return st.render(body)
        except:
            return body
    return text


def _render_template(text: String) -> String:
    var out = String()
    var rest = text.copy()
    while True:
        var af = rest.find("{{")
        if not af:
            break
        var a = af.value()
        var tail = String(rest[byte = a + 2 :])
        var bf = tail.find("}}")
        if not bf:
            break
        var b = bf.value()
        out += String(rest[byte=0:a])
        out += _template_call(_template_args(String(String(tail[byte=0:b]).strip())))
        rest = String(tail[byte = b + 2 :])
    out += rest
    return out^


def _emoji(text: String) -> String:
    var names = List[String]()
    var glyphs = List[String]()
    names.append(":smile:")
    glyphs.append("\U0001F604")
    names.append(":heart:")
    glyphs.append("\u2764\ufe0f")
    names.append(":rocket:")
    glyphs.append("\U0001F680")
    names.append(":tada:")
    glyphs.append("\U0001F389")
    names.append(":thumbsup:")
    glyphs.append("\U0001F44D")
    names.append(":fire:")
    glyphs.append("\U0001F525")
    names.append(":sparkles:")
    glyphs.append("\u2728")
    names.append(":warning:")
    glyphs.append("\u26a0\ufe0f")
    var out = text.copy()
    for i in range(len(names)):
        out = out.replace(names[i], glyphs[i])
    return out^


def _print_rendered(rendered: String):
    """Print a glamour render, trimming one trailing newline (the render's
    own terminator) so `print` does not add a second blank line."""
    var out = rendered.copy()
    if out.endswith("\n"):
        var n = out.byte_length() - 1
        var cut = String(out[byte=0:n])
        out = cut^
    print(out)


def cmd_format(mut fr: FlagReader, args: List[String]) raises:
    """Format text: markdown/code via tui.glamour, template/emoji local."""
    var ftype = _str(fr, "type")
    if (
        ftype != "markdown"
        and ftype != "template"
        and ftype != "code"
        and ftype != "emoji"
    ):
        raise Error("format: unknown type: " + ftype)
    var theme = _str(fr, "theme")
    var language = _str(fr, "language")
    var text = String()
    if len(args) == 0:
        text = _read_stdin()
        if _bool(fr, "strip-ansi"):
            text = strip_ansi(text)
    else:
        text = String("\n").join(args)
    if ftype == "template":
        print(_render_template(text))
        return
    if ftype == "emoji":
        print(_emoji(text))
        return
    if ftype == "code":
        _print_rendered(highlight_code(text, language, theme))
        return
    var opts = RenderOptions(0, theme, False)
    _print_rendered(render_markdown(text, opts))


def _file_size(path: String) -> Int:
    """Entry size in bytes for the filepicker size column (0 on error)."""
    try:
        return Int(getsize(path))
    except:
        return 0


def _load_dirs(
    path: String,
    depth: Int,
    mut dirs: Dict[String, List[FileEntry]],
    hidden: Bool = False,
) raises:
    """Snapshot `path` (and subdirectories up to `depth`) for the picker."""
    var entries = List[FileEntry]()
    var names = listdir(path)
    for a in range(1, len(names)):
        var key = names[a]
        var b = a - 1
        while b >= 0 and names[b] > key:
            names[b + 1] = names[b]
            b -= 1
        names[b + 1] = key
    for n in names:
        if n.startswith(".") and not hidden:
            continue
        var full = path + "/" + n if path != "/" else "/" + n
        var d = isdir(full)
        entries.append(FileEntry(n, d, "drwxr-xr-x" if d else "-rw-r--r--", _file_size(full)))
        if d and depth > 0:
            try:
                _load_dirs(full, depth - 1, dirs, hidden)
            except:
                pass
    dirs[path] = entries^


def cmd_file(mut fr: FlagReader, args: List[String]) raises:
    """`gum file [path]`: pick a file and print its path."""
    var root = args[0] if len(args) > 0 else String(".")
    var hidden = _bool(fr, "all")
    var dirs = Dict[String, List[FileEntry]]()
    _load_dirs(root, 2, dirs, hidden)
    var f = FormField.filepicker("f")
    f.fp = FilePickerState(root, dirs^)
    f.fp.show_hidden = hidden
    f.fp.show_permissions = _bool(fr, "permissions")
    f.fp.cursor_text = _str(fr, "cursor")
    f.fp.show_size = _bool(fr, "size")
    f.fp.file_allowed = _bool(fr, "file")
    f.fp.dir_allowed = _bool(fr, "directory")
    var header = _str(fr, "header")
    if header.byte_length() > 0:
        f.title = header
    var form = _wrap_form(f^, _bool(fr, "show-help"))
    _apply_size(form, fr)
    _run(form, 0, _timeout_ms(fr))
    print(form.groups[0][0].value())


def _pad_num(n: Int, width: Int) -> String:
    var s = String(n)
    while s.byte_length() < width:
        var padded = " " + s
        s = padded^
    return s^


def cmd_pager(mut fr: FlagReader, args: List[String]) raises:
    """`gum pager [text]`: scroll text with j/k, space/b, g/G; q quits."""
    var content = String()
    var from_stdin = False
    if len(args) == 0:
        from_stdin = True
        content = _read_stdin()
    else:
        content = String("\n").join(args)
    var show_lines = _bool(fr, "show-line-numbers")
    var soft_wrap = _bool(fr, "soft-wrap")
    var kfd = _key_fd(from_stdin)
    var out_fd = 1 if is_terminal(1) else 2
    if kfd < 0 or not is_terminal(out_fd):
        # Pipe path stays plain text; line numbers are an interactive-frame
        # concern (prefixing here would corrupt piped output).
        print(content)
        return
    var w = 80
    var h = 24
    try:
        var sz = window_size_fd(out_fd)
        if sz[0] > 0:
            w = sz[0]
            h = sz[1]
    except:
        pass
    var tmo = _timeout_ms(fr)
    var deadline = now_ms() + tmo if tmo > 0 else 0
    var timed_out = False
    var vp = Viewport(w, h - 1)
    vp.soft_wrap = soft_wrap
    vp.set_content(content)
    var total_lines = len(content.split("\n"))
    var num_width = String(total_lines).byte_length()
    var saved = make_raw(kfd) if is_terminal(kfd) else TermiosState()
    var raw = is_terminal(kfd)
    _ = write_fd(out_fd, "\x1b[?1049h\x1b[?25l")
    try:
        while True:
            var lines = vp.visible_lines()
            var frame = String("\x1b[H\x1b[2J")
            for idx in range(len(lines)):
                var l = lines[idx]
                if show_lines:
                    # With soft-wrap the viewport row index only
                    # approximates the source line; unwrapped it is exact.
                    var num = vp.y_offset + idx + 1
                    frame += _pad_num(num, num_width) + " " + l + "\r\n"
                else:
                    frame += l + "\r\n"
            var pct = Int(vp.scroll_percent() * 100.0)
            frame += "\x1b[7m " + String(pct) + "% (q to quit) \x1b[0m"
            _ = write_fd(out_fd, frame)
            if deadline > 0 and now_ms() >= deadline:
                timed_out = True
                break
            if poll_fd(kfd, 200) <= 0:
                continue
            var chunk = List[UInt8]()
            var n = read_fd(kfd, chunk)
            if n == 0:
                break
            var k = String(unsafe_from_utf8=chunk)
            if k == "q" or k == "\x03" or k == "\x1b":
                break
            elif k == "j" or k == "\x1b[B":
                vp.scroll_down(1)
            elif k == "k" or k == "\x1b[A":
                vp.scroll_up(1)
            elif k == " " or k == "f":
                vp.page_down()
            elif k == "b":
                vp.page_up()
            elif k == "g":
                _ = vp.goto_top()
            elif k == "G":
                _ = vp.goto_bottom()
    except:
        pass
    _ = write_fd(out_fd, "\x1b[?25h\x1b[?1049l")
    if raw:
        restore(kfd, saved)
    if timed_out:
        exit(124)


def usage() -> String:
    return (
        "A tool for glamorous shell scripts.\n\nUsage: gum <command>\n\n"
        "Commands:\n  choose   Choose an option from a list\n"
        "  confirm  Ask a yes/no question\n"
        "  input    Prompt for some input\n"
        "  file    Pick a file from a folder\n"
        "  filter  Filter lines with fuzzy matching\n"
        "  format  Format text (markdown-lite)\n"
        "  join     Join text vertically or horizontally\n"
        "  style    Apply coloring, borders, spacing to text\n"
        "  log     Log messages to the terminal\n"
        "  pager   Scroll through text\n"
        "  spin    Run a command with a title\n"
        "  table   Render separated rows as a table\n"
        "  version  Print the version\n  write    Prompt for long-form text"
    )


def _add_cmd(
    mut tree: CommandTree[NoState],
    root: CommandId,
    name: String,
    use: String,
    short: String,
) raises -> CommandId:
    var c = Command[NoState](use)
    c.short = short
    c.hooks.run = name
    return tree.add_command(root, c^)


def _build() raises -> CommandTree[NoState]:
    var root = Command[NoState]("gum")
    root.short = "A tool for glamorous shell scripts"
    var tree = CommandTree[NoState](root^, NoState())
    var r = tree.root()
    var tmo = "Timeout until command aborts without a selection (e.g. 5s)"

    var fs_choose = tree.flags(
        _add_cmd(tree, r, "choose", "choose [options...]", "Choose an option from a list")
    )
    _ = fs_choose[].string("header", "", "Header value")
    _ = fs_choose[].int("limit", 1, "Maximum number of options to pick")
    _ = fs_choose[].bool("no-limit", False, "Pick unlimited number of options")
    _ = fs_choose[].bool("ordered", False, "Maintain the order of the selected options")
    _ = fs_choose[].int("height", 0, "Height of the component")
    _ = fs_choose[].string(
        "cursor", "> ", "Prefix to show on item that corresponds to the cursor position"
    )
    _ = fs_choose[].bool("show-help", True, "Show help keybinds")
    _ = fs_choose[].string("timeout", "", tmo)
    _ = fs_choose[].string(
        "cursor-prefix", "• ", "Prefix to show on the cursor item (hidden if limit is 1)"
    )
    _ = fs_choose[].string(
        "selected-prefix", "✓ ", "Prefix to show on selected items (hidden if limit is 1)"
    )
    _ = fs_choose[].string(
        "unselected-prefix",
        "• ",
        "Prefix to show on unselected items (hidden if limit is 1)",
    )
    _ = fs_choose[].string(
        "selected", "", "Options that should start as selected (comma-separated)"
    )
    _ = fs_choose[].bool(
        "select-if-one", False, "Select the only match without prompting"
    )
    _ = fs_choose[].string(
        "input-delimiter", "\n", "Option delimiter when reading from STDIN"
    )
    _ = fs_choose[].string(
        "output-delimiter", "\n", "Option delimiter when writing to STDOUT"
    )
    _ = fs_choose[].string(
        "label-delimiter",
        "",
        "Allows to set a delimiter, so options can be set as label:value",
    )
    _ = fs_choose[].bool(
        "strip-ansi", True, "Strip ANSI sequences when reading from STDIN"
    )
    _ = fs_choose[].bool(
        "quiet-empty", False, "Do not print diagnostics if no options are selected"
    )
    _ = fs_choose[].int("width", 0, "Width of the component")

    var fs_confirm = tree.flags(
        _add_cmd(tree, r, "confirm", "confirm [prompt]", "Ask a yes/no question")
    )
    _ = fs_confirm[].bool("default", True, "Default confirmation action")
    _ = fs_confirm[].bool("show-output", False, "Print prompt and chosen action to output")
    _ = fs_confirm[].string("affirmative", "Yes", "The title of the affirmative action")
    _ = fs_confirm[].string("negative", "No", "The title of the negative action")
    _ = fs_confirm[].string("prompt", "Are you sure?", "Prompt to display")
    _ = fs_confirm[].bool("show-help", True, "Show help key binds")
    _ = fs_confirm[].string("timeout", "", tmo)

    var fs_file = tree.flags(
        _add_cmd(tree, r, "file", "file [path]", "Pick a file from a folder")
    )
    _ = fs_file[].string("cursor", ">", "The cursor character", "c")
    _ = fs_file[].bool("all", False, "Show hidden and 'dot' files", "a")
    _ = fs_file[].bool("permissions", True, "Show file permissions", "p")
    _ = fs_file[].bool("size", True, "Show file size", "s")
    _ = fs_file[].bool("file", True, "Allow files selection")
    _ = fs_file[].bool("directory", False, "Allow directories selection")
    _ = fs_file[].bool("show-help", True, "Show help key binds")
    _ = fs_file[].string("timeout", "", tmo)
    _ = fs_file[].string("header", "", "Header value")
    _ = fs_file[].int("height", 0, "Height of the component")
    _ = fs_file[].int("width", 0, "Width of the component")

    var fs_filter = tree.flags(
        _add_cmd(tree, r, "filter", "filter", "Filter lines with fuzzy matching")
    )
    _ = fs_filter[].string("indicator", "•", "Character for selection")
    _ = fs_filter[].int("limit", 1, "Maximum number of options to pick")
    _ = fs_filter[].bool("no-limit", False, "Pick unlimited number of options")
    _ = fs_filter[].bool(
        "select-if-one", False, "Select the only match without prompting"
    )
    _ = fs_filter[].string(
        "selected", "", "Options that should start as selected (comma-separated)"
    )
    _ = fs_filter[].bool("show-help", True, "Show help keybinds")
    _ = fs_filter[].bool(
        "strict", True, "Only returns if anything matched. Otherwise return Filter"
    )
    _ = fs_filter[].string(
        "selected-prefix",
        " ◉ ",
        "Character to indicate selected items (hidden if limit is 1)",
    )
    _ = fs_filter[].string(
        "unselected-prefix",
        " ○ ",
        "Character to indicate unselected items (hidden if limit is 1)",
    )
    _ = fs_filter[].string("header", "", "Header value")
    _ = fs_filter[].string("placeholder", "Filter...", "Placeholder value")
    _ = fs_filter[].string("prompt", "> ", "Prompt to display")
    _ = fs_filter[].int("width", 0, "Width of the component")
    _ = fs_filter[].int("height", 0, "Height of the component")
    _ = fs_filter[].string("value", "", "Initial value")
    _ = fs_filter[].bool("reverse", False, "Display from the bottom of the screen")
    _ = fs_filter[].bool(
        "fuzzy", True, "Enable fuzzy matching; otherwise match from start of word"
    )
    _ = fs_filter[].bool("fuzzy-sort", True, "Sort fuzzy results by their scores")
    _ = fs_filter[].bool("no-sort", False, "Do not sort results")
    _ = fs_filter[].string("timeout", "", tmo)
    _ = fs_filter[].string(
        "input-delimiter", "\n", "Option delimiter when reading from STDIN"
    )
    _ = fs_filter[].string(
        "output-delimiter", "\n", "Option delimiter when writing to STDOUT"
    )
    _ = fs_filter[].bool(
        "strip-ansi", True, "Strip ANSI sequences when reading from STDIN"
    )
    _ = fs_filter[].bool(
        "quiet-empty", False, "Do not print diagnostics if no options are selected"
    )

    var fs_format = tree.flags(
        _add_cmd(tree, r, "format", "format [text...]", "Format text (markdown-lite)")
    )
    _ = fs_format[].string(
        "theme", "pink", "Glamour theme to use for markdown formatting"
    )
    _ = fs_format[].string("language", "", "Programming language to parse code", "l")
    _ = fs_format[].bool(
        "strip-ansi", True, "Strip ANSI sequences when reading from STDIN"
    )
    _ = fs_format[].string(
        "type", "markdown", "Format to use (markdown,template,code,emoji)", "t"
    )

    var fs_input = tree.flags(
        _add_cmd(tree, r, "input", "input", "Prompt for some input")
    )
    _ = fs_input[].string("placeholder", "Type something...", "Placeholder value")
    _ = fs_input[].string("prompt", "> ", "Prompt to display")
    _ = fs_input[].string("cursor.mode", "blink", "Cursor mode")
    _ = fs_input[].string("value", "", "Initial value")
    _ = fs_input[].int("char-limit", 400, "Maximum value length (0 for no limit)")
    _ = fs_input[].int("width", 0, "Width of the component")
    _ = fs_input[].bool("password", False, "Mask input characters")
    _ = fs_input[].bool("show-help", True, "Show help keybinds")
    _ = fs_input[].string("header", "", "Header value")
    _ = fs_input[].string("timeout", "", tmo)
    _ = fs_input[].bool(
        "strip-ansi", True, "Strip ANSI sequences when reading from STDIN"
    )
    _ = fs_input[].int("height", 0, "Height of the component")

    var fs_join = tree.flags(
        _add_cmd(
            tree, r, "join", "join <text...>", "Join text vertically or horizontally"
        )
    )
    _ = fs_join[].string("align", "left", "Text alignment (left, center, right)")
    _ = fs_join[].bool(
        "horizontal", False, "Join (potentially multi-line) strings horizontally"
    )
    _ = fs_join[].bool(
        "vertical", False, "Join (potentially multi-line) strings vertically"
    )

    var fs_log = tree.flags(
        _add_cmd(tree, r, "log", "log <message> [key value...]", "Log messages to the terminal")
    )
    _ = fs_log[].string("file", "", "Log to file", "o")
    _ = fs_log[].bool("format", False, "Format message using printf", "f")
    _ = fs_log[].string("formatter", "text", "Output format: text, json, logfmt")
    _ = fs_log[].string("level", "none", "The log level to use", "l")
    _ = fs_log[].string("prefix", "", "Prefix to print before the message")
    _ = fs_log[].bool("structured", False, "Use structured logging", "s")
    _ = fs_log[].string(
        "time",
        "",
        "Timestamp format: kitchen, rfc3339, ansic, stamp, datetime or a Go layout",
        "t",
    )

    var fs_pager = tree.flags(
        _add_cmd(tree, r, "pager", "pager [text]", "Scroll through text")
    )
    _ = fs_pager[].bool("show-line-numbers", True, "Show line numbers")
    _ = fs_pager[].bool("soft-wrap", True, "Soft wrap lines")
    _ = fs_pager[].string("timeout", "", tmo)

    var fs_spin = tree.flags(
        _add_cmd(tree, r, "spin", "spin -- <command...>", "Run a command with a title")
    )
    _ = fs_spin[].string("title", "Loading...", "Text to display to user while spinning")
    _ = fs_spin[].bool("show-output", False, "Show output of command while spinning")
    _ = fs_spin[].bool(
        "show-error", False, "Show output of command only if the command fails"
    )
    _ = fs_spin[].bool("show-stdout", False, "Show STDOUT output")
    _ = fs_spin[].bool("show-stderr", False, "Show STDERR output")
    _ = fs_spin[].string("spinner", "dot", "Spinner type", "s")
    _ = fs_spin[].string(
        "align", "left", "Alignment of spinner with regard to the title", "a"
    )
    _ = fs_spin[].string("timeout", "", tmo)

    var fs_style = tree.flags(
        _add_cmd(
            tree,
            r,
            "style",
            "style [text...]",
            "Apply coloring, borders, spacing to text",
        )
    )
    _ = fs_style[].bool("trim", False, "Trim whitespaces on every input line")
    _ = fs_style[].bool(
        "strip-ansi", True, "Strip ANSI sequences when reading from STDIN"
    )
    _ = fs_style[].bool("bold", False, "Apply bold formatting")
    _ = fs_style[].bool("italic", False, "Apply italic formatting")
    _ = fs_style[].bool("underline", False, "Apply underline formatting")
    _ = fs_style[].bool("strikethrough", False, "Apply strikethrough formatting")
    _ = fs_style[].bool("faint", False, "Apply faintness formatting")
    _ = fs_style[].string("foreground", "", "Foreground color")
    _ = fs_style[].string("background", "", "Background color")
    _ = fs_style[].string("align", "", "Text alignment (left, center, right)")
    _ = fs_style[].string(
        "border",
        "",
        "Border style (none, normal, rounded, thick, double, hidden, block, ascii)",
    )
    _ = fs_style[].string("border-background", "", "Border background color")
    _ = fs_style[].string("border-foreground", "", "Border foreground color")
    _ = fs_style[].string("padding", "", "Padding as vertical and horizontal, e.g. 1 2")
    _ = fs_style[].string("margin", "", "Margin as vertical and horizontal, e.g. 1 2")
    _ = fs_style[].int("width", 0, "Width of the component")
    _ = fs_style[].int("height", 0, "Height of the component")

    var fs_table = tree.flags(
        _add_cmd(tree, r, "table", "table", "Render separated rows as a table")
    )
    _ = fs_table[].string("separator", ",", "Field separator", "s")
    _ = fs_table[].string("columns", "", "Column names", "c")
    _ = fs_table[].string("widths", "", "Column widths", "w")
    _ = fs_table[].int("height", 0, "Table height")
    _ = fs_table[].bool("print", False, "static print", "p")
    _ = fs_table[].string("file", "", "file path", "f")
    _ = fs_table[].string("border", "rounded", "border style", "b")
    _ = fs_table[].bool(
        "lazy-quotes",
        False,
        "If LazyQuotes is true, a quote may appear in an unquoted field and a non-doubled quote may appear in a quoted field",
    )
    _ = fs_table[].int(
        "fields-per-record", 0, "Sets the number of expected fields per record"
    )
    _ = fs_table[].int(
        "return-column",
        0,
        "Which column number should be returned instead of whole row as string. Default=0 returns whole Row",
        "r",
    )
    _ = fs_table[].string("timeout", "", tmo)
    _ = fs_table[].int("width", 0, "Width of the component")
    _ = fs_table[].bool("no-header", False, "Treat the first row as data, not a header")

    _ = _add_cmd(tree, r, "version", "version", "Print the version")

    var fs_write = tree.flags(
        _add_cmd(tree, r, "write", "write", "Prompt for long-form text")
    )
    _ = fs_write[].int("width", 0, "Width of the component")
    _ = fs_write[].int("height", 0, "Height of the component")
    _ = fs_write[].string("header", "", "Header value")
    _ = fs_write[].string("placeholder", "", "Placeholder value")
    _ = fs_write[].string("prompt", "┃ ", "Prompt to display")
    _ = fs_write[].bool("show-cursor-line", False, "Show cursor line")
    _ = fs_write[].bool("show-line-numbers", False, "Show line numbers")
    _ = fs_write[].string("value", "", "Initial value")
    _ = fs_write[].int("char-limit", 0, "Maximum value length (0 for no limit)")
    _ = fs_write[].int("max-lines", 0, "Maximum number of lines (0 for no limit)")
    _ = fs_write[].bool("show-help", True, "Show help key binds")
    _ = fs_write[].string("cursor.mode", "blink", "Cursor mode")
    _ = fs_write[].string("timeout", "", tmo)
    _ = fs_write[].bool(
        "strip-ansi", True, "Strip ANSI sequences when reading from STDIN"
    )
    return tree^


def _hook(slot: Int, tag: String, mut inv: Invocation[NoState]) raises:
    """Dispatch to the cmd_* functions with typed flag access."""
    if slot != SLOT_RUN:
        return
    var fr = FlagReader(tag, inv.flags())
    var args = inv.args()
    if tag == "version":
        print("gum version " + VERSION)
    elif tag == "style":
        cmd_style(fr, args)
    elif tag == "join":
        cmd_join(fr, args)
    elif tag == "confirm":
        cmd_confirm(fr, args)
    elif tag == "choose":
        cmd_choose(fr, args)
    elif tag == "input":
        cmd_input(fr, args)
    elif tag == "file":
        cmd_file(fr, args)
    elif tag == "pager":
        cmd_pager(fr, args)
    elif tag == "format":
        cmd_format(fr, args)
    elif tag == "spin":
        cmd_spin(fr, args)
    elif tag == "log":
        cmd_log(fr, args)
    elif tag == "table":
        cmd_table(fr, args)
    elif tag == "filter":
        cmd_filter(fr, args)
    elif tag == "write":
        cmd_write(fr, args)


def main() raises:
    var tree = _build()
    var st = Settings()
    st.version = VERSION
    var res = execute_with[NoState](tree, _args(), st, _hook)
    if res:
        exit(1)





