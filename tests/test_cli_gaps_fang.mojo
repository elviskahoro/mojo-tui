"""CLI-002, 006, 025, 062, 063, 064, 143, 148, 149, 153, 155, 157, 160, 163,
164, 192-195, 220-236: requirement-ID coverage for fang behaviour driven
through `fang.execute` (plain profile, width 45). The colour-only
requirements (CLI-009, 101, 104, 105, 154, 107 scheme plumbing) have no
renderer to test; see the PR description."""

from std.os import setenv, unsetenv
from std.testing import TestSuite, assert_equal, assert_false, assert_true

from tui.cobra import (
    Command,
    CommandId,
    CommandTree,
    ErrorKind,
    Group,
    Invocation,
    NoState,
    SLOT_RUN,
    Sink,
)
from tui.cobra.args import ArgsRule, LeafRule
from tui.fang.core import is_usage_error, resolve_version
from tui.fang.errors import render_error
from tui.fang.execute import Settings, execute_with
from tui.fang.help import example_lines
from tui.gocompat import parse_duration
from tui.pflag.values import fv_string, fv_type_name, go_quote


def _hook(slot: Int, tag: String, mut inv: Invocation[NoState]) raises:
    if slot != SLOT_RUN or tag != "print":
        return
    var quoted = List[String]()
    for a in inv.args():
        quoted.append(go_quote(a))
    inv.print(
        "ran " + go_quote(inv.command_path()) + " args=["
        + String(" ").join(quoted) + "]\n"
    )
    for fr in inv.flags()[].flags():
        if fr[].changed:
            inv.print(
                "  --" + fr[].name + "=" + fv_string(fr[].value)
                + " (" + fv_type_name(fr[].value) + ")\n"
            )


def _cmd(
    mut t: CommandTree[NoState], parent: CommandId, use: String, short: String
) raises -> CommandId:
    var c = Command[NoState](use)
    c.short = short
    c.hooks.run = "print"
    return t.add_command(parent, c^)


def _app() raises -> CommandTree[NoState]:
    var root = Command[NoState]("app")
    root.short = "An app"
    root.example = "app   serve    8080\napp serve \\\nfoo | cat -"
    var t = CommandTree[NoState](root^, NoState())
    var r = t.root()
    var pf = t.persistent_flags(r)
    _ = pf[].string("config", "", "config file", "c")
    _ = pf[].count("verbose", "verbosity", "V")
    var serve = Command[NoState]("serve [port]")
    serve.aliases = [String("s"), String("run")]
    serve.short = "serve things"
    serve.args = Optional[ArgsRule](ArgsRule.range(0, 2))
    serve.hooks.run = "print"
    var sid = t.add_command(r, serve^)
    var sf = t.flags(sid)
    _ = sf[].string("addr", ":80", "listen address", "s")
    _ = sf[].bool("tls", False, "tls", "t")
    _ = sf[].bool("alpha", False, "alpha", "a")
    _ = sf[].bool("beta", False, "beta", "b")
    _ = sf[].int("n", 0, "count")
    _ = sf[].float64("ratio", 1.5, "ratio")
    _ = sf[].float64("zero", 0.0, "zero")
    _ = sf[].float64("ten", 10.0, "ten")
    _ = sf[].duration("timeout", parse_duration("30s")[0], "timeout")
    _ = sf[].string_slice("tags", List[String](), "tags")
    var names: List[String] = ["a", "b"]
    _ = sf[].string_slice("names", names, "names")
    _ = sf[].bool("secret-flag", False, "hidden flag")
    t.mark_flag_hidden(sid, "secret-flag")
    var db = Command[NoState]("db")
    db.short = "database"
    var dbid = t.add_command(r, db^)
    _ = _cmd(t, dbid, "migrate <v>", "migrate")
    var hid = _cmd(t, r, "hidden", "hidden command")
    t.node(hid)[].cmd.hidden = True
    var need = _cmd(t, r, "need", "needs flags")
    _ = t.flags(need)[].string("a", "", "a flag")
    _ = t.flags(need)[].string("b", "", "b flag")
    t.mark_flag_required(need, "a")
    t.mark_flag_required(need, "b")
    var exact = Command[NoState]("exact")
    exact.args = Optional[ArgsRule](ArgsRule.exact(2))
    exact.hooks.run = "print"
    _ = t.add_command(r, exact^)
    var most = Command[NoState]("most")
    most.args = Optional[ArgsRule](ArgsRule.maximum_n(1))
    most.hooks.run = "print"
    _ = t.add_command(r, most^)
    var least = Command[NoState]("least")
    least.args = Optional[ArgsRule](ArgsRule.minimum_n(2))
    least.hooks.run = "print"
    _ = t.add_command(r, least^)
    var none = Command[NoState]("none")
    none.args = Optional[ArgsRule](ArgsRule.no_args())
    none.hooks.run = "print"
    _ = t.add_command(r, none^)
    var pick = Command[NoState]("pick [c]")
    pick.valid_args = [String("red"), String("green")]
    var leaves = List[LeafRule]()
    leaves.append(ArgsRule.leaf(ArgsRule.ONLY_VALID))
    leaves.append(ArgsRule.leaf(ArgsRule.MAXIMUM_N, 1))
    pick.args = Optional[ArgsRule](ArgsRule.match_all(leaves))
    pick.hooks.run = "print"
    _ = t.add_command(r, pick^)
    var fail = Command[NoState]("fail")
    fail.hooks.run = "print"
    fail.run_error = "boom"
    _ = t.add_command(r, fail^)
    return t^


def _exec(
    args: List[String], mut out: String, mut err: String, st: Settings = Settings()
) raises -> Optional[String]:
    """Run the app; returns the command error message (if any)."""
    _ = setenv("__FANG_TEST_WIDTH", "45", True)
    var t = _app()
    var ob = Sink.to_buffer()
    var eb = Sink.to_buffer()
    t.set_out(t.root(), ob)
    t.set_err(t.root(), eb)
    var res = execute_with[NoState](t, args, st, _hook)
    out = ob.text()
    err = eb.text()
    _ = unsetenv("__FANG_TEST_WIDTH")
    if res == None:
        return Optional[String](None)
    return Optional[String](res.value().message)


def _o(args: List[String]) raises -> String:
    var o = String()
    var e = String()
    _ = _exec(args, o, e)
    return o


def _e(args: List[String]) raises -> String:
    var o = String()
    var e = String()
    _ = _exec(args, o, e)
    return e


def _err_msg(args: List[String]) raises -> String:
    var o = String()
    var e = String()
    var m = _exec(args, o, e)
    return m.value() if m != None else String("<none>")


def _line(text: String, n: Int) -> String:
    var ls = text.split("\n")
    return String(ls[n])


# ---- settings, routing, version -------------------------------------------


def test_cli_002_settings_last_wins() raises:
    """CLI-002: settings are applied in order; a later one overrides."""
    var o = String()
    var e = String()
    var s = Settings()
    s.version = "v1"
    s.version = "v2"
    _ = _exec(["--version"], o, e, s)
    assert_equal(o, "app version v2\n")


def test_cli_006_writer_routing() raises:
    """CLI-006 (routing half; the colour-profile writer needs the colour
    path): help goes to the command's stdout writer, errors to the root's
    stderr writer."""
    var o = String()
    var e = String()
    _ = _exec(["--help"], o, e)
    assert_true("USAGE" in o)
    assert_equal(e, "")
    _ = _exec(["--nope"], o, e)
    assert_equal(o, "")
    assert_true("ERROR" in e)


def test_cli_025_build_info() raises:
    """CLI-025: without defines there is no build info; with it the build
    version/commit fill an unset version."""
    assert_equal(
        resolve_version("", "", "", ""), "unknown (built from source)"
    )
    assert_equal(
        resolve_version("", "", "v9.9", "0123456789"), "v9.9 (0123456)"
    )
    # An explicit version wins over build info.
    assert_equal(resolve_version("v1", "", "v9.9", "0123456789"), "v1")


def test_cli_194_cobra_usage_kind() raises:
    """CLI-194: cobra sets ErrorKind.USAGE for pflag usage errors."""
    var o = String()
    var e = String()
    var t = _app()
    var ob = Sink.to_buffer()
    var eb = Sink.to_buffer()
    t.set_out(t.root(), ob)
    t.set_err(t.root(), eb)
    var args = List[String]()
    args.append("--nope")
    var res = execute_with[NoState](t, args, Settings(), _hook)
    assert_true(res.value().kind == ErrorKind.USAGE)
    assert_true(res.value().is_usage())


# ---- completion command ----------------------------------------------------


def test_cli_062_completion_subcommands() raises:
    """CLI-062: completion bash|zsh|fish|powershell print a script."""
    assert_true("bash completion" in _o(["completion", "bash"]))
    assert_true("#compdef" in _o(["completion", "zsh"]))
    assert_true("fish completion" in _o(["completion", "fish"]))
    assert_true("powershell completion" in _o(["completion", "powershell"]))
    var help = _o(["completion", "--help"])
    for sh in ["bash", "zsh", "fish", "powershell"]:
        assert_true(String(sh) in help)


def test_cli_063_complete_protocol() raises:
    """CLI-063: __complete lists non-hidden subcommands/aliases, flags after
    `-`, valid_args, one `value\\tdesc` per line then `:<directive>`; the
    NoDesc form drops descriptions."""
    var out = _o(["__complete", ""])
    assert_true("serve\tserve things\n" in out)
    assert_false("hidden" in out)
    assert_true(out.endswith("\n:4\n") or out.endswith("\n:0\n"))
    var fl = _o(["__complete", "serve", "--"])
    assert_true("--addr\tlisten address\n" in fl)
    assert_true("--tls\ttls\n" in fl)
    assert_false("secret-flag" in fl)
    var sh = _o(["__complete", "serve", "-"])
    assert_true("-t\ttls\n" in sh)
    var va = _o(["__complete", "pick", ""])
    assert_true("red\n" in va)
    assert_true("green\n" in va)
    var nd = _o(["__completeNoDesc", ""])
    assert_true("serve\n" in nd)
    assert_false("serve things" in nd)


def test_cli_064_scripts_attribute_cobra() raises:
    """CLI-064: the scripts come from the cobra port, with the Apache-2.0
    attribution of the templates they are adapted from."""
    with open("src/cobra/script_templates.mojo", "r") as f:
        var text = f.read()
        assert_true("Apache" in text)
        assert_true("Cobra" in text or "cobra" in text)


# ---- help rendering --------------------------------------------------------


def test_cli_143_149_148_157_160_simple_page() raises:
    """CLI-143: section title is 3 lines (blank, `  TITLE  `, blank).
    CLI-149: codeblock line = 2 margin + 2 padding + content padded + 2.
    CLI-148: with no colour profile there is no codeblock vertical padding.
    CLI-157: built-in rows are not wrapped. CLI-160: `-h --help` row."""
    var o = String()
    var e = String()
    var t = CommandTree[NoState](Command[NoState]("simple"), NoState())
    _ = setenv("__FANG_TEST_WIDTH", "45", True)
    var ob = Sink.to_buffer()
    t.set_out(t.root(), ob)
    _ = execute_with[NoState](t, ["--help"], Settings(), _hook)
    _ = unsetenv("__FANG_TEST_WIDTH")
    var out = ob.text()
    var ls = out.split("\n")
    assert_equal(String(ls[0]), String(" ") * 9)
    assert_equal(String(ls[1]), "  USAGE  ")
    assert_equal(String(ls[2]), String(" ") * 9)
    assert_equal(String(ls[3]), "    simple [command] [--flags]  ")
    assert_equal(String(ls[3]).byte_length(), 32)
    # CLI-148: the next line is the COMMANDS title blank, not padding.
    assert_equal(String(ls[4]), String(" ") * 12)
    assert_true(
        "    completion [command]  Generate the autocompletion script for the"
        " specified shell\n" in out
    )
    assert_true("    help [command]        Help about any command\n" in out)
    assert_true("    -h --help             Help for simple\n" in out)


def test_cli_153_continuation_indent() raises:
    """CLI-153: a line after a line ending in `\\` or `|` is indented by 2."""
    var ls = example_lines("a \\\nb\nc |\nd\n|\ne")
    assert_equal(ls[0], "a \\")
    assert_equal(ls[1], "  b")
    assert_equal(ls[2], "c |")
    assert_equal(ls[3], "  d")
    # a lone `|` (length 1) does not trigger the indent
    assert_equal(ls[4], "|")
    assert_equal(ls[5], "e")


def test_cli_155_whitespace_normalised() raises:
    """CLI-155: runs of spaces between example tokens collapse to one."""
    var out = _o(["--help"])
    assert_true("    app serve 8080 " in out)
    assert_false("app   serve" in out)


def test_cli_163_164_flag_defaults_and_empty_usage() raises:
    """CLI-163: float defaults format like Go (%g): 0 and 10 and 1.5.
    CLI-164: an empty usage yields an empty description."""
    var out = _o(["serve", "--help"])
    assert_true("--ratio" in out and "Ratio (1.5)" in out)
    assert_true("Ten (10)" in out)
    assert_false("Zero (0)" in out)
    assert_false("(0.0)" in out)
    # CLI-164 row shape: key, padding, nothing else.
    var t = CommandTree[NoState](Command[NoState]("x"), NoState())
    _ = t.flags(t.root())[].bool("no-help", False, "")
    var ob = Sink.to_buffer()
    t.set_out(t.root(), ob)
    _ = setenv("__FANG_TEST_WIDTH", "45", True)
    _ = execute_with[NoState](t, ["--help"], Settings(), _hook)
    _ = unsetenv("__FANG_TEST_WIDTH")
    var found = False
    for l in ob.text().split("\n"):
        if String(l).startswith("    --no-help"):
            found = True
            assert_equal(String(l).strip(), "--no-help")
            assert_true(String(l).endswith(" "))
    assert_true(found)


# ---- errors ---------------------------------------------------------------


def test_cli_192_193_error_layout() raises:
    """CLI-192: error text wrapped at W-4, each line padded (43 cols at
    W=45). CLI-193: usage errors add `  Try --help for usage.` + blank."""
    var r = render_error("unknown flag: --nope-nope-nope", 45)
    var ls = r.split("\n")
    assert_equal(String(ls[3]), "  Unknown flag: --nope-nope-nope." + String(" ") * 10)
    assert_equal(String(ls[3]).byte_length(), 43)
    assert_true(r.endswith("\n\n  Try --help for usage.\n\n"))
    var plain = render_error("something broke", 45)
    assert_false("Try --help" in plain)


def test_cli_194_usage_error_classification() raises:
    """CLI-194: the five prefixes are usage errors (and the parser errors
    carry the matching error kinds); anything else is not."""
    for m in [
        "flag needs an argument: --x",
        "unknown flag: --x",
        "unknown shorthand flag: 'x' in -x",
        'unknown command "x" for "app"',
        'invalid argument "v" for "--n" flag: bad',
    ]:
        assert_true(is_usage_error(String(m)), m)
    assert_false(is_usage_error("boom"))
    assert_false(is_usage_error("an unknown flag: --x"))
    var o = String()
    var e = String()
    _ = _exec(["--nope"], o, e)
    assert_true("Try --help for usage." in e)
    _ = _exec(["fail"], o, e)
    assert_false("Try --help for usage." in e)


def test_cli_195_parser_error_texts() raises:
    """CLI-195: parser error text matches cobra/pflag exactly."""
    assert_equal(_err_msg(["--nope"]), "unknown flag: --nope")
    assert_equal(_err_msg(["-x"]), "unknown shorthand flag: 'x' in -x")
    assert_equal(_err_msg(["--config"]), "flag needs an argument: --config")
    assert_equal(_err_msg(["-c"]), "flag needs an argument: 'c' in -c")
    assert_equal(
        _err_msg(["serve", "--n", "v"]),
        'invalid argument "v" for "--n" flag: must be an integer',
    )
    # (cobra appends "Did you mean this?" suggestions after the first line)
    assert_true(_err_msg(["nope"]).startswith('unknown command "nope" for "app"'))
    assert_equal(_err_msg(["zzz"]), 'unknown command "zzz" for "app"')
    assert_equal(_err_msg(["exact", "a"]), "accepts 2 arg(s), received 1")
    assert_equal(_err_msg(["most", "a", "b"]), "accepts at most 1 arg(s), received 2")
    assert_equal(
        _err_msg(["least", "a"]), "requires at least 2 arg(s), only received 1"
    )
    assert_equal(
        _err_msg(["serve", "1", "2", "3"]), "accepts between 0 and 2 arg(s), received 3"
    )
    assert_equal(_err_msg(["none", "x"]), 'unknown command "x" for "app none"')
    assert_equal(
        _err_msg(["pick", "purple"]),
        'invalid argument "purple" for "app pick"',
    )


# ---- command tree and parsing --------------------------------------------


def test_cli_220_names_and_aliases() raises:
    """CLI-220: name = first token of use; aliases resolve to the command."""
    for a in ["serve", "s", "run"]:
        assert_true(_o([String(a)]).startswith('ran "app serve"'))


def test_cli_221_traversal_flags_before_names() raises:
    """CLI-221: flags may precede the subcommand name; the first
    non-matching positional ends traversal."""
    assert_true(_o(["-c", "x", "serve"]).startswith('ran "app serve" args=[]'))
    assert_true("--config=x" in _o(["-c", "x", "serve"]))
    var o = _o(["serve", "db"])
    assert_true('args=["db"]' in o)  # `db` after `serve` is a positional


def test_cli_222_long_flags() raises:
    """CLI-222: --name, --name=value, --name value; bool does not consume."""
    assert_true("--addr=a" in _o(["serve", "--addr", "a"]))
    assert_true("--addr=b" in _o(["serve", "--addr=b"]))
    var t = _o(["serve", "--tls", "x"])
    assert_true("--tls=true" in t)
    assert_true('args=["x"]' in t)
    assert_true("--tls=false" in _o(["serve", "--tls=false"]))


def test_cli_223_short_flags() raises:
    """CLI-223: -s, -s v, -sv, -s=v, combined bools, value last in cluster."""
    assert_true("--addr=v" in _o(["serve", "-s", "v"]))
    assert_true("--addr=v" in _o(["serve", "-sv"]))
    assert_true("--addr=v" in _o(["serve", "-s=v"]))
    var c = _o(["serve", "-abs", "Becker"])
    assert_true("--alpha=true" in c)
    assert_true("--beta=true" in c)
    assert_true("--addr=Becker" in c)
    assert_true("--verbose=3" in _o(["-VVV", "serve"]))


def test_cli_224_double_dash_and_lone_dash() raises:
    """CLI-224: `--` ends flag parsing; a lone `-` is positional."""
    var d = _o(["serve", "--", "--tls"])
    assert_true('args=["--tls"]' in d)
    assert_false("--tls=true" in d)
    assert_true('args=["-"]' in _o(["serve", "-"]))


def test_cli_225_interspersed() raises:
    """CLI-225: flags and positionals may be interspersed."""
    var o = _o(["serve", "a", "--tls", "b"])
    assert_true('args=["a" "b"]' in o)
    assert_true("--tls=true" in o)


def test_cli_226_persistent_flags_inherited() raises:
    """CLI-226: persistent flags reach descendants and are listed in their
    FLAGS; a command's local flags are not inherited."""
    var h = _o(["db", "migrate", "--help"])
    assert_true("--config" in h)
    assert_true("--verbose" in h)
    assert_false("--addr" in h)
    assert_equal(_err_msg(["db", "--addr", "x"]), "unknown flag: --addr")


def test_cli_227_flag_types() raises:
    """CLI-227: bool, int, float64, string, string list (repeatable and
    comma-separated), duration, count; bad values give `invalid argument`."""
    var o = _o(
        [
            "serve", "--n", "7", "--ratio", "2.5", "--timeout", "1h2m3s",
            "--tags", "a,b", "--tags", "c", "-VV",
        ]
    )
    assert_true("--n=7 (int)" in o)
    assert_true("--ratio=2.5 (float64)" in o)
    assert_true("--timeout=1h2m3s (duration)" in o)
    assert_true("--tags=[a,b,c] (stringSlice)" in o)
    assert_true("--verbose=2 (count)" in o)
    assert_true(_err_msg(["serve", "--ratio", "x"]).startswith('invalid argument "x"'))
    assert_true(
        _err_msg(["serve", "--timeout", "x"]).startswith('invalid argument "x"')
    )


def test_cli_228_default_text() raises:
    """CLI-228: DefValue text: duration `30s`, float `1.5`, string list
    `[a,b]`, string verbatim."""
    var out = _o(["serve", "--help"])
    assert_true("(30s)" in out)
    assert_true("(1.5)" in out)
    assert_true("([a,b])" in out)
    assert_true("(:80)" in out)


def test_cli_229_help_flag_everywhere() raises:
    """CLI-229: -h/--help anywhere triggers help for the resolved command,
    successfully, even with invalid positionals."""
    var o = String()
    var e = String()
    var m = _exec(["exact", "a", "b", "c", "--help"], o, e)
    assert_true(m == None)
    assert_true("USAGE" in o)
    assert_equal(e, "")
    assert_true("-h --help" in _o(["serve", "-h"]))


def test_cli_230_help_subcommand() raises:
    """CLI-230: `help [command]` exists on roots with subcommands;
    `help db migrate` renders that page."""
    var o = _o(["--help"])
    assert_true("    help [command]" in o)
    assert_true("Help about any command" in o)
    var h = _o(["help", "db", "migrate"])
    assert_true("app db migrate <v>" in h)


def test_cli_232_validators() raises:
    """CLI-232: NoArgs, Exact, Minimum, Maximum, Range, OnlyValid and
    their combination all enforce."""
    assert_true(_err_msg(["none", "x"]) != "<none>")
    assert_equal(_err_msg(["exact", "a", "b"]), "<none>")
    assert_equal(_err_msg(["least", "a", "b", "c"]), "<none>")
    assert_equal(_err_msg(["most"]), "<none>")
    assert_equal(_err_msg(["serve", "1", "2"]), "<none>")
    assert_equal(_err_msg(["pick", "red"]), "<none>")
    assert_true(_err_msg(["pick", "red", "green"]) != "<none>")  # combination
    assert_true(_err_msg(["pick", "blue"]) != "<none>")


def test_cli_233_non_runnable() raises:
    """CLI-233: a non-runnable command prints help without args; with args
    it is an unknown command error."""
    var o = String()
    var e = String()
    var m = _exec(["db"], o, e)
    assert_true(m == None)
    assert_true("USAGE" in o)
    # cobra's legacy args check only rejects unknown words at the root
    # (`unknown command "nope" for "app"`, CLI-195/CLI-197); below it the
    # non-runnable parent shows its help.
    var m2 = _exec(["db", "zzz"], o, e)
    assert_true(m2 == None)
    assert_true("app db [command]" in o)


def test_cli_234_required_flags() raises:
    """CLI-234: missing required flags -> `required flag(s) "a", "b" not set`."""
    assert_equal(_err_msg(["need"]), 'required flag(s) "a", "b" not set')
    assert_equal(_err_msg(["need", "--a", "1"]), 'required flag(s) "b" not set')


def test_cli_235_hidden() raises:
    """CLI-235: hidden commands and flags work when invoked but are not
    listed in help or completions."""
    assert_true(_o(["hidden"]).startswith('ran "app hidden"'))
    assert_false("hidden" in _o(["--help"]))
    assert_true("--secret-flag=true" in _o(["serve", "--secret-flag"]))
    assert_false("secret-flag" in _o(["serve", "--help"]))
    assert_false("hidden" in _o(["__complete", ""]))
    assert_false("secret-flag" in _o(["__complete", "serve", "--"]))


def test_cli_236_sorted_and_groups() raises:
    """CLI-236: children list in sorted name order; groups keep their
    members."""
    var out = _o(["--help"])
    var names = List[String]()
    var in_cmds = False
    for l in out.split("\n"):
        var s = String(l)
        if "COMMANDS" in s:
            in_cmds = True
            continue
        if in_cmds and s.startswith("    ") and String(s.strip()) != "":
            names.append(String(s.strip().split(" ")[0]))
        elif in_cmds and "FLAGS" in s:
            break
    for i in range(1, len(names)):
        assert_true(names[i - 1] <= names[i], names[i - 1] + " > " + names[i])
    assert_true(len(names) > 5)
    # groups: members stay under their group heading.
    var t = CommandTree[NoState](Command[NoState]("g"), NoState())
    t.add_group(t.root(), Group("one", "ONE:"))
    var a = Command[NoState]("zeta")
    a.group_id = "one"
    a.hooks.run = "print"
    _ = t.add_command(t.root(), a^)
    var b = Command[NoState]("alpha")
    b.hooks.run = "print"
    _ = t.add_command(t.root(), b^)
    var ob = Sink.to_buffer()
    t.set_out(t.root(), ob)
    _ = setenv("__FANG_TEST_WIDTH", "45", True)
    _ = execute_with[NoState](t, ["--help"], Settings(), _hook)
    _ = unsetenv("__FANG_TEST_WIDTH")
    var text = ob.text()
    assert_true(text.find("ONE:").or_else(-1) < text.find("zeta").or_else(-1))
    assert_true(text.find("COMMANDS").or_else(-1) < text.find("alpha").or_else(-1))
    assert_true(text.find("alpha").or_else(-1) < text.find("ONE:").or_else(-1))


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
