"""Process driver for the tui.log fatal goldens (LOG-013, LOG-175).

`Fatal` exits the process, so scripts/run_log_process_goldens.py runs each
scenario as a subprocess and compares stdout and the exit code with
tests/goldens/log/fatal/*.json. Usage: logproc <scenario>.
"""

from std.sys import argv

from tui.log import INFO, SINK_STDOUT, Level, Logger, Options, Value, v_str
from tui.log import defaultlog as g
from tui.style.color import PROFILE_NOTTY


def make(level: Level) raises -> Logger:
    var o = Options()
    o.level = level
    var l = Logger(SINK_STDOUT, o^)
    l.set_color_profile(PROFILE_NOTTY)
    return l^


def kv() -> List[Value]:
    var o = List[Value]()
    o.append(v_str("k"))
    o.append(v_str("v"))
    return o^


def main() raises:
    var args = argv()
    if len(args) != 2:
        raise Error("usage: logproc <scenario>")
    var name = String(args[1])
    if name == "fatal":
        var l = make(INFO)
        l.fatal("bye", kv())
    elif name == "fatal_filtered":
        var l = make(Level(100))
        l.fatal("hidden")
    elif name == "fatalf":
        var l = make(INFO)
        l.fatal("bye 1")
    elif name == "fatal_global":
        g.set_default(make(INFO))
        g.fatal("global")
    elif name == "fatalf_global":
        g.set_default(make(INFO))
        g.fatal("global f")
    else:
        raise Error("unknown scenario " + name)
