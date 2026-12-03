"""tui.pflag.commandline: the process-global flag set (FLG-260, FLG-262).

`command_line()` returns a lazily created `ArcPointer[FlagSet]` named
`argv[0]` with ExitOnError; `parse_command_line()` parses `argv[1:]`. The set
lives in the stdlib's named-global slot (`std.ffi._Global`, see
docs/learnings.md).
"""

from std.ffi import _Global
from std.memory import ArcPointer
from std.sys import argv

from tui.pflag.flagset import ErrorHandling, FlagError, FlagSet


def _init_command_line() -> ArcPointer[FlagSet]:
    var args = argv()
    var name = String()
    if len(args) > 0:
        name = String(args[0])
    return ArcPointer(FlagSet(name, ErrorHandling.EXIT_ON_ERROR))


comptime _COMMAND_LINE = _Global["tui_pflag_command_line", _init_command_line]


def command_line() raises -> ArcPointer[FlagSet]:
    """FLG-260: the process-global set (a handle: copies share the set)."""
    return _COMMAND_LINE.get_or_create_ptr()[].copy()


def parse_command_line() raises -> Optional[FlagError]:
    """FLG-260: parse `argv[1:]` with the global set."""
    var args = argv()
    var rest = List[String]()
    for i in range(1, len(args)):
        rest.append(String(args[i]))
    var cl = command_line()
    return cl[].parse(rest)
