"""VHS: run a tape file and generate its outputs (port of charmbracelet/vhs).

This port records to SVG (last frame) and HTML (all frames) only;
.gif/.mp4/.webm outputs are rejected. `vhs themes` lists the bundled
theme names. Recording (`vhs record`), publishing, and serving are
not ported.
"""

from std.ffi import c_int, external_call
from std.memory import ArcPointer, stack_allocation
from std.os.path import exists
from std.sys import argv

from tui.cobra import ArgsRule, Command, CommandId, CommandTree, Invocation, NoState, SLOT_RUN
from tui.fang.execute import Settings, execute_with
from tui.pflag.flagset import FlagSet
from tui.term.ffi import string_to_c_bytes
from tui.term.tty import is_terminal, read_fd, write_fd
from tui.term.emulate import Screen
from tui.vhs import (
    is_known_theme,
    render_frames_html,
    render_frames_svg,
    run_tape,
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


def _c_open(path: String, flags: Int) raises -> Int:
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
    return String(unsafe_from_utf8=Span[UInt8](acc))


def _write_file(path: String, content: String) raises:
    var fd = _c_open(path, 577)
    _ = write_fd(fd, content)
    _ = external_call["close", c_int](c_int(fd))


def _read_stdin() -> String:
    var acc = List[UInt8]()
    try:
        while True:
            var chunk = List[UInt8]()
            var n = read_fd(0, chunk)
            if n == 0:
                break
            for b in chunk:
                acc.append(b)
    except:
        pass
    return String(unsafe_from_utf8=Span[UInt8](acc))


def _log(msg: String):
    try:
        _ = write_fd(2, msg + "\n")
    except:
        pass


def run(fs: ArcPointer[FlagSet], args: List[String]) raises:
    var quiet = fs[].get_bool("quiet")
    if fs[].changed("publish") and fs[].get_bool("publish"):
        raise Error("vhs publish is not supported by this port")
    var tape_text = String()
    if len(args) > 0 and args[0] != "-":
        var filename = args[0]
        if not filename.endswith(".tape"):
            filename += ".tape"
        if not exists(filename):
            raise Error("open " + filename + ": no such file or directory")
        if not quiet:
            _log("File: " + args[0])
        tape_text = _read_file(filename)
    else:
        if is_terminal(0):
            raise Error("no input provided: pass a tape file or pipe one on stdin")
        tape_text = _read_stdin()
    if tape_text.byte_length() == 0:
        raise Error("no input provided")
    var cli_outputs = fs[].get_string_slice("output")
    var result = run_tape(tape_text)
    if len(cli_outputs) > 0:
        result.outputs = cli_outputs.copy()
    if len(result.errors) > 0:
        for e in result.errors:
            _log("  error: " + e)
        raise Error("recording failed")
    var screens = List[Screen]()
    for f in result.frames:
        screens.append(f.screen.copy())
    for dest in result.outputs:
        if dest.endswith(".svg"):
            _write_file(dest, render_frames_svg(screens, result.settings))
            if not quiet:
                _log("WROTE " + dest)
        elif dest.endswith(".html") or dest.endswith(".htm"):
            _write_file(dest, render_frames_html(screens, result.settings))
            if not quiet:
                _log("WROTE " + dest)
        else:
            raise Error(
                "unsupported output "
                + dest
                + ": this port writes .svg and .html files only"
            )
    for shot in result.screenshots:
        var one = List[Screen]()
        one.append(shot[1].copy())
        _write_file(shot[0], render_frames_svg(one, result.settings))
        if not quiet:
            _log("WROTE " + shot[0])


def _themes_hook(slot: Int, tag: String, mut inv: Invocation[NoState]) raises:
    if slot != SLOT_RUN:
        return
    var fs = inv.flags()
    var markdown = fs[].get_bool("markdown")
    var names = List[String]()
    names.append("default")
    names.append("Dracula")
    names.append("GitHub Dark")
    if markdown:
        for n in names:
            print("- " + n)
    else:
        for n in names:
            print(n)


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
    var root = Command[NoState]("vhs")
    root.short = "Run a given tape file and generates its outputs."
    root.hooks.run = "vhs"
    root.args = Optional[ArgsRule](ArgsRule.maximum_n(1))
    var tree = CommandTree[NoState](root^, NoState())
    var fs = tree.flags(tree.root())
    _ = fs[].string_slice("output", List[String](), "file name(s) of video output", "o")
    _ = fs[].bool("publish", False, "publish your GIF to vhs.charm.sh (not supported by this port)", "p")
    _ = fs[].bool("quiet", False, "quiet do not log messages", "q")
    var themes_id = _add_cmd(tree, tree.root(), "themes", "themes", "List all the themes")
    var tfs = tree.flags(themes_id)
    _ = tfs[].bool("markdown", False, "output as markdown")
    return tree^


def _hook(slot: Int, tag: String, mut inv: Invocation[NoState]) raises:
    if slot == SLOT_RUN:
        run(inv.flags(), inv.args())


def main() raises:
    var tree = _build()
    var st = Settings()
    st.version = VERSION
    st.without_completions = True
    var res = execute_with[NoState](tree, _args(), st, _hook_with_themes)
    if res:
        exit(1)


def _hook_with_themes(
    slot: Int, tag: String, mut inv: Invocation[NoState]
) raises:
    if tag == "themes":
        _themes_hook(slot, tag, inv)
    else:
        _hook(slot, tag, inv)
