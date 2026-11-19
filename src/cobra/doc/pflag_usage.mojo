"""tui.cobra.doc.pflag_usage: pflag's `FlagUsagesWrapped(0)` over the doc
flag model.

Byte-exact port of the landed `tui.pflag.flagset.flag_usages_wrapped`
(W5.8, goldens `tests/goldens/pflag/`), which itself ports upstream pflag
`FlagUsagesWrapped`. Reimplemented over `List[DocFlag]` because the doc
model holds fixture-shaped flag records (W5.12's command core and W5.10's
value kinds land from parallel work items); the algorithm, the `\x00`
alignment marker and the single-space joins are identical.

Only the doc goldens' constructs are in scope: `cols == 0` (the wrapped
formatter lands with W5.11, FLG-246/FLG-251).
"""

from std.collections import List

from tui.cobra.doc.model import DocFlag
from tui.pflag.values import go_quote


def _sorted_by_name(flags: List[DocFlag]) -> List[DocFlag]:
    var out = List[DocFlag]()
    for f in flags:
        out.append(f)
    for i in range(len(out)):
        var j = i
        while j > 0 and out[j].name < out[j - 1].name:
            var tmp = out[j]
            out[j] = out[j - 1]
            out[j - 1] = tmp
            j -= 1
    return out^


def unquote_usage(flag: DocFlag) -> Tuple[String, String]:
    """pflag `UnquoteUsage`: a back-quoted placeholder in the usage string
    names the value and is stripped; otherwise the placeholder comes from the
    type label."""
    var usage = flag.usage
    var n = usage.byte_length()
    var i: Int = 0
    while i < n:
        if usage.unsafe_ptr()[unsafe_offset=i] == UInt8(96):
            var j = i + 1
            while j < n:
                if usage.unsafe_ptr()[unsafe_offset=j] == UInt8(96):
                    var name = String(usage[byte = i + 1 : j])
                    return (
                        name,
                        String(usage[byte=0:i])
                        + name
                        + String(usage[byte = j + 1 : n]),
                    )
                j += 1
            break
        i += 1
    var name = flag.kind
    if flag.kind == "bool":
        name = ""
    elif flag.kind == "boolfunc":
        name = ""
    elif flag.kind == "func":
        name = "value"
    elif flag.kind == "float64":
        name = "float"
    elif flag.kind == "int64":
        name = "int"
    elif flag.kind == "uint64":
        name = "uint"
    elif flag.kind == "stringSlice":
        name = "strings"
    elif flag.kind == "intSlice":
        name = "ints"
    elif flag.kind == "uintSlice":
        name = "uints"
    elif flag.kind == "boolSlice":
        name = "bools"
    return (name, usage)


def _default_is_zero_value(flag: DocFlag) -> Bool:
    """pflag `Flag.defaultIsZeroValue` for the fixture's kinds."""
    if flag.kind == "bool":
        return flag.default == "false" or flag.default == ""
    if (
        flag.kind == "int"
        or flag.kind == "int8"
        or flag.kind == "int16"
        or flag.kind == "int32"
        or flag.kind == "int64"
        or flag.kind == "uint"
        or flag.kind == "uint8"
        or flag.kind == "uint16"
        or flag.kind == "uint32"
        or flag.kind == "uint64"
        or flag.kind == "count"
        or flag.kind == "float32"
        or flag.kind == "float64"
    ):
        return flag.default == "0"
    if flag.kind == "string":
        return flag.default == ""
    # slices, maps and the rest: upstream's fallback list
    return (
        flag.default == "false"
        or flag.default == "<nil>"
        or flag.default == ""
        or flag.default == "0"
    )


def _find_marker(line: String) -> Int:
    var n = line.byte_length()
    var i: Int = 0
    while i < n:
        if line.unsafe_ptr()[unsafe_offset=i] == UInt8(0):
            return i
        i += 1
    return -1


def doc_flag_usages(flags: List[DocFlag]) -> String:
    """`FlagUsagesWrapped(0)` over a doc flag list, sorted by name.

    Mirrors the landed `FlagSet.flag_usages()` line for line: the `\x00`
    marker, `maxlen` padding, `Fprintln(buf, prefix, spacing, rest)`'s
    single-space joins, bool `[=true|false]`, the `no_opt_def_val`
    brackets, `(default ...)` suffixes (string defaults `go_quote`d) and the
    `(DEPRECATED: ...)` note. Hidden and deprecated flags are skipped."""
    var lines = List[String]()
    var maxlen: Int = 0

    for flag in _sorted_by_name(flags):
        if flag.hidden:
            continue
        var line: String
        if flag.shorthand != "" and flag.shorthand_deprecated == "":
            line = "  -" + flag.shorthand + ", --" + flag.name
        else:
            line = "      --" + flag.name
        var pair = unquote_usage(flag)
        var varname = pair[0]
        var usage = pair[1]
        if flag.kind == "bool":
            line += "[=true|false]"
        elif varname != "":
            line += " " + varname
        if flag.no_opt_def_val != "":
            if flag.kind == "string":
                line += '[="' + flag.no_opt_def_val + '"]'
            elif flag.kind == "bool" or flag.kind == "boolfunc":
                if flag.no_opt_def_val != "true":
                    line += "[=" + flag.no_opt_def_val + "]"
            elif flag.kind == "count":
                if flag.no_opt_def_val != "+1":
                    line += "[=" + flag.no_opt_def_val + "]"
            else:
                line += "[=" + flag.no_opt_def_val + "]"
        # \x00 marker: replaced by alignment spacing below.
        line += "\x00"
        if line.byte_length() > maxlen:
            maxlen = line.byte_length()
        line += usage
        if not _default_is_zero_value(flag):
            if flag.kind == "string":
                line += " (default " + go_quote(flag.default) + ")"
            else:
                line += " (default " + flag.default + ")"
        if flag.deprecated != "":
            line += " (DEPRECATED: " + flag.deprecated + ")"
        lines.append(line^)

    var out = String()
    for line in lines:
        var sidx = _find_marker(line)
        var spacing = String()
        var i: Int = maxlen - sidx
        while i > 0:
            spacing += " "
            i -= 1
        # Fprintln(buf, prefix, spacing, rest) joins with single spaces.
        out += (
            String(line[byte=0:sidx])
            + " "
            + spacing
            + " "
            + String(line[byte = sidx + 1 : line.byte_length()])
            + "\n"
        )
    return out^
