"""Sequin: human-readable ANSI sequences (port of charmbracelet/sequin).

Reads stdin (or runs the command after `--`, capturing its output) and
explains every escape sequence. `-r/--raw` prints the sequences quoted
without explanations. Output is unstyled plain text.
"""

from std.ffi import c_int, external_call
from std.memory import ArcPointer, stack_allocation
from std.sys import argv

from tui.cobra import ArgsRule, Command, CommandTree, Invocation, NoState, SLOT_RUN
from tui.fang.execute import Settings, execute_with
from tui.pflag.flagset import FlagSet
from tui.sequin import explain_bytes
from tui.term.ffi import string_to_c_bytes
from tui.term.tty import now_ms, read_fd, write_fd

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


def _read_all_fd(fd: Int) -> List[UInt8]:
    var acc = List[UInt8]()
    try:
        while True:
            var chunk = List[UInt8]()
            var n = read_fd(fd, chunk)
            if n == 0:
                break
            for b in chunk:
                acc.append(b)
    except:
        pass
    return acc^


def _shell_quote(a: String) -> String:
    return "'" + a.replace("'", "'\\''") + "'"


def _system(cmd: String) -> Int:
    var buf = List[UInt8]()
    for b in cmd.as_bytes():
        buf.append(b)
    buf.append(0)
    return Int(external_call["system", c_int](buf.unsafe_ptr()))


def _execute(args: List[String]) raises -> List[UInt8]:
    var cmdline = String()
    for a in args:
        cmdline += _shell_quote(a) + " "
    var tmp = "/tmp/sequin-" + String(now_ms()) + ".out"
    _ = _system(cmdline + "> " + tmp + " 2>&1")
    var body = List[UInt8]()
    try:
        var fd = _c_open(tmp, 0)
        body = _read_all_fd(fd)
        _ = external_call["close", c_int](c_int(fd))
    except:
        pass
    _ = _system("rm -f " + tmp)
    return body^


def run(fs: ArcPointer[FlagSet], args: List[String]) raises:
    var raw_mode = fs[].get_bool("raw")
    var data: List[UInt8]
    if len(args) == 0:
        data = _read_all_fd(0)
    else:
        data = _execute(args)
    var rendered = explain_bytes(data, raw_mode)
    _ = write_fd(1, rendered)


def _build() raises -> CommandTree[NoState]:
    var root = Command[NoState]("sequin")
    root.short = "Human-readable ANSI sequences"
    root.hooks.run = "sequin"
    root.args = Optional[ArgsRule](ArgsRule.arbitrary())
    var tree = CommandTree[NoState](root^, NoState())
    var fs = tree.flags(tree.root())
    _ = fs[].bool("raw", False, "raw mode (no explanation)", "r")
    return tree^


def _hook(slot: Int, tag: String, mut inv: Invocation[NoState]) raises:
    if slot != SLOT_RUN:
        return
    run(inv.flags(), inv.args())


def main() raises:
    var tree = _build()
    var st = Settings()
    st.version = VERSION
    st.without_completions = True
    var res = execute_with[NoState](tree, _args(), st, _hook)
    if res:
        exit(1)
