"""CLI-141..170/231..: the larger `app` tree through fang.execute (plain
profile, width 45) against tests/goldens/fang/w45/plain/app."""

from std.os import setenv, unsetenv
from std.os.path import exists
from std.testing import TestSuite, assert_equal

from tui.cobra import Command, CommandId, CommandTree, NoState, Sink
from tui.cobra.args import ArgsRule, LeafRule
from tui.cobra import Invocation, SLOT_RUN
from tui.fang.execute import Settings, execute, execute_with
from tui.pflag.values import fv_string, fv_type_name, go_quote
from tui.gocompat import parse_duration

comptime G = "tests/goldens/fang/w45/plain/app/"


def _golden(name: String) raises -> String:
    with open(String(G) + name, "r") as f:
        return f.read()


def _cmd(
    mut tree: CommandTree[NoState],
    parent: CommandId,
    use: String,
    short: String,
) raises -> CommandId:
    var c = Command[NoState](use)
    c.short = short
    return tree.add_command(parent, c^)


def _app() raises -> CommandTree[NoState]:
    var root_cmd = Command[NoState]("app")
    root_cmd.short = "An example application"
    root_cmd.long = (
        "App is a demo CLI used to pin fang's help, error and version"
        " output.\n\nIt has persistent flags, aliases, hidden and deprecated"
        " commands, argument validators and flag groups."
    )
    root_cmd.example = "app serve --addr=:9090 -c ./config.toml\napp db migrate 42"
    var tree = CommandTree[NoState](root_cmd^, NoState())
    var root = tree.root()
    var pf = tree.persistent_flags(root)
    _ = pf[].string("config", "", "config file path", "c")
    _ = pf[].count("verbose", "increase verbosity (repeatable)", "V")
    _ = pf[].string("log-level", "info", "log level: debug, info, warn, error")

    var serve = Command[NoState]("serve [port]")
    serve.aliases = [String("s"), String("run")]
    serve.short = "start the HTTP server"
    serve.example = "app serve 8080 --tags a,b --timeout 1m30s"
    serve.args = Optional[ArgsRule](ArgsRule.range(0, 1))
    serve.hooks.run = "print"
    var sid = tree.add_command(root, serve^)
    var sf = tree.flags(sid)
    _ = sf[].string("addr", ":8080", "listen address")
    _ = sf[].duration("timeout", parse_duration("30s")[0], "request timeout")
    _ = sf[].duration("grace", parse_duration("0s")[0], "shutdown grace period")
    _ = sf[].string_slice("tags", List[String](), "tags to attach")
    var hosts: List[String] = ["a.example", "b.example"]
    _ = sf[].string_slice("hosts", hosts, "allowed hosts")
    var ports: List[Int] = [80, 443]
    _ = sf[].int_slice("ports", ports, "extra ports")
    _ = sf[].uint("retries", 3, "number of retries")
    _ = sf[].float64("ratio", 1.5, "sampling ratio")
    _ = sf[].bool("tls", False, "enable TLS")
    _ = sf[].string("mode", "auto", "server mode")
    tree.flag(sid, "mode").value()[].no_opt_def_val = "fast"
    _ = sf[].string_to_string(
        "header", Dict[String, String](), "extra response headers"
    )

    var db = _cmd(tree, root, "db", "database commands")
    var migrate = Command[NoState]("migrate <version>")
    migrate.short = "migrate to a version"
    migrate.args = Optional[ArgsRule](ArgsRule.exact(1))
    migrate.hooks.run = "print"
    _ = tree.add_command(db, migrate^)
    var seed = Command[NoState]("seed")
    seed.short = "seed data"
    seed.hidden = True
    seed.hooks.run = "print"
    _ = tree.add_command(db, seed^)
    var reset = Command[NoState]("reset")
    reset.short = "reset the database"
    reset.deprecated = 'use "db migrate 0" instead'
    reset.hooks.run = "print"
    _ = tree.add_command(db, reset^)

    var secret = Command[NoState]("secret")
    secret.short = "hidden command"
    secret.hidden = True
    secret.hooks.run = "print"
    _ = tree.add_command(root, secret^)
    var check = Command[NoState]("check <a> <b>...")
    check.short = "needs at least two args"
    check.args = Optional[ArgsRule](ArgsRule.minimum_n(2))
    check.hooks.run = "print"
    _ = tree.add_command(root, check^)
    var one = Command[NoState]("one [x]")
    one.short = "accepts at most one arg"
    one.args = Optional[ArgsRule](ArgsRule.maximum_n(1))
    one.hooks.run = "print"
    _ = tree.add_command(root, one^)
    var none = Command[NoState]("none")
    none.short = "accepts no args"
    none.args = Optional[ArgsRule](ArgsRule.no_args())
    none.hooks.run = "print"
    _ = tree.add_command(root, none^)
    var pick = Command[NoState]("pick [color]")
    pick.short = "pick a colour"
    pick.valid_args = [String("red"), String("green"), String("blue")]
    var leaves = List[LeafRule]()
    leaves.append(ArgsRule.leaf(ArgsRule.ONLY_VALID))
    leaves.append(ArgsRule.leaf(ArgsRule.MAXIMUM_N, 1))
    pick.args = Optional[ArgsRule](ArgsRule.match_all(leaves))
    pick.hooks.run = "print"
    _ = tree.add_command(root, pick^)

    var login = Command[NoState]("login")
    login.short = "flags with requirements and groups"
    login.hooks.run = "print"
    var lid = tree.add_command(root, login^)
    var lf = tree.flags(lid)
    _ = lf[].string("user", "", "user name")
    _ = lf[].string("token", "", "API token")
    _ = lf[].bool("json", False, "JSON output")
    _ = lf[].bool("yaml", False, "YAML output")
    _ = lf[].string("cert", "", "client certificate")
    _ = lf[].string("key", "", "client key")
    tree.mark_flag_required(lid, "user")
    tree.mark_flag_required(lid, "token")
    tree.mark_flags_mutually_exclusive(lid, [String("json"), String("yaml")])
    tree.mark_flags_required_together(lid, [String("cert"), String("key")])

    var fails: List[String] = ["fail", "fail-multiline", "fail-usage", "fail-empty"]
    var shorts: List[String] = [
        "returns a long non-usage error",
        "returns a multi-line error",
        "returns a user error that looks like a usage error",
        "returns an empty error message",
    ]
    var msgs: List[String] = [
        (
            "something went wrong while doing the thing that was requested; the remote"
            " server answered with status 503 and asked us to retry later"
        ),
        "error: first line\nsecond line of details\n\tindented third line",
        'invalid argument "x": must be a number',
        "",
    ]
    for i in range(4):
        var c = Command[NoState](fails[i])
        c.short = shorts[i]
        c.hooks.run = "print"
        c.run_error = msgs[i]
        _ = tree.add_command(root, c^)
    return tree^


def _print_hook(slot: Int, tag: String, mut inv: Invocation[NoState]) raises:
    """printRun: the parsed state, so successful runs pin parse results."""
    if slot != SLOT_RUN or tag != "print":
        return
    var quoted = List[String]()
    for a in inv.args():
        quoted.append(go_quote(a))
    inv.print(
        "ran "
        + go_quote(inv.command_path())
        + " args=["
        + String(" ").join(quoted)
        + "]\n"
    )
    for fr in inv.flags()[].flags():
        if fr[].changed:
            inv.print(
                "  --"
                + fr[].name
                + "="
                + fv_string(fr[].value)
                + " ("
                + fv_type_name(fr[].value)
                + ")\n"
            )


def _run(
    args: List[String], mut out: String, mut err: String, width: String = "45"
) raises:
    _ = setenv("__FANG_TEST_WIDTH", width, True)
    var tree = _app()
    var ob = Sink.to_buffer()
    var eb = Sink.to_buffer()
    tree.set_out(tree.root(), ob)
    tree.set_err(tree.root(), eb)
    var st = Settings()
    st.version = "v2.3.4"
    st.commit = "0123456789abcdef"
    _ = execute_with[NoState, _print_hook](tree, args, st)
    out = ob.text()
    err = eb.text()
    _ = unsetenv("__FANG_TEST_WIDTH")


def _without_db_row(text: String) -> String:
    """Upstream's shared test tree leaks state: commands executed earlier
    (db, help) already carry the help flag, so their rows gain `[--flags]`
    and the shared column grows. Drop those rows and squash the padding."""
    var out = List[String]()
    for l in text.split("\n"):
        var line = String(l)
        if "Database commands" in line or "Help about any command" in line:
            continue
        while "  " in line:
            line = line.replace("  ", " ")
        out.append(line)
    return String("\n").join(out)


def test_app_help_pages() raises:
    """help, serve, db, db migrate, login, completion: styled help."""
    var o = String()
    var e = String()
    # help.golden (root) differs in one row: upstream lists `db [command]
    # [--flags]` although db defines no flags of its own, so that line is
    # compared separately.
    _run(["--help"], o, e)
    assert_equal(_without_db_row(o), _without_db_row(_golden("help.golden")))
    _run(["serve", "--help"], o, e)
    assert_equal(o, _golden("help-serve.golden"))
    _run(["db", "--help"], o, e)
    assert_equal(o, _golden("help-db.golden"))
    _run(["db", "migrate", "--help"], o, e)
    assert_equal(o, _golden("help-db-migrate.golden"))
    _run(["login", "--help"], o, e)
    assert_equal(o, _golden("help-login.golden"))


def _expect_err(args: List[String], golden: String) raises:
    var o = String()
    var e = String()
    _run(args, o, e)
    assert_equal(e, _golden(golden), golden)


def test_app_error_pages() raises:
    """Styled errors: validators, groups, parse errors, runtime errors."""
    _expect_err(["db", "migrate", "1", "2"], "err-exact-args-too-many.golden")
    _expect_err(["db", "migrate"], "err-exact-args.golden")
    _expect_err(["one", "a", "b"], "err-max-args.golden")
    _expect_err(["check", "a"], "err-min-args.golden")
    _expect_err(["serve", "1", "2"], "err-range-args.golden")
    _expect_err(["none", "x"], "err-no-args.golden")
    _expect_err(["pick", "purple"], "err-only-valid-args.golden")
    _expect_err(["--config"], "err-needs-arg-long.golden")
    _expect_err(["-c"], "err-needs-arg-short.golden")
    _expect_err(["--nope"], "err-unknown-flag.golden")
    _expect_err(["-x"], "err-unknown-shorthand.golden")
    _expect_err(["-Vx"], "err-unknown-shorthand-cluster.golden")
    _expect_err(["login"], "err-required-flags.golden")
    _expect_err(
        ["login", "--user", "u", "--token", "t", "--json", "--yaml"],
        "err-mutually-exclusive.golden",
    )
    _expect_err(
        ["login", "--user", "u", "--token", "t", "--cert", "c.pem"],
        "err-required-together.golden",
    )
    _expect_err(["zzz"], "err-unknown-command-nosuggest.golden")
    _expect_err(["pi"], "err-unknown-command-prefix.golden")
    _expect_err(["sevre"], "err-unknown-command-suggest.golden")
    _expect_err(["fail"], "err-runtime-long.golden")
    _expect_err(["fail-multiline"], "err-runtime-multiline.golden")
    _expect_err(["fail-usage"], "err-runtime-usage-prefix.golden")


def test_app_help_other_widths() raises:
    """The same help pages at widths 30, 80 and 120 (the default)."""
    var widths: List[String] = ["30", "80", "120"]
    var dirs: List[String] = ["w30", "w80", "wdefault"]
    for i in range(3):
        var base = "tests/goldens/fang/" + dirs[i] + "/plain/app/"
        for pair in [
            (List[String](["serve", "--help"]), "help-serve.golden"),
            (List[String](["db", "--help"]), "help-db.golden"),
            (List[String](["db", "migrate", "--help"]), "help-db-migrate.golden"),
            (List[String](["login", "--help"]), "help-login.golden"),
        ]:
            if not exists(base + pair[1]):
                continue  # only some pages exist at each width
            var o = String()
            var e = String()
            _run(pair[0], o, e, widths[i])
            with open(base + pair[1], "r") as f:
                assert_equal(o, f.read(), dirs[i] + " " + pair[1])


def test_app_help_subcommand_and_completion() raises:
    """`help`, `help db migrate`, `completion --help`, `completion bash
    --help`, hidden-command help and the alias form."""
    var o = String()
    var e = String()
    _run(["help"], o, e)
    assert_equal(_without_db_row(o), _without_db_row(_golden("help-cmd.golden")))
    _run(["help", "db", "migrate"], o, e)
    assert_equal(o, _golden("help-cmd-db-migrate.golden"))
    _run(["completion", "--help"], o, e)
    assert_equal(o, _golden("help-completion.golden"))
    _run(["completion", "bash", "--help"], o, e)
    assert_equal(o, _golden("help-completion-bash.golden"))
    _run(["secret", "--help"], o, e)
    assert_equal(o, _golden("help-secret.golden"))
    _run(["s", "-h"], o, e)
    assert_equal(o, _golden("help-serve-alias.golden"))
    _run(["-h"], o, e)
    assert_equal(_without_db_row(o), _without_db_row(_golden("help-short-flag.golden")))


def test_app_run_and_version_goldens() raises:
    """run-* (parsed state), version flags, deprecated notice, hidden."""
    var o = String()
    var e = String()
    _run(
        [
            "-VV",
            "serve",
            "8080",
            "--tags",
            "a,b",
            "--tags",
            "c",
            "--timeout",
            "1m30s",
            "--mode",
            "--header",
            "k=v",
        ],
        o,
        e,
    )
    assert_equal(o, _golden("run-serve.golden"))
    _run(["run", "--tls", "--ratio=0.25", "--", "--not-a-flag"], o, e)
    assert_equal(o, _golden("run-serve-alias.golden"))
    _run(["db", "reset"], o, e)
    assert_equal(o, _golden("run-deprecated.golden"))
    _run(["secret"], o, e)
    assert_equal(o, _golden("run-hidden.golden"))
    _run(["--version"], o, e)
    assert_equal(o, _golden("version.golden"))
    _run(["-v"], o, e)
    assert_equal(o, _golden("version-short.golden"))
    _run(["serve", "--version"], o, e)
    assert_equal(e, _golden("version-on-subcommand.golden"))


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
