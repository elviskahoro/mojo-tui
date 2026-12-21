"""Gum: shell-script TUI building blocks (port of charmbracelet/gum).

Slice 1: `version`, `style`, `join`, `confirm`, `choose`, `input`, `write`.
Interactive UI is drawn on stderr and the result goes to stdout so
`name=$(gum input)` works. `confirm` exits 0 for yes, 1 for no, 130 on abort.
"""

from tui.cobra import Command, CommandId, CommandTree, Invocation, NoState, SLOT_RUN
from tui.log import DEBUG, JSON, LOGFMT, SINK_STDOUT, Logger, Options, Value, v_str
from tui.fang.execute import Settings, execute_with
from tui.pflag.values import fv_string, fv_type_name
from tui.tea.ffi import getenv
from std.ffi import c_int, external_call
from std.os import listdir
from std.os.path import exists, isdir
from std.sys import argv

from tui.bubbles.fuzzy import find, find_no_sort
from tui.style.table import Table
from tui.huh.filepicker import FileEntry, FilePickerState
from tui.term.ffi import open_dev_tty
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


def _flag_value(arg: String, name: String) -> Optional[String]:
    """`--name=value` -> value."""
    var prefix = "--" + name + "="
    if arg.startswith(prefix):
        return String(arg[byte = prefix.byte_length() :])
    return None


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


def _wrap_form(var field: FormField) raises -> Form:
    var g = List[FormField]()
    g.append(field^)
    var gs = List[List[FormField]]()
    gs.append(g^)
    var form = Form(gs^)
    form.set_show_help(True)
    return form^


def _apply_size(mut form: Form, args: List[String]):
    """Apply `--height=N` / `--width=N` (field height, form width)."""
    for a in args:
        var h = _flag_value(a, "height")
        if h:
            try:
                form.set_height(Int(h.value()))
            except:
                pass
        var w = _flag_value(a, "width")
        if w:
            try:
                form.set_width(Int(w.value()))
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


def _timeout_ms(args: List[String]) -> Int:
    """`--timeout=5s|500ms|2m|7` (bare numbers are seconds); 0 = none."""
    for a in args:
        var v = _flag_value(a, "timeout")
        if not v:
            continue
        var t = v.value()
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
    return 0


def _run(mut form: Form, key_fd: Int = 0, timeout_ms: Int = 0) raises:
    if key_fd < 0:
        raise Error("no terminal available for interactive input")
    var res = run_form(form, key_fd, 2, timeout_ms)
    if res == "timeout":
        exit(124)
    if res != "":
        exit(130)


def cmd_style(args: List[String]) raises:
    var s = Style()
    var texts = List[String]()
    var i = 0
    while i < len(args):
        var a = args[i]
        if a == "--bold":
            s = s.bold(True)
        elif a == "--italic":
            s = s.italic(True)
        elif a == "--underline":
            s = s.underline(True)
        elif a == "--strikethrough":
            s = s.strikethrough(True)
        elif a == "--faint":
            s = s.faint(True)
        elif (
            a == "--foreground"
            or a == "--background"
            or a == "--width"
            or a == "--height"
        ):
            i += 1
            if i >= len(args):
                raise Error("missing value for " + a)
            var v = args[i]
            if a == "--foreground":
                s = s.foreground(color(v))
            elif a == "--background":
                s = s.background(color(v))
            elif a == "--height":
                s = s.height(Int(v))
            else:
                s = s.width(Int(v))
        elif a == "--padding" or a == "--margin":
            i += 1
            if i >= len(args):
                raise Error("missing value for " + a)
            var nums = List[Int]()
            for part in args[i].split(" "):
                if part.byte_length() > 0:
                    nums.append(Int(String(part)))
            var t = 0
            var r = 0
            var bt = 0
            var l = 0
            if len(nums) == 1:
                t = nums[0]
                r = nums[0]
                bt = nums[0]
                l = nums[0]
            elif len(nums) == 2:
                t = nums[0]
                bt = nums[0]
                r = nums[1]
                l = nums[1]
            elif len(nums) == 4:
                t = nums[0]
                r = nums[1]
                bt = nums[2]
                l = nums[3]
            else:
                raise Error(a + " takes 1, 2 or 4 values")
            if a == "--padding":
                s = s.padding(t, r, bt, l)
            else:
                s = s.margin(t, r, bt, l)
        elif a == "--align":
            i += 1
            s = s.align_horizontal(_position(args[i]))
        elif a == "--border":
            i += 1
            var b = args[i]
            if b == "double":
                s = s.border(double_border())
            elif b == "thick":
                s = s.border(thick_border())
            elif b == "rounded":
                s = s.border(rounded_border())
            elif b == "hidden":
                s = s.border(hidden_border())
            elif b == "block":
                s = s.border(block_border())
            elif b == "ascii":
                s = s.border(ascii_border())
            elif b == "normal":
                s = s.border(normal_border())
            elif b == "none":
                s = s.border(no_border())
            else:
                raise Error("unknown border: " + b)
        elif a == "--border-background":
            i += 1
            s = s.border_background(color(args[i]))
        elif a == "--border-foreground":
            i += 1
            s = s.border_foreground(color(args[i]))
        else:
            texts.append(a)
        i += 1
    var text = String()
    if len(texts) == 0:
        text = _read_stdin()
        if text.endswith("\n"):
            var n = text.byte_length() - 1
            var trimmed = String(text[byte=0:n])
            text = trimmed^
    else:
        for j in range(len(texts)):
            if j > 0:
                text += "\n"
            text += texts[j]
    print(s.render(text))


def cmd_join(args: List[String]) raises:
    var horizontal = True
    var pos = LEFT
    var texts = List[String]()
    var i = 0
    while i < len(args):
        var a = args[i]
        if a == "--horizontal":
            horizontal = True
        elif a == "--vertical":
            horizontal = False
        elif a == "--align":
            i += 1
            pos = _position(args[i])
        else:
            texts.append(a)
        i += 1
    if len(texts) == 0:
        raise Error("join: no text given")
    var acc = texts[0]
    for j in range(1, len(texts)):
        if horizontal:
            acc = join_horizontal(pos, acc, texts[j])
        else:
            acc = join_vertical(pos, acc, texts[j])
    print(acc)


def cmd_confirm(args: List[String]) raises:
    var prompt = "Are you sure?"
    var default_yes = True
    var i = 0
    while i < len(args):
        var a = args[i]
        if a == "--default":
            default_yes = True
        elif a == "--default=false" or a == "--default=no":
            default_yes = False
        elif a == "--default=true" or a == "--default=yes":
            default_yes = True
        elif not a.startswith("--"):
            prompt = a
        i += 1
    var f = FormField.confirm_field("c")
    f.title = prompt
    f.confirm.value = default_yes
    var form = _wrap_form(f^)
    var res = run_form(form, 0, 2, _timeout_ms(args))
    if res == "timeout":
        exit(124)
    if res != "":
        exit(130)
    exit(0 if form.groups[0][0].value() == "true" else 1)


def cmd_choose(args: List[String]) raises:
    var opts = List[String]()
    var header = String()
    var multi = False
    var limit = 0
    var selected = List[String]()
    var i = 0
    while i < len(args):
        var a = args[i]
        var h = _flag_value(a, "header")
        var lim = _flag_value(a, "limit")
        var sel = _flag_value(a, "selected")
        if a == "--limit" and i + 1 < len(args):
            limit = Int(args[i + 1])
            multi = limit != 1
            i += 2
            continue
        if sel:
            for part in sel.value().split(","):
                selected.append(String(part))
            i += 1
            continue
        if h:
            header = h.value()
        elif a == "--no-limit":
            multi = True
        elif lim:
            limit = Int(lim.value())
            multi = limit != 1
        elif not a.startswith("--"):
            opts.append(a)
        i += 1
    var from_stdin = False
    if len(opts) == 0:
        from_stdin = True
        var text = _read_stdin()
        for line in text.split("\n"):
            if line.byte_length() > 0:
                opts.append(String(line))
    if len(opts) == 0:
        raise Error("choose: no options provided")
    var f = FormField.choose("c", opts)
    if multi:
        var pre = List[Bool]()
        for o in opts:
            pre.append(o in selected)
        f = FormField.multiple("c", opts)
        f.multi = MultiSelectState(opts, pre)
        f.multi.limit = limit
    elif len(selected) > 0:
        for k in range(len(opts)):
            if opts[k] == selected[0]:
                f.select.value = k
                f.select.selected = k
    f.title = header
    var form = _wrap_form(f^)
    _apply_size(form, args)
    _run(form, _key_fd(from_stdin), _timeout_ms(args))
    var val = form.groups[0][0].value()
    if multi:
        for part in val.split(","):
            print(part)
    else:
        print(val)


def cmd_input(args: List[String]) raises:
    var f = FormField.input("i")
    var i = 0
    while i < len(args):
        var a = args[i]
        var v = _flag_value(a, "placeholder")
        if v:
            f.placeholder = v.value()
        v = _flag_value(a, "prompt")
        if v:
            f.prompt = v.value()
        v = _flag_value(a, "header")
        if v:
            f.title = v.value()
        v = _flag_value(a, "value")
        if v:
            f.text.value = v.value()
        v = _flag_value(a, "char-limit")
        if v:
            f.text.char_limit = Int(v.value())
        if a == "--password":
            f.echo_mode = 1
        i += 1
    var form = _wrap_form(f^)
    _apply_size(form, args)
    _run(form, 0, _timeout_ms(args))
    print(form.groups[0][0].value())


def cmd_write(args: List[String]) raises:
    var f = FormField.textarea("w")
    var i = 0
    while i < len(args):
        var v = _flag_value(args[i], "placeholder")
        if v:
            f.placeholder = v.value()
        v = _flag_value(args[i], "header")
        if v:
            f.title = v.value()
        v = _flag_value(args[i], "value")
        if v:
            f.text.value = v.value()
        i += 1
    var form = _wrap_form(f^)
    _apply_size(form, args)
    _run(form, 0, _timeout_ms(args))
    print(form.groups[0][0].value())


def _split_fields(line: String, sep: String) -> List[String]:
    var out = List[String]()
    for part in line.split(sep):
        out.append(String(part))
    return out^


def cmd_table(args: List[String]) raises:
    """Render separated rows from stdin (or --file) as a table; the first
    row is the header unless --no-header is given."""
    var sep = ","
    var header = True
    var width = 0
    var i = 0
    while i < len(args):
        var a = args[i]
        var v = _flag_value(a, "separator")
        if v:
            sep = v.value()
        v = _flag_value(a, "width")
        if v:
            width = Int(v.value())
        if a == "--no-header":
            header = False
        i += 1
    var text = _read_stdin()
    var rows = List[List[String]]()
    for line in text.split("\n"):
        if line.byte_length() > 0:
            rows.append(_split_fields(String(line), sep))
    if len(rows) == 0:
        raise Error("table: no input")
    var t = Table().border_set(normal_border())
    if width > 0:
        t = t.width_set(width)
    var body = List[List[String]]()
    var start = 1 if header else 0
    if header:
        t = t.set_headers_list(rows[0])
    for r in range(start, len(rows)):
        body.append(rows[r].copy())
    t = t.rows(body)
    print(t.render())


def cmd_filter(args: List[String]) raises:
    """Fuzzy-filter lines from stdin by --value and print the matches
    (the non-interactive mode of gum filter)."""
    var query = String()
    var limit = 0
    var sort = True
    var header = String()
    var select_if_one = False
    var i = 0
    while i < len(args):
        var a = args[i]
        var v = _flag_value(a, "value")
        var hv = _flag_value(a, "header")
        if hv:
            header = hv.value()
        if a == "--select-if-one":
            select_if_one = True
        if v:
            query = v.value()
        v = _flag_value(a, "limit")
        if v:
            limit = Int(v.value())
        if a == "--no-sort":
            sort = False
        i += 1
    var lines = List[String]()
    for line in _read_stdin().split("\n"):
        if line.byte_length() > 0:
            lines.append(String(line))
    if select_if_one and len(lines) == 1 and query.byte_length() == 0:
        print(lines[0])
        return
    var kfd = _key_fd(True)
    if query.byte_length() == 0 and kfd >= 0 and len(lines) > 0:
        var f = FormField.choose("f", lines)
        f.title = header
        f.select.filtering = True
        var form = _wrap_form(f^)
        _apply_size(form, args)
        _run(form, kfd, _timeout_ms(args))
        print(form.groups[0][0].value())
        return
    if query.byte_length() == 0:
        for l in lines:
            print(l)
        return
    var ms = find(query, lines) if sort else find_no_sort(query, lines)
    if select_if_one and len(ms) == 1:
        print(ms[0].str)
        return
    var n = 0
    for m in ms:
        if limit > 0 and n >= limit:
            break
        print(m.str)
        n += 1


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


def cmd_log(args: List[String]) raises:
    """`gum log [--level L] [--prefix P] [--time FMT] [--formatter F] msg [k v]...`
    on top of tui.log."""
    var level = String("none")
    var prefix = String()
    var time_name = String()
    var formatter = String("text")
    var parts = List[String]()
    for a in args:
        var lv = _flag_value(a, "level")
        var pv = _flag_value(a, "prefix")
        var tv = _flag_value(a, "time")
        var fv = _flag_value(a, "formatter")
        if pv:
            prefix = pv.value()
        elif lv:
            level = lv.value()
        elif tv:
            time_name = tv.value()
        elif fv:
            formatter = fv.value()
        elif a == "--structured":
            formatter = "logfmt"
        elif not a.startswith("--"):
            parts.append(a)
    if len(parts) == 0:
        raise Error("log: no message given")
    var opts = Options()
    opts.level = DEBUG
    var lg = Logger(SINK_STDOUT, opts^)
    if prefix.byte_length() > 0:
        lg.set_prefix(prefix)
    if time_name.byte_length() > 0:
        lg.set_report_timestamp(True)
        lg.set_time_format(_time_layout(time_name))
    if formatter == "json":
        lg.set_formatter(JSON)
    elif formatter == "logfmt":
        lg.set_formatter(LOGFMT)
    var kvs = List[Value]()
    var j = 1
    while j + 1 < len(parts):
        kvs.append(v_str(parts[j]))
        kvs.append(v_str(parts[j + 1]))
        j += 2
    if level == "none":
        lg.print(parts[0], kvs)
    elif level == "debug":
        lg.debug(parts[0], kvs)
    elif level == "info":
        lg.info(parts[0], kvs)
    elif level == "warn":
        lg.warn(parts[0], kvs)
    elif level == "error":
        lg.error(parts[0], kvs)
    elif level == "fatal":
        lg.fatal(parts[0], kvs)
    else:
        raise Error("log: unknown level: " + level)


def _shell_quote(a: String) -> String:
    return "'" + String(a).replace("'", "'\\''") + "'"


def cmd_spin(args: List[String]) raises:
    """Run `gum spin [--title T] [--show-output] -- cmd args...`.

    Prints the title, runs the command synchronously (no animated spinner
    yet) and exits with its status.
    """
    var title = "Loading..."
    var show = False
    var cmdline = String()
    var in_cmd = False
    var i = 0
    while i < len(args):
        var a = args[i]
        if in_cmd:
            cmdline += _shell_quote(a) + " "
        elif a == "--":
            in_cmd = True
        elif a == "--show-output":
            show = True
        else:
            var v = _flag_value(a, "title")
            if v:
                title = v.value()
            elif a == "--title":
                i += 1
                title = args[i]
            elif not a.startswith("--"):
                in_cmd = True
                cmdline += _shell_quote(a) + " "
        i += 1
    if cmdline.byte_length() == 0:
        raise Error("spin: no command given")
    var st = Style().foreground(color("212"))
    if is_terminal(2):
        _spin_animated(cmdline, title, show)
    print(st.render("\u283f ") + title)
    if not show:
        cmdline += ">/dev/null"
    var rc = _system(cmdline)
    exit((rc >> 8) & 255)


def _system(cmd: String) -> Int:
    var buf = List[UInt8]()
    for b in cmd.as_bytes():
        buf.append(b)
    buf.append(0)
    return Int(external_call["system", c_int](buf.unsafe_ptr()))


def _spin_animated(cmdline: String, title: String, show: Bool) raises:
    """Run `cmdline` in the background, animate a spinner on stderr until it
    finishes, then exit with its status (never returns)."""
    var base = "/tmp/gum-spin-" + String(now_ms())
    var out_path = base + ".out"
    var rc_path = base + ".rc"
    var script = (
        "( " + cmdline + " ) >" + out_path + " 2>&1; echo $? >" + rc_path
    )
    _ = _system("sh -c " + _shell_quote(script) + " &")
    var frames = List[String]()
    for f in String("\u280b\u2819\u2839\u2838\u283c\u2834\u2826\u2827\u2807\u280f").codepoint_slices():
        frames.append(String(f))
    var st = Style().foreground(color("212"))
    var i = 0
    _ = write_fd(2, "\x1b[?25l")
    while not exists(rc_path):
        _ = write_fd(2, "\r" + st.render(frames[i % len(frames)]) + " " + title)
        i += 1
        _ = external_call["usleep", c_int](c_int(80000))
    _ = write_fd(2, "\r\x1b[2K\x1b[?25h")
    if show:
        _ = _system("cat " + out_path)
    var code = (_system("exit $(cat " + rc_path + ")") >> 8) & 255
    _ = _system("rm -f " + out_path + " " + rc_path)
    exit(code)


def _span(text: String, open_: String, close_: String, sgr: String) -> String:
    """Replace `open_ ... close_` pairs in text with SGR-wrapped content."""
    var out = String()
    var rest = text.copy()
    while True:
        var af = rest.find(open_)
        if not af:
            break
        var a = af.value()
        var tail_start = a + open_.byte_length()
        var tail = String(rest[byte=tail_start:])
        var bf = tail.find(close_)
        if not bf:
            break
        var b = bf.value()
        out += String(rest[byte=0:a])
        out += "\x1b[" + sgr + "m" + String(tail[byte=0:b]) + "\x1b[0m"
        rest = String(tail[byte = b + close_.byte_length() :])
    out += rest
    return out^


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


def cmd_format(args: List[String]) raises:
    """Format text: markdown-lite (**bold**, *italic*, `code`, # headings)."""
    var texts = List[String]()
    var ftype = String("markdown")
    for a in args:
        var tv = _flag_value(a, "type")
        if tv:
            ftype = tv.value()
        elif not a.startswith("--"):
            texts.append(a)
    var text = String()
    if len(texts) == 0:
        text = _read_stdin()
    else:
        text = String("\n").join(texts)
    if ftype == "template":
        print(_render_template(text))
        return
    if ftype == "emoji":
        print(_emoji(text))
        return
    var out = List[String]()
    for line in text.split("\n"):
        var l = String(line)
        if l.startswith("# "):
            l = "\x1b[1;4m" + String(l[byte=2:]) + "\x1b[0m"
        else:
            l = _span(l, "**", "**", "1")
            l = _span(l, "`", "`", "7")
            l = _span(l, "*", "*", "3")
        out.append(l)
    var joined = String("\n").join(out)
    while joined.endswith("\n"):
        var n = joined.byte_length() - 1
        var t = String(joined[byte=0:n])
        joined = t^
    print(joined)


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
        entries.append(FileEntry(n, d, "drwxr-xr-x" if d else "-rw-r--r--"))
        if d and depth > 0:
            try:
                _load_dirs(full, depth - 1, dirs, hidden)
            except:
                pass
    dirs[path] = entries^


def cmd_file(args: List[String]) raises:
    """`gum file [path]`: pick a file and print its path."""
    var root = String(".")
    var hidden = False
    for a in args:
        if a == "--all":
            hidden = True
        elif not a.startswith("--"):
            root = a
    var dirs = Dict[String, List[FileEntry]]()
    _load_dirs(root, 2, dirs, hidden)
    var f = FormField.filepicker("f")
    f.fp = FilePickerState(root, dirs^)
    f.fp.show_hidden = hidden
    var form = _wrap_form(f^)
    _apply_size(form, args)
    _run(form, 0, _timeout_ms(args))
    print(form.groups[0][0].value())


def cmd_pager(args: List[String]) raises:
    """`gum pager [text]`: scroll text with j/k, space/b, g/G; q quits."""
    var texts = List[String]()
    for a in args:
        if not a.startswith("--"):
            texts.append(a)
    var content = String()
    var from_stdin = False
    if len(texts) == 0:
        from_stdin = True
        content = _read_stdin()
    else:
        content = String("\n").join(texts)
    var kfd = _key_fd(from_stdin)
    var out_fd = 1 if is_terminal(1) else 2
    if kfd < 0 or not is_terminal(out_fd):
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
    var tmo = _timeout_ms(args)
    var deadline = now_ms() + tmo if tmo > 0 else 0
    var timed_out = False
    var vp = Viewport(w, h - 1)
    vp.set_content(content)
    var saved = make_raw(kfd) if is_terminal(kfd) else TermiosState()
    var raw = is_terminal(kfd)
    _ = write_fd(out_fd, "\x1b[?1049h\x1b[?25l")
    try:
        while True:
            var lines = vp.visible_lines()
            var frame = String("\x1b[H\x1b[2J")
            for l in lines:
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


def _usage(name: String) -> String:
    if name == "time":
        return "Timestamp format: kitchen, rfc3339, ansic, stamp, datetime or a Go layout"
    if name == "formatter":
        return "Output format: text, json, logfmt"
    if name == "prefix":
        return "Prefix to print before the message"
    if name == "type":
        return "Format to use (markdown, template, emoji)"
    if name == "all":
        return "Show hidden and 'dot' files"
    if name == "select-if-one":
        return "Select the only match without prompting"
    if name == "timeout":
        return "Timeout until command aborts without a selection (e.g. 5s)"
    if name == "border-background":
        return "Border background color"
    if name == "header":
        return "Header value"
    if name == "limit":
        return "Maximum number of options to pick"
    if name == "no-limit":
        return "Pick unlimited number of options"
    if name == "selected":
        return "Options that should start as selected (comma-separated)"
    if name == "width":
        return "Width of the component"
    if name == "height":
        return "Height of the component"
    if name == "default":
        return "Default confirmation action"
    if name == "value":
        return "Initial value"
    if name == "no-sort":
        return "Do not sort results"
    if name == "placeholder":
        return "Placeholder value"
    if name == "prompt":
        return "Prompt to display"
    if name == "char-limit":
        return "Maximum value length (0 for no limit)"
    if name == "password":
        return "Mask input characters"
    if name == "horizontal":
        return "Join (potentially multi-line) strings horizontally"
    if name == "vertical":
        return "Join (potentially multi-line) strings vertically"
    if name == "align":
        return "Text alignment (left, center, right)"
    if name == "level":
        return "The log level to use"
    if name == "structured":
        return "Use structured logging"
    if name == "title":
        return "Text to display to user while spinning"
    if name == "show-output":
        return "Show output of command while spinning"
    if name == "bold":
        return "Apply bold formatting"
    if name == "italic":
        return "Apply italic formatting"
    if name == "underline":
        return "Apply underline formatting"
    if name == "strikethrough":
        return "Apply strikethrough formatting"
    if name == "faint":
        return "Apply faintness formatting"
    if name == "foreground":
        return "Foreground color"
    if name == "background":
        return "Background color"
    if name == "border":
        return "Border style (none, normal, rounded, thick, double, hidden, block, ascii)"
    if name == "border-foreground":
        return "Border foreground color"
    if name == "padding":
        return "Padding as vertical and horizontal, e.g. 1 2"
    if name == "margin":
        return "Margin as vertical and horizontal, e.g. 1 2"
    if name == "separator":
        return "Field separator"
    if name == "no-header":
        return "Treat the first row as data, not a header"
    return name


def _add(
    mut tree: CommandTree[NoState],
    root: CommandId,
    name: String,
    use: String,
    short: String,
    spec: String,
) raises:
    """Add a subcommand; `spec` is `flag:kind` pairs (s=string, b=bool,
    i=int) separated by commas."""
    var c = Command[NoState](use)
    c.short = short
    c.hooks.run = name
    var id = tree.add_command(root, c^)
    if spec.byte_length() == 0:
        return
    var fs = tree.flags(id)
    for item in spec.split(","):
        var parts = String(item).split(":")
        var fname = String(parts[0])
        var kind = String(parts[1])
        if kind == "b":
            _ = fs[].bool(fname, False, _usage(fname))
        elif kind == "i":
            _ = fs[].int(fname, 0, _usage(fname))
        else:
            _ = fs[].string(fname, "", _usage(fname))


def _build() raises -> CommandTree[NoState]:
    var root = Command[NoState]("gum")
    root.short = "A tool for glamorous shell scripts"
    var tree = CommandTree[NoState](root^, NoState())
    var r = tree.root()
    var hw = "width:i,height:i"
    _add(tree, r, "choose", "choose [options...]", "Choose an option from a list",
        "header:s,limit:i,no-limit:b,selected:s,timeout:s," + hw)
    _add(tree, r, "confirm", "confirm [prompt]", "Ask a yes/no question", "default:b,timeout:s")
    _add(tree, r, "file", "file [path]", "Pick a file from a folder", "all:b,timeout:s," + hw)
    _add(tree, r, "filter", "filter", "Filter lines with fuzzy matching",
        "value:s,limit:i,no-sort:b,header:s,select-if-one:b,timeout:s," + hw)
    _add(tree, r, "format", "format [text...]", "Format text (markdown-lite)", "type:s")
    _add(tree, r, "input", "input", "Prompt for some input",
        "placeholder:s,prompt:s,header:s,value:s,char-limit:i,password:b,timeout:s," + hw)
    _add(tree, r, "join", "join <text...>", "Join text vertically or horizontally",
        "horizontal:b,vertical:b,align:s")
    _add(tree, r, "log", "log <message> [key value...]", "Log messages to the terminal",
        "level:s,prefix:s,time:s,formatter:s,structured:b")
    _add(tree, r, "pager", "pager [text]", "Scroll through text", "timeout:s")
    _add(tree, r, "spin", "spin -- <command...>", "Run a command with a title",
        "title:s,show-output:b")
    _add(tree, r, "style", "style [text...]", "Apply coloring, borders, spacing to text",
        "bold:b,italic:b,underline:b,strikethrough:b,faint:b,foreground:s,"
        "background:s,align:s,border:s,border-foreground:s,padding:s,margin:s,width:i,height:i,border-background:s")
    _add(tree, r, "table", "table", "Render separated rows as a table",
        "separator:s,width:i,no-header:b")
    _add(tree, r, "version", "version", "Print the version", "")
    _add(tree, r, "write", "write", "Prompt for long-form text",
        "placeholder:s,header:s,value:s,timeout:s," + hw)
    return tree^


def _hook(slot: Int, tag: String, mut inv: Invocation[NoState]) raises:
    """Rebuild the flag/argument list the cmd_* functions parse."""
    if slot != SLOT_RUN:
        return
    var spaced = tag == "style"
    var args = List[String]()
    for fr in inv.flags()[].flags():
        if fr[].name == "help" or fr[].name == "version":
            continue
        var v = fv_string(fr[].value)
        if not fr[].changed:
            # GUM_<COMMAND>_<FLAG> (and GUM_<FLAG> is not used upstream).
            var key = "GUM_" + tag.upper() + "_" + fr[].name.upper().replace("-", "_")
            var ev = getenv(key)
            if not ev or ev.value().byte_length() == 0:
                continue
            v = ev.value()
        var name = "--" + fr[].name
        if fv_type_name(fr[].value) == "bool":
            args.append(name if v == "true" else name + "=" + v)
        elif spaced:
            args.append(name)
            args.append(v)
        else:
            args.append(name + "=" + v)
    if tag == "spin":
        args.append("--")
    for a in inv.args():
        args.append(a)
    if tag == "version":
        print("gum version " + VERSION)
    elif tag == "style":
        cmd_style(args)
    elif tag == "join":
        cmd_join(args)
    elif tag == "confirm":
        cmd_confirm(args)
    elif tag == "choose":
        cmd_choose(args)
    elif tag == "input":
        cmd_input(args)
    elif tag == "file":
        cmd_file(args)
    elif tag == "pager":
        cmd_pager(args)
    elif tag == "format":
        cmd_format(args)
    elif tag == "spin":
        cmd_spin(args)
    elif tag == "log":
        cmd_log(args)
    elif tag == "table":
        cmd_table(args)
    elif tag == "filter":
        cmd_filter(args)
    elif tag == "write":
        cmd_write(args)


def main() raises:
    var tree = _build()
    var st = Settings()
    st.version = VERSION
    var res = execute_with[NoState](tree, _args(), st, _hook)
    if res:
        exit(1)
