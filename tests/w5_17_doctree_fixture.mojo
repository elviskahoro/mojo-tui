"""W5.17 doctree fixture (tests/goldens/cobra/fixtures/doctree.json).

The declarative command tree the cobra doc goldens were generated from
(`docFixture()` in `tests/goldens/gen/cmd/cobra/docs.go`, built through
`fixture.go`): every flag default here is the *DefValue* the Go build
produces (pflag `CountP` → "0", `BoolP` → "true"/"false", `StringSliceP`
→ "[a,b]"), which is what the doc generators print.

Aliases (`say`) and `suggest_for` (`counts`) are not part of any doc output
and have no field in the doc model.

Path order (`w5_17_doctree_paths`): depth-first `Commands()` order of a
fresh tree — root, dummy, echo{deprecated, echosub, times}, print, rich,
secret{inner} — exactly the golden generator's `walk`.
"""

from std.collections import List

from tui.cobra.doc import DocFlag, DocTree, doc_bool_flag


def w5_17_strtwo_flag() -> DocFlag:
    return DocFlag(
        "strtwo",
        "t",
        "string",
        "two",
        "help message for parent flag strtwo",
        persistent=True,
    )


def build_w5_17_doctree() raises -> DocTree:
    """A fresh fixture build (one per render, like the golden generator)."""
    var t = DocTree(
        "root",
        "Root short description",
        "Root long description",
        runnable=True,
    )
    t.add_flag(0, DocFlag("rootflag", "r", "string", "two", "", persistent=True))
    t.add_flag(0, w5_17_strtwo_flag())

    var print_node = t.add_command(
        0,
        "print [string to print]",
        "Print anything to the screen",
        "an absolutely utterly useless command for testing.",
    )
    t.add_flag(
        print_node,
        DocFlag(
            "strthree",
            "s",
            "string",
            "three",
            "help message for flag strthree",
            persistent=True,
        ),
    )
    t.add_flag(
        print_node,
        DocFlag("intthree", "i", "int", "345", "help message for flag intthree"),
    )
    t.add_flag(
        print_node,
        DocFlag(
            "boolthree",
            "b",
            "bool",
            "true",
            "help message for flag boolthree",
            no_opt_def_val="true",
        ),
    )

    var echo = t.add_command(
        0,
        "echo [string to echo]",
        "Echo anything to the screen",
        "an utterly useless command for testing",
        example="Just run cobra-test echo",
    )
    t.add_flag(
        echo,
        DocFlag(
            "strone",
            "s",
            "string",
            "one",
            "help message for flag strone",
            persistent=True,
        ),
    )
    t.add_flag(
        echo,
        DocFlag(
            "persistentbool",
            "p",
            "bool",
            "false",
            "help message for flag persistentbool",
            no_opt_def_val="true",
            persistent=True,
        ),
    )
    t.add_flag(
        echo,
        DocFlag("intone", "i", "int", "123", "help message for flag intone"),
    )
    t.add_flag(
        echo,
        DocFlag(
            "boolone",
            "b",
            "bool",
            "true",
            "help message for flag boolone",
            no_opt_def_val="true",
        ),
    )

    var times = t.add_command(
        echo,
        "times [# times] [string to echo]",
        "Echo anything to the screen more times",
        "a slightly useless command for testing.",
        runnable=True,
    )
    t.add_flag(
        times,
        DocFlag(
            "strtwo",
            "t",
            "string",
            "2",
            "help message for child flag strtwo",
            persistent=True,
        ),
    )
    t.add_flag(
        times,
        DocFlag("inttwo", "j", "int", "234", "help message for flag inttwo"),
    )
    t.add_flag(
        times,
        DocFlag(
            "booltwo",
            "c",
            "bool",
            "false",
            "help message for flag booltwo",
            no_opt_def_val="true",
        ),
    )

    _ = t.add_command(
        echo,
        "echosub [string to print]",
        "second sub command for echo",
        "an absolutely utterly useless command for testing gendocs!.",
        runnable=True,
    )
    _ = t.add_command(
        echo,
        "deprecated [can't do anything here]",
        "A command which is deprecated",
        "an absolutely utterly useless command for testing deprecation!.",
        deprecated="Please use echo instead",
    )

    _ = t.add_command(0, "dummy [action]", "Performs a dummy action")

    var rich = t.add_command(
        0,
        "rich",
        "Rich formatting <tags> & *stars* `ticks`",
        long=(
            "First paragraph with **bold**, _under_, a \\backslash and a"
            " - dash.\n\nSecond paragraph:\n  indented line\n- bullet one\n-"
            " bullet two\n.dot at line start\n'quote at line start"
        ),
        example="  rich --mode=fast file.txt\n  rich -l 3 # comment",
        runnable=True,
    )
    t.add_flag(rich, DocFlag("mode", "m", "string", "auto", "the `mode` to use"))
    t.add_flag(
        rich,
        DocFlag(
            "color",
            "",
            "string",
            "auto",
            "colour mode",
            no_opt_def_val="always",
        ),
    )
    t.add_flag(
        rich,
        DocFlag(
            "level",
            "l",
            "count",
            "0",
            "verbosity level",
            no_opt_def_val="+1",
        ),
    )
    t.add_flag(rich, DocFlag("tags", "", "stringSlice", "[a,b]", "tags to apply"))
    t.add_flag(
        rich,
        DocFlag(
            "sd",
            "x",
            "bool",
            "false",
            "shorthand deprecated",
            no_opt_def_val="true",
            shorthand_deprecated="use --sd",
        ),
    )
    t.add_flag(rich, DocFlag("hid", "", "string", "", "hidden flag", hidden=True))
    t.add_flag(
        rich,
        DocFlag(
            "long-usage",
            "",
            "string",
            "",
            (
                "a very long usage string that goes on and on and on to exceed"
                " sixty bytes for yaml"
            ),
        ),
    )

    var secret = t.add_command(
        0,
        "secret",
        "Hidden command",
        hidden=True,
        runnable=True,
    )
    _ = t.add_command(secret, "inner", "Inner of hidden", runnable=True)

    return t^


def w5_17_find_by_path(tree: DocTree, words: List[String]) raises -> Int:
    """The golden generator's `findByPath`: walk children by name."""
    var node = tree.root()
    for w in words:
        var found = -1
        var kids = tree.children_sorted(node)
        for c in kids:
            if tree.name(c) == w:
                found = c
                break
        if found < 0:
            raise Error("w5_17 fixture: no command " + w)
        node = found
    return node


def w5_17_walk_paths() -> List[List[String]]:
    """The golden generator's `walk` over a fresh tree: depth-first,
    `Commands()` order (sorted children), fixture commands only."""
    var paths = List[List[String]]()
    paths.append(List[String]())
    var root_order = List[String]()
    root_order.append("dummy")
    root_order.append("echo")
    root_order.append("print")
    root_order.append("rich")
    root_order.append("secret")
    for top in root_order:
        var p = List[String]()
        p.append(top)
        paths.append(p^)
        if top == "echo":
            var echo_order = List[String]()
            echo_order.append("deprecated")
            echo_order.append("echosub")
            echo_order.append("times")
            for sub in echo_order:
                var q = List[String]()
                q.append("echo")
                q.append(sub)
                paths.append(q^)
        elif top == "secret":
            var r = List[String]()
            r.append("secret")
            r.append("inner")
            paths.append(r^)
    return paths^


def w5_17_golden_name(path: List[String]) -> String:
    """The golden file stem for one walked path: `root` or
    `root_<path joined with _>`."""
    if len(path) == 0:
        return "root"
    var name = String("root")
    for w in path:
        name += "_" + w
    return name^
