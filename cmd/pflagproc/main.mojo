"""The pflag process harness: runs the parser in error modes that need a
real subprocess (tasks W5.9/W5.11, spec 10-pflag.md §4.10/§4.22).

Upstream: spf13/pflag@v1.0.6 flag.go (Parse/ParseAll failure paths), read
for behaviour only. FLG-134 (ExitOnError: help exits 0, other errors print
usage then `<message>\n` and exit 2) and FLG-135 (PanicOnError) cannot be
exercised from `mojo run` — the exit happens inside `FlagSet.parse` — so
scripts/test.sh builds this binary and drives it against the byte-exact
goldens in tests/goldens/pflag/process/ (exit_*, panic_*). W5.11 adds the
`global` mode (FLG-260): the same flag set defined through the
process-global `command_line()` wrappers and parsed by
`parse_command_line()`, which names the set after `argv[0]` — the runner
execs this binary as `prog` so the goldens' `Usage of prog:` matches byte
for byte.

Usage: pflagproc [argv...] with the mode in the `PFLAGPROC_MODE`
environment variable (`exit|panic|global`). The mode travels out of
band because the `global` mode parses the process's real `argv[1:]`
(FLG-260) — an argv mode token would pollute the positional args the
goldens pin. argv tokens are the arguments *after* the program name,
exactly what `FlagSet.parse` takes (FLG-080).

The flag set is the one the process goldens describe: BoolP verbose/v,
String name (default "world"), Int n (default 1). On a successful parse
the harness prints `parsed ok; args=<comma-joined args()>` to stdout, as
the goldens record. Deferred modes (docs/decisions/w5-9-pflag-parser.md):
`exit_custom_usage` needs a storable usage callback (W5.8 adaptation #1,
blocked on the toolchain).
"""

from std.collections import List
from std.ffi import external_call
from std.memory import Pointer
from std.sys import argv

from tui.pflag import ErrorHandling, FlagSet
from tui.pflag.process import command_line, parse_command_line

comptime _U8 = Scalar[DType.uint8]
comptime _CharPtr = Pointer[mut=True, _U8, MutUntrackedOrigin]


def _mode_from_env() raises -> String:
    var key = String("PFLAGPROC_MODE")
    var p: Optional[_CharPtr] = external_call["getenv", Optional[_CharPtr]](
        key.as_c_string_span()
    )
    if p is None:
        return ""
    var q = p[]
    var bs = List[UInt8]()
    var i: Int = 0
    while Int(q[unsafe_offset=i]) != 0:
        bs.append(q[unsafe_offset=i])
        i += 1
    return String(unsafe_from_utf8=Span[UInt8](bs))


def _mode(name: String) raises -> ErrorHandling:
    if name == "exit":
        return ErrorHandling.EXIT_ON_ERROR
    if name == "panic":
        return ErrorHandling.PANIC_ON_ERROR
    raise Error(
        "usage: pflagproc <exit|panic|global> [argv...]; '"
        + name
        + "' is deferred (see docs/decisions/w5-9-pflag-parser.md)"
    )


def main() raises:
    var raw = argv()
    var mode = _mode_from_env()
    if mode == "":
        raise Error("usage: pflagproc [argv...] (mode in $PFLAGPROC_MODE)")
    var arguments = List[String]()
    var i: Int = 1
    while i < len(raw):
        arguments.append(raw[i])
        i += 1
    if mode == "global":
        # FLG-260: define through the process-global set; parse the
        # process's own argv[1:] (the mode token is in the env, not
        # argv, so it cannot pollute the positional arguments).
        var g = command_line()
        _ = g.bool("verbose", False, "verbose output", "v")
        _ = g.string("name", "world", "who to greet")
        _ = g.int("n", 1, "repeat `count`")
        var err = parse_command_line()
        if err != None:
            raise Error(err[].message())
        var joined = String()
        var first = True
        for a in g.args():
            if not first:
                joined += ","
            first = False
            joined += a
        print("parsed ok; args=" + joined + "\n", end="")
        return
    var fs = FlagSet("prog", _mode(mode))
    _ = fs.bool("verbose", False, "verbose output", "v")
    _ = fs.string("name", "world", "who to greet")
    _ = fs.int("n", 1, "repeat `count`")
    var err = fs.parse(arguments)
    if err != None:
        # Unreachable for exit/panic (parse exits inside), but keep the
        # error visible instead of printing the success line if a future
        # mode returns it.
        raise Error(err[].message())
    var joined = String()
    var first = True
    for a in fs.args():
        if not first:
            joined += ","
        first = False
        joined += a
    print("parsed ok; args=" + joined + "\n", end="")
