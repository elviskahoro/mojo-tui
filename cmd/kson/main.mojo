"""Kson CLI: format, validate, and transpile KSON documents.

Pipe-first, gum-style: documents flow on stdin/stdout, diagnostics on
stderr. Subcommands mirror upstream's CLI (`format`, `validate`, `json`,
`yaml`) with pipeline-friendly extras: `--check` (diff + exit 1),
`--write` in place, `--style`/`--indent`/`--tabs`, and `--schema`
validation. Exit codes: 0 ok, 1 invalid document (or `--check`
mismatch), 2 usage/IO errors. Flags also read KSON_<CMD>_<FLAG> env
vars. Broken input formats through the error-tolerant AST, like
Kotlin's `Kson.format`.

Build (monorepo layout, needs the sibling mojo-kson package):

    pixi run kson
"""

from std.ffi import c_int, external_call
from std.os.path import exists
from std.sys import argv

from kson import Document, FormatOptions, FormatStyle, analyze, format
from kson.schema import parse_schema
from kson.transpile import document_to_json, document_to_yaml
from kson.value import Severity

from tui.cobra import Command, CommandId, CommandTree, Invocation, NoState, SLOT_RUN
from tui.fang.execute import Settings, execute_with
from tui.pflag.values import fv_string, fv_type_name
from tui.tea.ffi import getenv
from tui.term.tty import write_fd

comptime VERSION = "0.1.0"


def exit(code: Int):
    var _ = external_call["exit", Int](code)


def _args() -> List[String]:
    var raw = argv()
    var out = List[String]()
    for i in range(1, len(raw)):
        out.append(String(raw[i]))
    return out^


def _eprint(s: String) raises:
    _ = write_fd(2, s + "\n")


def _out(s: String) raises:
    _ = write_fd(1, s)


def _die2(msg: String) raises:
    _eprint("kson: " + msg)
    exit(2)


def _read_stdin() -> String:
    var out = String()
    try:
        while True:
            out += input() + "\n"
    except:
        pass
    return out^


def _read_input(path: String) raises -> String:
    """Read `path`, or stdin for `-`/empty. Exits 2 on IO errors."""
    if path == "-" or path.byte_length() == 0:
        return _read_stdin()
    try:
        with open(path, "r") as f:
            return f.read()
    except e:
        _die2(String(e) + ": " + path)
    return String()


def _label(path: String) -> String:
    return "<stdin>" if path == "-" or path.byte_length() == 0 else path


def _write_file(path: String, text: String) raises:
    try:
        with open(path, "w") as wf:
            wf.write(text)
    except e:
        _die2(String(e) + ": " + path)


def _report_errors(label: String, doc: Document) raises -> Bool:
    """Print diagnostics gcc-style to stderr; True when any is an ERROR."""
    var bad = False
    for e in doc.errors:
        var sev = "warning" if e.severity == Severity.WARNING else "error"
        if e.severity == Severity.ERROR:
            bad = True
        _eprint(
            label
            + ":"
            + String(e.start.line + 1)
            + ":"
            + String(e.start.column + 1)
            + ": "
            + sev
            + ": "
            + e.message
        )
    return bad


struct _Flags:
    var style: String
    var indent: Int
    var tabs: Bool
    var check: Bool
    var write: Bool
    var schema: String
    var retain: Bool
    var inputs: List[String]

    def __init__(out self):
        self.style = String()
        self.indent = -1
        self.tabs = False
        self.check = False
        self.write = False
        self.schema = String()
        self.retain = False
        self.inputs = List[String]()


def _parse(args: List[String]) raises -> _Flags:
    """Parse `--flag=value`, `--flag value`, and bare bool flags."""
    var f = _Flags()
    var i = 0
    while i < len(args):
        var a = String(args[i])
        if not a.startswith("--"):
            f.inputs.append(a)
            i += 1
            continue
        var body = String(a[byte=2:])
        var eq = -1
        var found_eq = body.find("=")
        if found_eq:
            eq = found_eq.value()
        var name = body
        var value = String()
        var has_value = False
        if eq >= 0:
            name = String(body[byte=0:eq])
            value = String(body[byte = eq + 1 :])
            has_value = True
        if (
            name == "check"
            or name == "write"
            or name == "tabs"
            or name == "retain-embed-tags"
        ):
            var on = True
            if has_value:
                on = value == "true" or value == "1" or value == "yes"
            if name == "check":
                f.check = on
            elif name == "write":
                f.write = on
            elif name == "tabs":
                f.tabs = on
            else:
                f.retain = on
            i += 1
            continue
        if not has_value:
            if i + 1 >= len(args):
                _die2("flag needs a value: --" + name)
            value = String(args[i + 1])
            i += 2
        else:
            i += 1
        if name == "style":
            f.style = value
        elif name == "indent":
            var n = -1
            var parsed = Int(value)
            if parsed:
                n = parsed.value()
            if n < 0:
                _die2("--indent must be a non-negative integer")
            f.indent = n
        elif name == "schema":
            f.schema = value
        else:
            _die2("unknown flag: --" + name)
    return f^


def _style_of(name: String) raises -> Int:
    var s = name.lower()
    if s == "" or s == "plain":
        return FormatStyle.PLAIN
    if s == "classic" or s == "json":
        return FormatStyle.CLASSIC
    if s == "delimited":
        return FormatStyle.DELIMITED
    if s == "compact":
        return FormatStyle.COMPACT
    _die2("unknown style: " + name + " (want plain|classic|delimited|compact)")
    return FormatStyle.PLAIN


def _options(f: _Flags) raises -> FormatOptions:
    var indent = 2 if f.indent < 0 else f.indent
    return FormatOptions(_style_of(f.style), indent, f.tabs)


def _with_newline(s: String) -> String:
    return s if s.endswith("\n") or s.byte_length() == 0 else s + "\n"


def _lines(text: String) -> List[String]:
    var out = List[String]()
    for line in text.split("\n"):
        out.append(String(line))
    return out^


def _diff(old: String, new: String, label: String) raises -> String:
    """Unified diff (3 lines of context) of old -> new."""
    var old_t = String(old[byte = 0 : old.byte_length() - 1]) if old.endswith(
        "\n"
    ) else old
    var new_t = String(new[byte = 0 : new.byte_length() - 1]) if new.endswith(
        "\n"
    ) else new
    var a = _lines(old_t)
    var b = _lines(new_t)
    var na = len(a)
    var nb = len(b)
    var ops = List[String]()  # " ", "-", "+" prefixed lines, in order
    if na * nb <= 4_000_000:
        # LCS table, (na+1) x (nb+1)
        var dp = List[List[Int]]()
        for _ in range(na + 1):
            var row = List[Int]()
            for _ in range(nb + 1):
                row.append(0)
            dp.append(row^)
        for i in range(na - 1, -1, -1):
            for j in range(nb - 1, -1, -1):
                if a[i] == b[j]:
                    dp[i][j] = dp[i + 1][j + 1] + 1
                else:
                    dp[i][j] = max(dp[i + 1][j], dp[i][j + 1])
        var i = 0
        var j = 0
        while i < na and j < nb:
            if a[i] == b[j]:
                ops.append(" " + a[i])
                i += 1
                j += 1
            elif dp[i + 1][j] >= dp[i][j + 1]:
                ops.append("-" + a[i])
                i += 1
            else:
                ops.append("+" + b[j])
                j += 1
        while i < na:
            ops.append("-" + a[i])
            i += 1
        while j < nb:
            ops.append("+" + b[j])
            j += 1
    else:
        for line in a:
            ops.append("-" + line)
        for line in b:
            ops.append("+" + line)
    var out = "--- " + label + "\n+++ " + label + "\n"
    # positions in a/b for hunk headers: track with each op
    var ai = 0
    var bi = 0
    var astarts = List[Int]()
    var bstarts = List[Int]()
    for op in ops:
        astarts.append(ai)
        bstarts.append(bi)
        var c = Int(op.as_bytes()[0])
        if c != 43:  # not '+'
            ai += 1
        if c != 45:  # not '-'
            bi += 1
    var idx = 0
    while idx < len(ops):
        # find next change, widen to 3 context lines each side
        var c0 = idx
        while c0 < len(ops) and Int(ops[c0].as_bytes()[0]) == 32:
            c0 += 1
        if c0 >= len(ops):
            break
        var lo = max(0, c0 - 3)
        var hi = c0
        var last_change = c0
        while hi < len(ops):
            if Int(ops[hi].as_bytes()[0]) == 32:
                if hi - last_change > 6:
                    break
            else:
                last_change = hi
            hi += 1
        var end = min(len(ops), last_change + 4)
        var na_lines = 0
        var nb_lines = 0
        for q in range(lo, end):
            var c = Int(ops[q].as_bytes()[0])
            if c != 43:
                na_lines += 1
            if c != 45:
                nb_lines += 1
        out += (
            "@@ -"
            + String(astarts[lo] + 1)
            + ","
            + String(na_lines)
            + " +"
            + String(bstarts[lo] + 1)
            + ","
            + String(nb_lines)
            + " @@\n"
        )
        for q in range(lo, end):
            out += ops[q] + "\n"
        idx = end
    return out^


def _fmt_one(src: String, opts: FormatOptions) raises -> String:
    var out = format(src, opts)
    # CLI normalization: formatted text ends with exactly one newline
    return _with_newline(out)


def cmd_format(args: List[String]) raises:
    var f = _parse(args)
    # usability shortcut: `kson format classic [file]` — a bare style word
    # that isn't an existing file selects the style
    if (
        f.style.byte_length() == 0
        and len(f.inputs) > 0
        and (
            f.inputs[0] == "plain"
            or f.inputs[0] == "classic"
            or f.inputs[0] == "delimited"
            or f.inputs[0] == "compact"
        )
        and not exists(f.inputs[0])
    ):
        f.style = String(f.inputs.pop(0))
    var opts = _options(f)
    var inputs = f.inputs.copy()
    if len(inputs) == 0:
        inputs.append(String("-"))
    if len(inputs) > 1 and not f.write and not f.check:
        _die2("multiple files need --write or --check")
    var differs = False
    for path in inputs:
        var src = _read_input(path)
        var out = _fmt_one(src, opts)
        if f.check:
            if out != src:
                differs = True
                _out(_diff(src, out, _label(path)))
        elif f.write:
            if path == "-":
                _out(_with_newline(out))
            elif out != src:
                _write_file(path, out)
        else:
            _out(_with_newline(out))
    if differs:
        exit(1)


def cmd_validate(args: List[String]) raises:
    var f = _parse(args)
    var inputs = f.inputs.copy()
    if len(inputs) == 0:
        inputs.append(String("-"))
    var schema_doc = String()
    if f.schema.byte_length() > 0:
        schema_doc = _read_input(f.schema.copy())
    var bad = False
    for path in inputs:
        var src = _read_input(path)
        var label = _label(path)
        var a = analyze(src)
        var doc = a^.take_doc()
        if _report_errors(label, doc):
            bad = True
            continue
        if f.schema.byte_length() > 0:
            var res = parse_schema(schema_doc)
            if not res.ok():
                for e in res.errors:
                    var es = e.copy()
                    _eprint(
                        f.schema
                        + ":"
                        + String(es.start.line + 1)
                        + ":"
                        + String(es.start.column + 1)
                        + ": error: "
                        + es.message
                    )
                bad = True
                continue
            for e in res.schema.value().validate(src):
                var es = e.copy()
                _eprint(
                    label
                    + ":"
                    + String(es.start.line + 1)
                    + ":"
                    + String(es.start.column + 1)
                    + ": error: "
                    + es.message
                )
                bad = True
    if bad:
        exit(1)


def cmd_transpile(args: List[String], to_yaml: Bool) raises:
    var f = _parse(args)
    if len(f.inputs) > 1:
        _die2("expected at most one input")
    var path = String("-")
    if len(f.inputs) == 1:
        path = String(f.inputs[0])
    var src = _read_input(path^)
    var label = _label(path)
    var a = analyze(src)
    var doc = a^.take_doc()
    if _report_errors(label, doc):
        exit(1)
    if to_yaml:
        _out(_with_newline(document_to_yaml(doc, f.retain)))
    else:
        _out(_with_newline(document_to_json(doc, f.retain)))


def _usage(name: String) -> String:
    if name == "style":
        return "Formatting style: plain, classic, delimited, compact"
    if name == "indent":
        return "Spaces per indent level (ignored with --tabs)"
    if name == "tabs":
        return "Indent with tabs"
    if name == "check":
        return "Print a diff and exit 1 when formatting would change the input"
    if name == "write":
        return "Write formatted output back to the input file(s)"
    if name == "schema":
        return "Path to a JSON Schema (KSON) to validate against"
    if name == "retain-embed-tags":
        return "Keep embed blocks as embedTag/embedContent objects"
    return name


def _add(
    mut tree: CommandTree[NoState],
    root: CommandId,
    name: String,
    use: String,
    short: String,
    spec: String,
) raises:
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
    var root = Command[NoState]("kson")
    root.short = "Format, validate, and transpile KSON documents"
    var tree = CommandTree[NoState](root^, NoState())
    var r = tree.root()
    _add(
        tree,
        r,
        "format",
        "format [file...]",
        "Format KSON (stdin when no file given)",
        "style:s,indent:i,tabs:b,check:b,write:b",
    )
    _add(
        tree,
        r,
        "validate",
        "validate [file...]",
        "Check KSON documents for errors",
        "schema:s",
    )
    _add(
        tree,
        r,
        "json",
        "json [file]",
        "Transpile KSON to JSON",
        "retain-embed-tags:b",
    )
    _add(
        tree,
        r,
        "yaml",
        "yaml [file]",
        "Transpile KSON to YAML",
        "retain-embed-tags:b",
    )
    _add(tree, r, "version", "version", "Print the version", "")
    return tree^


def _hook(slot: Int, tag: String, mut inv: Invocation[NoState]) raises:
    """Rebuild the flag/argument list the cmd_* functions parse."""
    if slot != SLOT_RUN:
        return
    var args = List[String]()
    for fr in inv.flags()[].flags():
        if fr[].name == "help" or fr[].name == "version":
            continue
        var v = fv_string(fr[].value)
        if not fr[].changed:
            var key = "KSON_" + tag.upper() + "_" + fr[].name.upper().replace("-", "_")
            var ev = getenv(key)
            if not ev or ev.value().byte_length() == 0:
                continue
            v = ev.value()
        var name = "--" + fr[].name
        if fv_type_name(fr[].value) == "bool":
            args.append(name if v == "true" else name + "=" + v)
        else:
            args.append(name + "=" + v)
    for a in inv.args():
        args.append(a)
    if tag == "version":
        print("kson version " + VERSION)
    elif tag == "format":
        cmd_format(args)
    elif tag == "validate":
        cmd_validate(args)
    elif tag == "json":
        cmd_transpile(args, False)
    elif tag == "yaml":
        cmd_transpile(args, True)


def main() raises:
    var tree = _build()
    var st = Settings()
    st.version = VERSION
    var res = execute_with[NoState](tree, _args(), st, _hook)
    if res:
        exit(1)
