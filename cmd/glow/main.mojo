"""Glow: render markdown on the CLI, with pizzazz (port of charmbracelet/glow).

Sources: a file, `-`/piped stdin, an http(s) URL, a `github://owner/repo`
shorthand, or a directory (interactive browser). Markdown renders through
`tui.glamour`; other files render as syntax-highlighted code. Interactive
UI is drawn on stderr; rendered output goes to stdout.
"""

from std.ffi import c_int, external_call
from std.memory import ArcPointer, stack_allocation
from std.os import listdir
from std.os.path import exists, isdir
from std.sys import argv

from tui.bubbles.viewport import Viewport
from tui.cobra import ArgsRule, Command, CommandTree, Invocation, NoState, SLOT_RUN
from tui.fang.execute import Settings, execute_with
from tui.glamour import RenderOptions, known_theme, render_markdown
from tui.glow import (
    DocEntry,
    collect_markdown,
    entry_title,
    expand_path,
    file_extension,
    find_next_line,
    is_directory,
    is_markdown_file,
    is_url,
    parse_download_url,
    readme_api_url,
    readme_repo,
    remove_frontmatter,
    wrap_code_block,
)
from tui.huh.form import Form, FormField
from tui.huh.run import run_form
from tui.pflag.flagset import FlagSet
from tui.tea.ffi import getenv
from tui.term.ffi import open_dev_tty, string_to_c_bytes
from tui.term.tty import (
    TermiosState,
    is_terminal,
    make_raw,
    now_ms,
    poll_fd,
    read_fd,
    restore,
    window_size_fd,
    write_fd,
)

comptime VERSION = "0.1.0"


def exit(code: Int):
    var _ = external_call["exit", Int](code)


def _args() -> List[String]:
    var raw = argv()
    var out = List[String]()
    for i in range(1, len(raw)):
        out.append(String(raw[i]))
    return out^


struct FlagReader(Movable):
    """Typed view over an Invocation's flags with GLOW_<FLAG> env fallback
    plus viper-style config values supplied by the caller."""

    var fs: ArcPointer[FlagSet]

    def __init__(out self, var fs: ArcPointer[FlagSet]):
        self.fs = fs^

    def changed(mut self, name: String) raises -> Bool:
        return self.fs[].changed(name)

    def get_str(mut self, name: String) raises -> String:
        if not self.changed(name):
            var ev = getenv("GLOW_" + name.upper().replace("-", "_"))
            if ev and ev.value().byte_length() > 0:
                return ev.value()
        return self.fs[].get_string(name)

    def get_bool(mut self, name: String) raises -> Bool:
        if not self.changed(name):
            var ev = getenv("GLOW_" + name.upper().replace("-", "_"))
            if ev and ev.value().byte_length() > 0:
                var v = ev.value().lower()
                return v == "true" or v == "1" or v == "yes"
        return self.fs[].get_bool(name)

    def get_int(mut self, name: String) raises -> Int:
        if not self.changed(name):
            var ev = getenv("GLOW_" + name.upper().replace("-", "_"))
            if ev and ev.value().byte_length() > 0:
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


def _stdin_is_pipe() -> Bool:
    """glow's stdinIsPipe: a pipe (or redirected file) on fd 0."""
    return not is_terminal(0)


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
    # Mode 0644: a 0 mode would create the file unreadable, breaking
    # shell redirections that hand it to the pager.
    var fd = external_call["open", Int, num_fixed_args=2](
        buf.unsafe_bitcast[Scalar[DType.int64]](), c_int(flags), c_int(420)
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


def _write_file(path: String, content: String) raises:
    # O_WRONLY|O_CREAT|O_TRUNC on Linux (the sandbox/CI target).
    var fd = _c_open(path, 577)
    _ = write_fd(fd, content)
    _ = external_call["close", c_int](c_int(fd))


def _shell_quote(a: String) -> String:
    return "'" + String(a).replace("'", "'\\''") + "'"


def _system(cmd: String) -> Int:
    var buf = List[UInt8]()
    for b in cmd.as_bytes():
        buf.append(b)
    buf.append(0)
    return Int(external_call["system", c_int](buf.unsafe_ptr()))


def _fetch(url: String) raises -> String:
    """Fetch a URL through curl (the subprocess transport of D18)."""
    var tmp = "/tmp/glow-" + String(now_ms()) + ".body"
    var rc = _system("curl -fsSL " + _shell_quote(url) + " -o " + tmp)
    if ((rc >> 8) & 255) != 0:
        _ = _system("rm -f " + tmp)
        raise Error("unable to get url: " + url)
    var body = _read_file(tmp)
    _ = _system("rm -f " + tmp)
    return body^


def _resolve_style(mut fr: FlagReader) raises -> String:
    """validateOptions' style half: auto -> notty off-tty else dark;
    a known theme passes, a JSON path must exist (custom style files
    are not supported by the glamour port yet), anything else errors."""
    var style = _str(fr, "style")
    if style == "auto":
        return String("dark") if is_terminal(1) else String("notty")
    if known_theme(style):
        return style^
    var path = expand_path(style)
    if exists(path):
        raise Error("custom glamour style files are not supported yet: " + path)
    raise Error("specified style does not exist: " + path)


def _resolve_width(mut fr: FlagReader) raises -> Int:
    """validateOptions' width half: explicit --width wins; otherwise the
    terminal width capped at 120 on a tty, 0 (unlimited) off-tty."""
    if fr.changed("width"):
        return _int(fr, "width")
    if is_terminal(1):
        try:
            var sz = window_size_fd(1)
            if sz[0] > 0:
                return min(sz[0], 120)
        except:
            pass
    return 0


def _render(
    text: String, source_name: String, mut fr: FlagReader
) raises -> String:
    """executeCLI's render half: frontmatter strip, code wrap for
    non-markdown sources, glamour render at the resolved style/width."""
    var body = remove_frontmatter(text)
    var is_code = not is_markdown_file(source_name)
    if is_code:
        body = wrap_code_block(body, file_extension(source_name))
    var style = _resolve_style(fr)
    var width = _resolve_width(fr)
    var opts = RenderOptions(0, style, False)
    opts.word_wrap = width
    opts.preserve_new_lines = _bool(fr, "preserve-new-lines")
    return render_markdown(body, opts)


def _key_fd(stdin_consumed: Bool) -> Int:
    """Keys on stdin, or /dev/tty when stdin carried the document."""
    if not stdin_consumed or is_terminal(0):
        return 0
    try:
        return Int(open_dev_tty())
    except:
        return -1


def _pad_num(n: Int, width: Int) -> String:
    var s = String(n)
    while s.byte_length() < width:
        var padded = " " + s
        s = padded^
    return s^


def _page(content: String, key_fd: Int, show_line_numbers: Bool) raises:
    """Internal pager: j/k/arrows scroll, space/b page, g/G top/bottom,
    `/` searches (Enter jumps to the next match), q quits. Line numbers
    prefix each row when requested. Non-tty output prints plainly."""
    var lines = List[String]()
    for ln in content.split("\n"):
        lines.append(String(ln))
    var out_fd = 1 if is_terminal(1) else 2
    if key_fd < 0 or not is_terminal(out_fd):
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
    var num_w = String(len(lines) + 1).byte_length()
    var numbered = List[String]()
    if show_line_numbers:
        for i in range(len(lines)):
            numbered.append(_pad_num(i + 1, num_w) + " " + lines[i])
    else:
        numbered = lines.copy()
    var body = String("\n").join(numbered)
    var vp = Viewport(w, h - 1)
    vp.set_content(body)
    var saved = make_raw(key_fd) if is_terminal(key_fd) else TermiosState()
    var raw = is_terminal(key_fd)
    var query = String()
    var searching = False
    var searched_from = 0
    _ = write_fd(out_fd, "\x1b[?1049h\x1b[?25l")
    try:
        while True:
            var vlines = vp.visible_lines()
            var frame = String("\x1b[H\x1b[2J")
            for l in vlines:
                frame += l + "\r\n"
            if searching:
                frame += "\x1b[7m /" + query + " \x1b[0m"
            else:
                var pct = Int(vp.scroll_percent() * 100.0)
                frame += "\x1b[7m " + String(pct) + "% (q) \x1b[0m"
            _ = write_fd(out_fd, frame)
            if poll_fd(key_fd, 200) <= 0:
                continue
            var chunk = List[UInt8]()
            var n = read_fd(key_fd, chunk)
            if n == 0:
                break
            var k = String(unsafe_from_utf8=chunk)
            if searching:
                if k == "\r" or k == "\n":
                    searching = False
                    var at = find_next_line(numbered, query, searched_from)
                    if at >= 0:
                        vp.set_y_offset(at)
                        searched_from = at + 1
                elif k == "\x1b":
                    searching = False
                    query = String()
                elif k == "\x7f" or k == "\x08":
                    if query.byte_length() > 0:
                        var trimmed_q = String(
                            query[byte = 0 : query.byte_length() - 1]
                        )
                        query = trimmed_q^
                elif k.byte_length() == 1 and k >= " ":
                    query += k
                continue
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
                searched_from = 0
            elif k == "G":
                _ = vp.goto_bottom()
            elif k == "/":
                searching = True
                query = String()
                searched_from = vp.y_offset
    except:
        pass
    _ = write_fd(out_fd, "\x1b[?25h\x1b[?1049l")
    if raw:
        restore(key_fd, saved)


def _run_external_pager(content: String) raises:
    """executeCLI --pager: pipe the render through $PAGER (default
    `less -r`) in a subprocess."""
    var pager_cmd = getenv("PAGER")
    var cmdline = pager_cmd.value() if pager_cmd else String("less -r")
    if cmdline.byte_length() == 0:
        cmdline = "less -r"
    var tmp = "/tmp/glow-" + String(now_ms()) + ".rendered"
    _write_file(tmp, content)
    var rc = _system(cmdline + " < " + tmp)
    _ = _system("rm -f " + tmp)
    if ((rc >> 8) & 255) != 0:
        raise Error("unable to run pager: " + cmdline)


def _snapshot(root: String, mut dirs: Dict[String, List[String]]) raises:
    """listdir snapshot of `root` (recursive, capped) for the browser."""
    var stack = List[String]()
    stack.append(root)
    var seen = 0
    while seen < len(stack) and seen < 256:
        var dir = stack[seen]
        seen += 1
        var names = List[String]()
        try:
            for n in listdir(dir):
                names.append(String(n))
        except:
            pass
        for n in names:
            var full = dir + "/" + n if dir != "/" else "/" + n
            if isdir(full) and n != ".git":
                stack.append(full)
        dirs[dir] = names^


def _first_lines(path: String, n: Int) raises -> List[String]:
    var out = List[String]()
    try:
        var text = _read_file(path)
        for ln in text.split("\n"):
            out.append(String(ln))
            if len(out) >= n:
                break
    except:
        pass
    return out^


def _browse(root: String, mut fr: FlagReader) raises:
    """Directory mode: pick a markdown file (huh select on stderr), then
    render it into the internal pager. Without a tty this degrades to
    listing the files, one per line."""
    var dirs = Dict[String, List[String]]()
    _snapshot(root, dirs)
    var entries = collect_markdown(root, dirs, _bool(fr, "all"))
    if len(entries) == 0:
        raise Error("no markdown files found in " + root)
    var labels = List[String]()
    for i in range(len(entries)):
        var title = entry_title(
            entries[i].path, _first_lines(entries[i].path, 12)
        )
        entries[i].title = title
        labels.append(title + " (" + entries[i].path + ")")
    var kfd = _key_fd(False)
    if kfd < 0 or not is_terminal(kfd):
        for e in entries:
            print(e.path)
        return
    var f = FormField.choose("glow", labels.copy())
    f.title = "Markdown files"
    var g = List[List[FormField]]()
    var one = List[FormField]()
    one.append(f^)
    g.append(one^)
    var form = Form(g^)
    form.set_show_help(True)
    var res = run_form(form, kfd, 2, 0)
    if res == "timeout":
        exit(124)
    if res != "":
        exit(130)
    var picked = form.groups[0][0].value()
    var path = entries[0].path
    for i in range(len(labels)):
        if labels[i] == picked:
            path = entries[i].path
            break
    var rendered = _render(_read_file(path), path, fr)
    _page(rendered, kfd, _bool(fr, "line-numbers"))


def _display(
    text: String, source_name: String, mut fr: FlagReader, key_fd: Int
) raises:
    """executeCLI's display switch: external pager, TUI pager, or print."""
    var rendered = _render(text, source_name, fr)
    if _bool(fr, "pager"):
        _run_external_pager(rendered)
    elif _bool(fr, "tui"):
        _page(rendered, key_fd, _bool(fr, "line-numbers"))
    else:
        print(rendered)


def _source_text(mut fr: FlagReader, arg: String) raises -> Tuple[String, String]:
    """sourceFromArg: returns (markdown text, source name for ext/base)."""
    if arg == "-":
        return (_read_stdin(), String("-"))
    var repo = readme_repo(arg)
    if repo[0].byte_length() > 0:
        var api = _fetch(readme_api_url(repo[0], repo[1]))
        var dl = parse_download_url(api)
        if dl.byte_length() == 0:
            raise Error("can't find README in " + repo[0] + " repository " + repo[1])
        return (_fetch(dl), dl)
    if is_url(arg):
        var scheme = String(arg[byte = 0 : arg.find("://").value()])
        if scheme != "http" and scheme != "https":
            raise Error(scheme + " is not a supported protocol")
        return (_fetch(arg), arg)
    var path = expand_path(arg)
    return (_read_file(path), path)


def run(mut fr: FlagReader, args: List[String]) raises:
    if _bool(fr, "pager") and _bool(fr, "tui"):
        raise Error("cannot use both pager and tui")
    var config = _str(fr, "config")
    if config.byte_length() > 0 and not exists(expand_path(config)):
        raise Error("unable to stat config file: " + config)
    # Validate style/width eagerly like validateOptions (errors surface
    # before any rendering).
    _ = _resolve_style(fr)
    _ = _resolve_width(fr)
    if _stdin_is_pipe() and len(args) == 0:
        _display(_read_stdin(), String("-"), fr, _key_fd(True))
        return
    if len(args) == 0:
        _browse(String("."), fr)
        return
    if len(args) > 1:
        raise Error("glow: too many arguments")
    var arg = args[0]
    if is_directory(arg):
        _browse(arg, fr)
        return
    var src = _source_text(fr, arg)
    var from_stdin = arg == "-"
    _display(src[0], src[1], fr, _key_fd(from_stdin))


def _build() raises -> CommandTree[NoState]:
    var root = Command[NoState]("glow [SOURCE|DIR]")
    root.short = "Render markdown on the CLI, with pizzazz!"
    root.hooks.run = "glow"
    # cobra.MaximumNArgs(1) upstream: with an explicit args rule the
    # legacy unknown-command check for a root with children is skipped,
    # so a file/dir/URL positional reaches the run hook.
    root.args = Optional[ArgsRule](ArgsRule.maximum_n(1))
    var tree = CommandTree[NoState](root^, NoState())
    var fs = tree.flags(tree.root())
    _ = fs[].string("config", "", "config file")
    _ = fs[].bool("pager", False, "display with pager", "p")
    _ = fs[].bool("tui", False, "display with tui", "t")
    _ = fs[].string("style", "auto", "style name or JSON path", "s")
    _ = fs[].int("width", 0, "word-wrap at width (set to 0 to disable)", "w")
    _ = fs[].bool(
        "all", False, "show system files and directories (TUI-mode only)", "a"
    )
    _ = fs[].bool(
        "line-numbers", False, "show line numbers (TUI-mode only)", "l"
    )
    _ = fs[].bool(
        "preserve-new-lines", False, "preserve newlines in the output", "n"
    )
    _ = fs[].bool(
        "images",
        True,
        "render images when the terminal supports it (unsupported in this port)",
    )
    _ = fs[].int(
        "image-max-rows", 20, "maximum number of terminal rows an image may occupy (0 for no limit)"
    )
    _ = fs[].bool("mouse", False, "enable mouse wheel (TUI-mode only)", "m")
    return tree^


def _hook(slot: Int, tag: String, mut inv: Invocation[NoState]) raises:
    if slot != SLOT_RUN:
        return
    var fr = FlagReader(inv.flags())
    run(fr, inv.args())


def main() raises:
    var tree = _build()
    var st = Settings()
    st.version = VERSION
    var res = execute_with[NoState](tree, _args(), st, _hook)
    if res:
        exit(1)
