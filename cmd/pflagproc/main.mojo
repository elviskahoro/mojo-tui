"""The pflag process harness: runs the parser in error modes that need a
real subprocess (task W5.9, spec 10-pflag.md §4.10).

Upstream: spf13/pflag@v1.0.6 flag.go (Parse/ParseAll failure paths), read
for behaviour only. FLG-134 (ExitOnError: help exits 0, other errors print
usage then `<message>\n` and exit 2) and FLG-135 (PanicOnError) cannot be
exercised from `mojo run` — the exit happens inside `FlagSet.parse` — so
scripts/test.sh builds this binary and drives it against the byte-exact
goldens in tests/goldens/pflag/process/ (exit_*, panic_*).

Usage: pflagproc <exit|panic> [argv...] — argv tokens are the arguments
*after* the program name, exactly what `FlagSet.parse` takes (FLG-080).

The flag set is the one the process goldens describe: BoolP verbose/v,
String name (default "world"), Int n (default 1). On a successful parse
the harness prints `parsed ok; args=<comma-joined args()>` to stdout, as
the goldens record. Deferred modes (docs/decisions/w5-9-pflag-parser.md):
`exit_custom_usage` needs a storable usage callback (W5.8 adaptation #1,
returns with W5.10) and `global` needs the process-global set (W5.11).
"""

from std.collections import List
from std.sys import argv

from tui.pflag import ErrorHandling, FlagSet


def _mode(name: String) raises -> ErrorHandling:
    if name == "exit":
        return ErrorHandling.EXIT_ON_ERROR
    if name == "panic":
        return ErrorHandling.PANIC_ON_ERROR
    raise Error(
        "usage: pflagproc <exit|panic> [argv...]; '"
        + name
        + "' is deferred (see docs/decisions/w5-9-pflag-parser.md)"
    )


def main() raises:
    var raw = argv()
    if len(raw) < 2:
        raise Error("usage: pflagproc <exit|panic> [argv...]")
    var handling = _mode(raw[1])
    var fs = FlagSet("prog", handling)
    _ = fs.bool("verbose", False, "verbose output", "v")
    _ = fs.string("name", "world", "who to greet")
    _ = fs.int("n", 1, "repeat `count`")
    var arguments = List[String]()
    var i: Int = 2
    while i < len(raw):
        arguments.append(raw[i])
        i += 1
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
