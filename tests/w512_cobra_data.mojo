"""GENERATED FILE — do not edit by hand.

W5.12 cobra core golden cases, embedded as Mojo source because the
Mojo test runner has no golden-file reader (tests/tone_golden_data.mojo
set this precedent). Regenerate with
`python3 scripts/gen_w512_cobra_cases.py`.

Sources: tests/goldens/cobra/{exec/<W5.12 dirs>, find/<find,nested,
noopt,stripflags>} — every row whose requirement IDs fall in W5.12's
sections (09 §4.1-§4.6, §4.20) or the core-support set, excluding
DEVIATION rows (hand-asserted in tests/test_w512_cobra_core.mojo,
README D6), default-writers rows (cmd/cobraproc subprocess harness)
and rows whose fixture needs W5.10 value kinds. Skipped rows are
listed in docs/decisions/w5-12-cobra-core.md.
"""

from std.collections import List


@fieldwise_init
struct FxFlag(Copyable, Movable):
    var name: String
    var short: String
    var kind: String
    var default: String
    var usage: String
    var no_opt: String
    var has_no_opt: Bool
    var persistent: Bool
    var hidden: Bool
    var deprecated: String
    var shorthand_deprecated: String
    var required: Bool
    var completion: String  # kind|directive|v1\x1fv2
    var exts: List[String]
    var has_exts: Bool
    var dirname: Bool


@fieldwise_init
struct FxArgsSpec(Copyable, Movable):
    var kind: String  # "" unset | no_args | arbitrary | only_valid | no_duplicates | minimum | maximum | exact | range | match_all | exact_valid
    var a: Int
    var b: Int
    var all: List[String]  # match_all members kind:a:b


@fieldwise_init
struct FxNode(Copyable, Movable):
    var parent: Int  # -1 = root; nodes are in DFS preorder
    var use: String
    var short: String
    var long: String
    var example: String
    var version: String
    var deprecated: String
    var display_name: String
    var has_display: Bool
    var group_id: String
    var help_command_group_id: String
    var completion_command_group_id: String
    var err_prefix: String
    var flag_error_format: String
    var runnable: Bool
    var hooks: Bool
    var hook_err_slot: String
    var hook_err_message: String
    var run_error: String
    var hidden: Bool
    var silence_errors: Bool
    var silence_usage: Bool
    var disable_flag_parsing: Bool
    var disable_suggestions: Bool
    var traverse_children: Bool
    var suggestions_minimum_distance: Int
    var fparse_unknown: Bool
    var args: FxArgsSpec
    var aliases: List[String]
    var suggest_for: List[String]
    var valid_args: List[String]
    var arg_aliases: List[String]
    var groups_ids: List[String]
    var groups_titles: List[String]
    var flags: List[FxFlag]
    var flag_groups: List[String]
    var valid_args_fn: String
    var comp_opts: List[String]  # key=value
    var templates: List[String]  # help|usage|version, "" when unset


@fieldwise_init
struct FxConfig(Copyable, Movable):
    var prefix_matching: Bool
    var command_sorting: Bool
    var case_insensitive: Bool
    var traverse_run_hooks: Bool


@fieldwise_init
struct Fixture(Copyable, Movable):
    var name: String
    var config: FxConfig
    var nodes: List[FxNode]


@fieldwise_init
struct ChangedFlag(Copyable, Movable):
    var name: String
    var kind: String
    var value: String


@fieldwise_init
struct ExecCase(Copyable, Movable):
    var source: String
    var fixture: Int
    var argv: List[String]
    var want_out: String
    var want_err: String
    var want_error: String
    var has_error: Bool
    var panic: String
    var want_path: String
    var has_path: Bool
    var changed: List[ChangedFlag]
    var ids: List[String]
    var env: List[String]  # KEY=VALUE


@fieldwise_init
struct FindCase(Copyable, Movable):
    var source: String
    var fixture: Int
    var traverse: Bool
    var argv: List[String]
    var want_path: String
    var want_args: List[String]
    var want_error: String
    var has_error: Bool
    var ids: List[String]


def w512_fixtures() -> List[Fixture]:
    var out = List[Fixture]()
    out.append(
        Fixture(
            "allowlist",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "root",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "child",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    True,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "sibling",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "case-insensitive",
            FxConfig(False, True, True, False),
            [
                FxNode(
                    -1,
                    "root",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "child",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    ["alternative"],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    1,
                    "GrandChild",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "case-sensitive",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "root",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "child",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    ["alternative"],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    1,
                    "GrandChild",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "complete",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "prog",
                    "Program",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "pflag",
                            "p",
                            "string",
                            "",
                            "persistent flag",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "prefix|4|red\tthe colour red\x1fgreen\x1fblue",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "pbool",
                            "",
                            "bool",
                            "false",
                            "persistent bool",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "rlocal",
                            "",
                            "string",
                            "",
                            "root local",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                    ],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "first",
                    "First command",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    ["one"],
                    [],
                    ["alpha\tA desc", "beta\tB desc", "gamma"],
                    ["delta"],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "second",
                    "Second command",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "file",
                            "f",
                            "string",
                            "",
                            "input file",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            ["yaml", "json"],
                            True,
                            False,
                        ),
                        FxFlag(
                            "anyfile",
                            "",
                            "string",
                            "",
                            "any file",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            True,
                            False,
                        ),
                        FxFlag(
                            "dir",
                            "",
                            "string",
                            "",
                            "a directory",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            True,
                        ),
                        FxFlag(
                            "mode",
                            "m",
                            "string",
                            "",
                            "the mode",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            (
                                "prefix|36|fast\tquick mode\x1fslow\tslow"
                                " mode\x1f_activeHelp_ choose a mode"
                            ),
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "count",
                            "",
                            "int",
                            "0",
                            "how many",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            True,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "verbose",
                            "v",
                            "bool",
                            "false",
                            "verbose",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "level",
                            "l",
                            "count",
                            "0",
                            "level",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "tags",
                            "",
                            "stringSlice",
                            "",
                            "tags",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "opt",
                            "o",
                            "string",
                            "",
                            "optional value",
                            "yes",
                            True,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "fixed|4|yes\x1fno",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "secret",
                            "",
                            "string",
                            "",
                            "hidden",
                            "",
                            False,
                            False,
                            True,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "old",
                            "",
                            "string",
                            "",
                            "deprecated",
                            "",
                            False,
                            False,
                            False,
                            "do not use",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                    ],
                    [],
                    "prefix|4|apple\tfruit\x1fbanana\x1f_activeHelp_ pick a fruit",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "echo",
                    "Echo args",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "str",
                            "s",
                            "string",
                            "",
                            "a string",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "bool",
                            "b",
                            "bool",
                            "false",
                            "a bool",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                    ],
                    [],
                    "echo|0|",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "hidden",
                    "Hidden",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    True,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "deprecated",
                    "Deprecated",
                    "",
                    "",
                    "",
                    "no",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "nested",
                    "Nested parent",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    6,
                    "leaf1",
                    "Leaf one",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    6,
                    "leaf2",
                    "Leaf two",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "noparse",
                    "No flag parsing",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    True,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "echo|0|",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "fgroups",
                    "Flag groups",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "ra",
                            "",
                            "string",
                            "",
                            "ra",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "rb",
                            "",
                            "string",
                            "",
                            "rb",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "oa",
                            "",
                            "string",
                            "",
                            "oa",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "ob",
                            "",
                            "string",
                            "",
                            "ob",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "xa",
                            "",
                            "string",
                            "",
                            "xa",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "xb",
                            "",
                            "string",
                            "",
                            "xb",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                    ],
                    [
                        "required_together|ra rb",
                        "one_required|oa ob",
                        "mutually_exclusive|xa xb",
                    ],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "multi",
                    "Shorthand clusters",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "aaa",
                            "a",
                            "bool",
                            "false",
                            "a",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "sss",
                            "s",
                            "bool",
                            "false",
                            "s",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "ddd",
                            "d",
                            "string",
                            "",
                            "d",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "fixed|4|d1\x1fd2",
                            [],
                            False,
                            False,
                        ),
                    ],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "positional",
                    "No subcommands after args",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "loc",
                            "",
                            "bool",
                            "false",
                            "local",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        )
                    ],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    12,
                    "inner",
                    "Inner",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "d0",
                    "directive 0",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "fixed|0|x\tdesc x",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "d1",
                    "directive 1",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "fixed|1|x\tdesc x",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "d2",
                    "directive 2",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "fixed|2|x\tdesc x",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "d4",
                    "directive 4",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "fixed|4|x\tdesc x",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "d8",
                    "directive 8",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "fixed|8|x\tdesc x",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "d16",
                    "directive 16",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "fixed|16|x\tdesc x",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "d32",
                    "directive 32",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "fixed|32|x\tdesc x",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "d6",
                    "directive 6",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "fixed|6|x\tdesc x",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "d63",
                    "directive 63",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "fixed|63|x\tdesc x",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "d64",
                    "directive 64",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "fixed|64|x\tdesc x",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "complete-disabled-cmd",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "prog",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    ["disable_default_cmd=1"],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "sub",
                    "Sub",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "complete-hidden-cmd",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "prog",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    ["hidden_default_cmd=1"],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "sub",
                    "Sub",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "complete-lone-root",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "prog",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "echo|4|",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "complete-options",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "prog",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    ["default_shell_comp_directive=4", "disable_descriptions=1"],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "sub",
                    "Sub cmd",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "own",
                    "Own directive",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    ["default_shell_comp_directive=2"],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "fn",
                    "Has fn",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "fixed|8|yaml",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "deprecated",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "root",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "old",
                            "",
                            "string",
                            "",
                            "old flag",
                            "",
                            False,
                            False,
                            False,
                            "use --new",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "new",
                            "",
                            "string",
                            "",
                            "new flag",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "both",
                            "b",
                            "bool",
                            "false",
                            "short deprecated",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "use --both",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                    ],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "olds",
                    "Old sub",
                    "",
                    "",
                    "",
                    "use news instead",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "news",
                    "New sub",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "disable-flag-parsing",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "root",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "req",
                            "",
                            "string",
                            "",
                            "required persistent",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            True,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "pv",
                            "",
                            "bool",
                            "false",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                    ],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "raw",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    True,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "empty-use",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "sub",
                    "Sub",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "errprefix",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "root",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "root error prefix:",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "sub",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "sub error prefix:",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "plain",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "find",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "root",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "foo",
                            "f",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "bar",
                            "b",
                            "string",
                            "something",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                    ],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "child",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "flagerror",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "c",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "This is expected: %w",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "help",
                            "",
                            "bool",
                            "false",
                            "help for c",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        )
                    ],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "flaggroups-all-set-ok",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "testcmd",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "a",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "b",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "c",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "d",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "e",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "f",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "g",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                    ],
                    ["required_together|a b"],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "subcmd",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "subonly",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        )
                    ],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "flaggroups-conflicting-groups-unused",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "testcmd",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "a",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "b",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "c",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "d",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "e",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "f",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "g",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                    ],
                    ["required_together|a b", "mutually_exclusive|a b"],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "subcmd",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "subonly",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        )
                    ],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "flaggroups-exclusive-not-satisfied",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "testcmd",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "a",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "b",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "c",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "d",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "e",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "f",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "g",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                    ],
                    ["mutually_exclusive|a b c"],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "subcmd",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "subonly",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        )
                    ],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "flaggroups-exclusive-sorted-order",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "testcmd",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "a",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "b",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "c",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "d",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "e",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "f",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "g",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                    ],
                    [
                        "mutually_exclusive|a d",
                        "mutually_exclusive|a b",
                        "mutually_exclusive|a c",
                    ],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "subcmd",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "subonly",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        )
                    ],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "flaggroups-multiple-exclusive-first-error",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "testcmd",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "a",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "b",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "c",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "d",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "e",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "f",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "g",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                    ],
                    ["mutually_exclusive|a b c", "mutually_exclusive|a d"],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "subcmd",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "subonly",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        )
                    ],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "flaggroups-multiple-one-required-first-error",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "testcmd",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "a",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "b",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "c",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "d",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "e",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "f",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "g",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                    ],
                    ["one_required|a b", "one_required|d e"],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "subcmd",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "subonly",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        )
                    ],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "flaggroups-multiple-required-first-error",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "testcmd",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "a",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "b",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "c",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "d",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "e",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "f",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "g",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                    ],
                    ["required_together|a b c", "required_together|a d"],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "subcmd",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "subonly",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        )
                    ],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "flaggroups-no-flags",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "testcmd",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "a",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "b",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "c",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "d",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "e",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "f",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "g",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                    ],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "subcmd",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "subonly",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        )
                    ],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "flaggroups-one-required-not-satisfied",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "testcmd",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "a",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "b",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "c",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "d",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "e",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "f",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "g",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                    ],
                    ["one_required|a b"],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "subcmd",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "subonly",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        )
                    ],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "flaggroups-one-required-sorted-order",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "testcmd",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "a",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "b",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "c",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "d",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "e",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "f",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "g",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                    ],
                    ["one_required|d e", "one_required|a b", "one_required|f g"],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "subcmd",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "subonly",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        )
                    ],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "flaggroups-persistent-exclusive-fail",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "testcmd",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "a",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "b",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "c",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "d",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "e",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "f",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "g",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                    ],
                    [
                        "required_together|a e",
                        "required_together|e f",
                        "mutually_exclusive|f g",
                    ],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "subcmd",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "subonly",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        )
                    ],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "flaggroups-persistent-one-required-exclusive-fail",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "testcmd",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "a",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "b",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "c",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "d",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "e",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "f",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "g",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                    ],
                    ["one_required|a b", "one_required|e f", "mutually_exclusive|e f"],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "subcmd",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "subonly",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        )
                    ],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "flaggroups-persistent-one-required-fail",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "testcmd",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "a",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "b",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "c",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "d",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "e",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "f",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "g",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                    ],
                    ["one_required|a b", "one_required|e f", "mutually_exclusive|e f"],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "subcmd",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "subonly",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        )
                    ],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "flaggroups-persistent-required-fail",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "testcmd",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "a",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "b",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "c",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "d",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "e",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "f",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "g",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                    ],
                    [
                        "required_together|a e",
                        "required_together|e f",
                        "mutually_exclusive|f g",
                    ],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "subcmd",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "subonly",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        )
                    ],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "flaggroups-required-not-satisfied",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "testcmd",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "a",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "b",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "c",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "d",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "e",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "f",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "g",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                    ],
                    ["required_together|a b c"],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "subcmd",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "subonly",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        )
                    ],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "flaggroups-required-sorted-order",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "testcmd",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "a",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "b",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "c",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "d",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "e",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "f",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "g",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                    ],
                    [
                        "required_together|a d",
                        "required_together|a b",
                        "required_together|a c",
                    ],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "subcmd",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "subonly",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        )
                    ],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "flaggroups-subcmd-group-ignored-when-flag-missing",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "testcmd",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "a",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "b",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "c",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "d",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "e",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "f",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "g",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                    ],
                    ["required_together|a b"],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "subcmd",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "subonly",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        )
                    ],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "flaggroups-subcmd-inherited-one-required",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "testcmd",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "a",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "b",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "c",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "d",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "e",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "f",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "g",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                    ],
                    ["one_required|e f"],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "subcmd",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "subonly",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        )
                    ],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "flaggroups-subcmd-inherited-required",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "testcmd",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "a",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "b",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "c",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "d",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "e",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "f",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "g",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                    ],
                    ["required_together|e f"],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "subcmd",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "subonly",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        )
                    ],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "flaggroups-subcmd-own-exclusive",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "testcmd",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "a",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "b",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "c",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "d",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "e",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "f",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "g",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                    ],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "subcmd",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "subonly",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        )
                    ],
                    ["mutually_exclusive|e subonly"],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "flaggroups-subcmd-own-group",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "testcmd",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "a",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "b",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "c",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "d",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "e",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "f",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "g",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                    ],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "subcmd",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "subonly",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        )
                    ],
                    ["required_together|e subonly"],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "groups-wrong",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "root",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    ["g1"],
                    ["G1"],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "a",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "nope",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "groups-wrong-completion",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "root",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "nope",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "a",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "groups-wrong-help",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "root",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "nope",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "a",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "groups-wrong-nested",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "root",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "a",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    ["g1"],
                    ["G1"],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    1,
                    "b",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "g2",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "help-topics",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "root",
                    "Root",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "topic",
                    "A help topic",
                    "Topic long text.",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "group",
                    "Non-runnable parent",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    2,
                    "leaf",
                    "Leaf",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "cmd",
                    "Runnable",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "hooks",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "root",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    True,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "child",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    True,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    1,
                    "grandchild",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "fail",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    True,
                    "pre_run",
                    "pre-run failed",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "runfail",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    True,
                    "",
                    "",
                    "run failed",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "args",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    True,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("exact", 1, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "hooks-traverse",
            FxConfig(False, True, False, True),
            [
                FxNode(
                    -1,
                    "root",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    True,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "child",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    True,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    1,
                    "grandchild",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "fail",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    True,
                    "pre_run",
                    "pre-run failed",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "runfail",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    True,
                    "",
                    "",
                    "run failed",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "args",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    True,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("exact", 1, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "minimal",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "min",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "nested",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "root",
                    "Root command",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "verbose",
                            "v",
                            "bool",
                            "false",
                            "verbose output",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "config",
                            "c",
                            "string",
                            "",
                            "config `file`",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "bar",
                            "",
                            "bool",
                            "false",
                            "parent bar usage",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "local",
                            "l",
                            "string",
                            "",
                            "root-only local flag",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                    ],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "parent",
                    "Parent command",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "pflag",
                            "p",
                            "int",
                            "1",
                            "parent persistent",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "foo",
                            "",
                            "bool",
                            "false",
                            "parent foo usage",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                    ],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    1,
                    "child [file]",
                    "Child command",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "baz",
                            "",
                            "bool",
                            "false",
                            "child baz usage",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "foo",
                            "",
                            "bool",
                            "false",
                            "child foo usage",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "config",
                            "",
                            "string",
                            "child.yaml",
                            "shadows root config",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                    ],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "other",
                    "Other command",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    ["oth", "o"],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "noopt",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "root",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "color",
                            "c",
                            "string",
                            "auto",
                            "colour mode",
                            "always",
                            True,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "quiet",
                            "q",
                            "bool",
                            "false",
                            "quiet",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                    ],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "sub",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "always",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "onlyvalid-suggest",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "root",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("only_valid", 0, 0, []),
                    [],
                    [],
                    ["times", "start"],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "times",
                    "t",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "status",
                    "s",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "starts",
                    "s2",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "plugin",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "kubectl-plugin",
                    "",
                    "",
                    "",
                    "1.0.0",
                    "",
                    "kubectl plugin",
                    True,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("no_args", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "sub [arg]",
                    "Sub command",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "plugin-empty-display",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "root",
                    "",
                    "",
                    "",
                    "1.0.0",
                    "",
                    "",
                    True,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "prefix",
            FxConfig(True, True, False, False),
            [
                FxNode(
                    -1,
                    "root",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "aCmd",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "echo",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    ["say"],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "status",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "start",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "required",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "root",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "foo2",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            True,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "foo1",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            True,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "bar2",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            True,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "bar1",
                            "",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            True,
                            "",
                            [],
                            False,
                            False,
                        ),
                    ],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "child",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "raw",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    True,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "silence",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "root",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    True,
                    True,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "sub",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "boom",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "silence-usage",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "root",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "sub",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "boom",
                    False,
                    False,
                    True,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "quiet",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "boom",
                    False,
                    True,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "loud",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "boom",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "simple",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "simple",
                    "A simple command",
                    "A simple command.\n\nIt has a long description.",
                    "  simple --string1 x\n  simple -b=false",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "string1",
                            "",
                            "string",
                            "default-value",
                            "a string flag",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "string2",
                            "",
                            "string",
                            "",
                            "a string flag",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "string3",
                            "s",
                            "string",
                            "",
                            "a string flag",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "int1",
                            "",
                            "int",
                            "0",
                            "an int flag",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "int2",
                            "",
                            "int",
                            "10",
                            "an int flag",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "int3",
                            "i",
                            "int",
                            "10",
                            "an int flag",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "float1",
                            "",
                            "float64",
                            "0",
                            "a float flag",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "float3",
                            "f",
                            "float64",
                            "10",
                            "a float flag",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "bool1",
                            "",
                            "bool",
                            "false",
                            "a bool flag",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "bool2",
                            "",
                            "bool",
                            "true",
                            "a bool flag",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "bool3",
                            "b",
                            "bool",
                            "true",
                            "a bool flag",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "hidden",
                            "z",
                            "bool",
                            "true",
                            "a bool flag",
                            "",
                            False,
                            False,
                            True,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "dur",
                            "d",
                            "duration",
                            "1m30s",
                            "a duration flag",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "tags",
                            "t",
                            "stringSlice",
                            "a,b",
                            "a string slice flag",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "arr",
                            "",
                            "stringArray",
                            "",
                            "a string array flag",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "ints",
                            "",
                            "intSlice",
                            "1,2",
                            "an int slice flag",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "labels",
                            "",
                            "stringToString",
                            "",
                            "a map flag",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "verbose",
                            "v",
                            "count",
                            "0",
                            "a count flag",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "color",
                            "",
                            "string",
                            "auto",
                            "when to use `color`",
                            "always",
                            True,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                    ],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "man",
                    "Generates manpages",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    True,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("no_args", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "sorting",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "root",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "middle",
                    "m",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "Zeta",
                    "Z",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "alpha",
                    "a",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "beta",
                    "b",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "sorting-disabled",
            FxConfig(False, False, False, False),
            [
                FxNode(
                    -1,
                    "root",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "middle",
                    "m",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "Zeta",
                    "Z",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "alpha",
                    "a",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "beta",
                    "b",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "stripflags",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "c",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "persist",
                            "p",
                            "bool",
                            "false",
                            "",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "int",
                            "i",
                            "int",
                            "-1",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "str",
                            "s",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "bool",
                            "b",
                            "bool",
                            "false",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                    ],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "echo",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "bar",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "baz",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "blah",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "foo",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "suggest",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "root",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "times",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    ["counts"],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "suggest-disabled",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "root",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    True,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "times",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    ["counts"],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "suggest-distance",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "root",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    4,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "times",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "status",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "secret",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    True,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "old",
                    "",
                    "",
                    "",
                    "",
                    "gone",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "topic",
                    "a topic",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "suggest-duplicate",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "root",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "times",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    ["tiems", "TIEMS"],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "templates",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "root",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["WORKS {{.UseLine}}\n", "", ""],
                ),
                FxNode(
                    0,
                    "u",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "fail",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "USAGE {{.UseLine}}\n", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "traverse",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "root",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    True,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "str",
                            "s",
                            "string",
                            "",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "flag",
                            "f",
                            "bool",
                            "false",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                    ],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "child",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "int",
                            "i",
                            "int",
                            "0",
                            "",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        )
                    ],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    1,
                    "grand",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "unicode",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "héllo",
                    "Greeter",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "日本",
                    "日本語の説明",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "ab",
                    "ascii",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "ñandú",
                    "bird",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "über",
                    "topic",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "unknownflag",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "root",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "namespace",
                            "",
                            "string",
                            "",
                            "a string flag",
                            "",
                            False,
                            True,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        )
                    ],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "child",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "bar",
                            "",
                            "bool",
                            "false",
                            "a boolean flag",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        )
                    ],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "valid-args",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "root",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("only_valid", 0, 0, []),
                    [],
                    [],
                    ["pod\tA pod", "service\tA service", "node"],
                    ["po", "svc"],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "validators",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "root",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "noargs",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("no_args", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "noargs-valid",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("no_args", 0, 0, []),
                    [],
                    [],
                    ["one", "two", "three"],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "arbitrary",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("arbitrary", 0, 0, []),
                    [],
                    [],
                    ["one", "two", "three"],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "onlyvalid",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("only_valid", 0, 0, []),
                    [],
                    [],
                    ["one\tthe first", "two", "three"],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "onlyvalid-empty",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("only_valid", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "nodup",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("no_duplicates", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "min2",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("minimum_n", 2, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "min1",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("minimum_n", 1, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "max2",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("maximum_n", 2, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "exact2",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("exact", 2, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "exact1",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("exact", 1, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "range",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("range", 1, 2, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "exactvalid",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("exact_valid", 2, 0, []),
                    [],
                    [],
                    ["one", "two", "three"],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "matchall",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec(
                        "match_all",
                        0,
                        0,
                        ["range:2:3", "only_valid:0:0", "no_duplicates:0:0"],
                    ),
                    [],
                    [],
                    ["one", "two", "three"],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "legacy",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "legacy-parent",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    16,
                    "kid",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "version",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "root",
                    "",
                    "",
                    "",
                    "1.0.0",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "sub",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
                FxNode(
                    0,
                    "vsub",
                    "",
                    "",
                    "",
                    "2.0",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "version-empty-name",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "",
                    "",
                    "",
                    "",
                    "1.0.0",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "version-nonbool",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "root",
                    "",
                    "",
                    "",
                    "1.0.0",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "version",
                            "",
                            "string",
                            "",
                            "string version flag",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                        FxFlag(
                            "help",
                            "",
                            "string",
                            "",
                            "string help flag",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        ),
                    ],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "version-short-taken",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "root",
                    "",
                    "",
                    "",
                    "1.0.0",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "verbose",
                            "v",
                            "bool",
                            "false",
                            "verbose",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        )
                    ],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "version-template",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "root",
                    "",
                    "",
                    "",
                    "1.0.0",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    "",
                    [],
                    ["", "", "customized version: {{.Version}}"],
                ),
            ],
        )
    )
    out.append(
        Fixture(
            "version-user-flag",
            FxConfig(False, True, False, False),
            [
                FxNode(
                    -1,
                    "root",
                    "",
                    "",
                    "",
                    "1.0.0",
                    "",
                    "",
                    False,
                    "",
                    "",
                    "",
                    "",
                    "",
                    True,
                    False,
                    "",
                    "",
                    "",
                    False,
                    False,
                    False,
                    False,
                    False,
                    False,
                    0,
                    False,
                    FxArgsSpec("", 0, 0, []),
                    [],
                    [],
                    [],
                    [],
                    [],
                    [],
                    [
                        FxFlag(
                            "version",
                            "",
                            "bool",
                            "false",
                            "user version flag",
                            "",
                            False,
                            False,
                            False,
                            "",
                            "",
                            False,
                            "",
                            [],
                            False,
                            False,
                        )
                    ],
                    [],
                    "",
                    [],
                    ["", "", ""],
                ),
            ],
        )
    )
    return out^


def w512_exec_cases() -> List[ExecCase]:
    var out = List[ExecCase]()
    out.append(
        ExecCase(
            "exec/version-template/long.json",
            70,
            ["--version"],
            "customized version: 1.0.0",
            "",
            "",
            False,
            "",
            "root",
            True,
            [ChangedFlag("version", "bool", "true")],
            ["COB-184", "COB-186"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/version-template/short.json",
            70,
            ["-v"],
            "customized version: 1.0.0",
            "",
            "",
            False,
            "",
            "root",
            True,
            [ChangedFlag("version", "bool", "true")],
            ["COB-184", "COB-186"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/templates/child_help_inherits.json",
            60,
            ["u", "--help"],
            "WORKS root u [flags]\n",
            "",
            "",
            False,
            "",
            "root u",
            True,
            [ChangedFlag("help", "bool", "true")],
            ["COB-184"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/templates/help.json",
            60,
            ["--help"],
            "WORKS root [flags]\n",
            "",
            "",
            False,
            "",
            "root",
            True,
            [ChangedFlag("help", "bool", "true")],
            ["COB-184", "COB-186"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/templates/usage_on_error.json",
            60,
            ["u"],
            "run: root u args=[]\nUSAGE root u [flags]\n\n",
            "Error: fail\n",
            "fail",
            True,
            "",
            "root u",
            True,
            [],
            ["COB-184", "COB-186"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/onlyvalid-suggest/first_invalid.json",
            45,
            ["tmes"],
            (
                "Usage:\n  root [flags]\n  root [command]\n\nAvailable Commands:\n "
                " completion  Generate the autocompletion script for the specified"
                " shell\n  help        Help about any command\n  starts      s2\n "
                " status      s\n  times       t\n\nFlags:\n  -h, --help[=true|false]  "
                ' help for root\n\nUse "root [command] --help" for more information'
                " about a command.\n\n"
            ),
            (
                'Error: invalid argument "tmes" for "root"\n\nDid you mean'
                " this?\n\ttimes\n\n"
            ),
            'invalid argument "tmes" for "root"\n\nDid you mean this?\n\ttimes\n',
            True,
            "",
            "root",
            True,
            [],
            ["COB-133", "COB-224"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/validators/arbitrary.json",
            65,
            ["arbitrary", "x", "y"],
            'run: root arbitrary args=["x","y"]\n',
            "",
            "",
            False,
            "",
            "root arbitrary",
            True,
            [],
            ["COB-130"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/validators/child_help_ignores_args.json",
            65,
            ["noargs", "--help", "x"],
            (
                "Usage:\n  root noargs [flags]\n\nFlags:\n  -h, --help[=true|false]  "
                " help for noargs\n"
            ),
            "",
            "",
            False,
            "",
            "root noargs",
            True,
            [ChangedFlag("help", "bool", "true")],
            ["COB-085"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/validators/exact1_err.json",
            65,
            ["exact1", "a", "b"],
            (
                "Usage:\n  root exact1 [flags]\n\nFlags:\n  -h, --help[=true|false]  "
                " help for exact1\n\n"
            ),
            "Error: accepts 1 arg(s), received 2\n",
            "accepts 1 arg(s), received 2",
            True,
            "",
            "root exact1",
            True,
            [],
            ["COB-137"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/validators/exact2_err.json",
            65,
            ["exact2", "a"],
            (
                "Usage:\n  root exact2 [flags]\n\nFlags:\n  -h, --help[=true|false]  "
                " help for exact2\n\n"
            ),
            "Error: accepts 2 arg(s), received 1\n",
            "accepts 2 arg(s), received 1",
            True,
            "",
            "root exact2",
            True,
            [],
            ["COB-137"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/validators/exact2_ok.json",
            65,
            ["exact2", "a", "b"],
            'run: root exact2 args=["a","b"]\n',
            "",
            "",
            False,
            "",
            "root exact2",
            True,
            [],
            ["COB-137"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/validators/exactvalid_count_err.json",
            65,
            ["exactvalid", "one"],
            (
                "Usage:\n  root exactvalid [flags]\n\nFlags:\n  -h, --help[=true|false]"
                "   help for exactvalid\n\n"
            ),
            "Error: accepts 2 arg(s), received 1\n",
            "accepts 2 arg(s), received 1",
            True,
            "",
            "root exactvalid",
            True,
            [],
            ["COB-139"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/validators/exactvalid_invalid_err.json",
            65,
            ["exactvalid", "one", "four"],
            (
                "Usage:\n  root exactvalid [flags]\n\nFlags:\n  -h, --help[=true|false]"
                "   help for exactvalid\n\n"
            ),
            'Error: invalid argument "four" for "root exactvalid"\n',
            'invalid argument "four" for "root exactvalid"',
            True,
            "",
            "root exactvalid",
            True,
            [],
            ["COB-139"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/validators/exactvalid_ok.json",
            65,
            ["exactvalid", "one", "two"],
            'run: root exactvalid args=["one","two"]\n',
            "",
            "",
            False,
            "",
            "root exactvalid",
            True,
            [],
            ["COB-139"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/validators/legacy_child_accepts.json",
            65,
            ["legacy", "a", "b"],
            'run: root legacy args=["a","b"]\n',
            "",
            "",
            False,
            "",
            "root legacy",
            True,
            [],
            ["COB-131"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/validators/legacy_parent_accepts.json",
            65,
            ["legacy-parent", "nope"],
            'run: root legacy-parent args=["nope"]\n',
            "",
            "",
            False,
            "",
            "root legacy-parent",
            True,
            [],
            ["COB-131"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/validators/matchall_count.json",
            65,
            ["matchall", "one"],
            (
                "Usage:\n  root matchall [flags]\n\nFlags:\n  -h, --help[=true|false]  "
                " help for matchall\n\n"
            ),
            "Error: accepts between 2 and 3 arg(s), received 1\n",
            "accepts between 2 and 3 arg(s), received 1",
            True,
            "",
            "root matchall",
            True,
            [],
            ["COB-139"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/validators/matchall_dup.json",
            65,
            ["matchall", "one", "one"],
            (
                "Usage:\n  root matchall [flags]\n\nFlags:\n  -h, --help[=true|false]  "
                " help for matchall\n\n"
            ),
            'Error: duplicate argument "one" for "root matchall"\n',
            'duplicate argument "one" for "root matchall"',
            True,
            "",
            "root matchall",
            True,
            [],
            ["COB-139"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/validators/matchall_invalid.json",
            65,
            ["matchall", "one", "four"],
            (
                "Usage:\n  root matchall [flags]\n\nFlags:\n  -h, --help[=true|false]  "
                " help for matchall\n\n"
            ),
            'Error: invalid argument "four" for "root matchall"\n',
            'invalid argument "four" for "root matchall"',
            True,
            "",
            "root matchall",
            True,
            [],
            ["COB-139"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/validators/matchall_ok.json",
            65,
            ["matchall", "one", "two"],
            'run: root matchall args=["one","two"]\n',
            "",
            "",
            False,
            "",
            "root matchall",
            True,
            [],
            ["COB-139"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/validators/max2_err.json",
            65,
            ["max2", "a", "b", "c"],
            (
                "Usage:\n  root max2 [flags]\n\nFlags:\n  -h, --help[=true|false]  "
                " help for max2\n\n"
            ),
            "Error: accepts at most 2 arg(s), received 3\n",
            "accepts at most 2 arg(s), received 3",
            True,
            "",
            "root max2",
            True,
            [],
            ["COB-136"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/validators/max2_ok.json",
            65,
            ["max2", "a"],
            'run: root max2 args=["a"]\n',
            "",
            "",
            False,
            "",
            "root max2",
            True,
            [],
            ["COB-136"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/validators/min1_err0.json",
            65,
            ["min1"],
            (
                "Usage:\n  root min1 [flags]\n\nFlags:\n  -h, --help[=true|false]  "
                " help for min1\n\n"
            ),
            "Error: requires at least 1 arg(s), only received 0\n",
            "requires at least 1 arg(s), only received 0",
            True,
            "",
            "root min1",
            True,
            [],
            ["COB-135"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/validators/min2_err0.json",
            65,
            ["min2"],
            (
                "Usage:\n  root min2 [flags]\n\nFlags:\n  -h, --help[=true|false]  "
                " help for min2\n\n"
            ),
            "Error: requires at least 2 arg(s), only received 0\n",
            "requires at least 2 arg(s), only received 0",
            True,
            "",
            "root min2",
            True,
            [],
            ["COB-135"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/validators/min2_err1.json",
            65,
            ["min2", "a"],
            (
                "Usage:\n  root min2 [flags]\n\nFlags:\n  -h, --help[=true|false]  "
                " help for min2\n\n"
            ),
            "Error: requires at least 2 arg(s), only received 1\n",
            "requires at least 2 arg(s), only received 1",
            True,
            "",
            "root min2",
            True,
            [],
            ["COB-135"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/validators/min2_ok.json",
            65,
            ["min2", "a", "b", "c"],
            'run: root min2 args=["a","b","c"]\n',
            "",
            "",
            False,
            "",
            "root min2",
            True,
            [],
            ["COB-135"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/validators/noargs_err.json",
            65,
            ["noargs", "illegal"],
            (
                "Usage:\n  root noargs [flags]\n\nFlags:\n  -h, --help[=true|false]  "
                " help for noargs\n\n"
            ),
            'Error: unknown command "illegal" for "root noargs"\n',
            'unknown command "illegal" for "root noargs"',
            True,
            "",
            "root noargs",
            True,
            [],
            ["COB-132"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/validators/noargs_ok.json",
            65,
            ["noargs"],
            "run: root noargs args=[]\n",
            "",
            "",
            False,
            "",
            "root noargs",
            True,
            [],
            ["COB-132"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/validators/noargs_valid_err.json",
            65,
            ["noargs-valid", "one"],
            (
                "Usage:\n  root noargs-valid [flags]\n\nFlags:\n  -h,"
                " --help[=true|false]   help for noargs-valid\n\n"
            ),
            'Error: unknown command "one" for "root noargs-valid"\n',
            'unknown command "one" for "root noargs-valid"',
            True,
            "",
            "root noargs-valid",
            True,
            [],
            ["COB-132"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/validators/nodup_err.json",
            65,
            ["nodup", "a", "b", "a", "b"],
            (
                "Usage:\n  root nodup [flags]\n\nFlags:\n  -h, --help[=true|false]  "
                " help for nodup\n\n"
            ),
            'Error: duplicate argument "a" for "root nodup"\n',
            'duplicate argument "a" for "root nodup"',
            True,
            "",
            "root nodup",
            True,
            [],
            ["COB-134"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/validators/nodup_ok.json",
            65,
            ["nodup", "a", "b"],
            'run: root nodup args=["a","b"]\n',
            "",
            "",
            False,
            "",
            "root nodup",
            True,
            [],
            ["COB-134"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/validators/onlyvalid_desc_value_err.json",
            65,
            ["onlyvalid", "one\tthe first"],
            (
                "Usage:\n  root onlyvalid [flags]\n\nFlags:\n  -h, --help[=true|false] "
                "  help for onlyvalid\n\n"
            ),
            'Error: invalid argument "one\\tthe first" for "root onlyvalid"\n',
            'invalid argument "one\\tthe first" for "root onlyvalid"',
            True,
            "",
            "root onlyvalid",
            True,
            [],
            ["COB-003", "COB-133"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/validators/onlyvalid_empty_valid.json",
            65,
            ["onlyvalid-empty", "anything"],
            'run: root onlyvalid-empty args=["anything"]\n',
            "",
            "",
            False,
            "",
            "root onlyvalid-empty",
            True,
            [],
            ["COB-133"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/validators/onlyvalid_err.json",
            65,
            ["onlyvalid", "four"],
            (
                "Usage:\n  root onlyvalid [flags]\n\nFlags:\n  -h, --help[=true|false] "
                "  help for onlyvalid\n\n"
            ),
            'Error: invalid argument "four" for "root onlyvalid"\n',
            'invalid argument "four" for "root onlyvalid"',
            True,
            "",
            "root onlyvalid",
            True,
            [],
            ["COB-133"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/validators/onlyvalid_ok.json",
            65,
            ["onlyvalid", "one", "two"],
            'run: root onlyvalid args=["one","two"]\n',
            "",
            "",
            False,
            "",
            "root onlyvalid",
            True,
            [],
            ["COB-133"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/validators/range_err0.json",
            65,
            ["range"],
            (
                "Usage:\n  root range [flags]\n\nFlags:\n  -h, --help[=true|false]  "
                " help for range\n\n"
            ),
            "Error: accepts between 1 and 2 arg(s), received 0\n",
            "accepts between 1 and 2 arg(s), received 0",
            True,
            "",
            "root range",
            True,
            [],
            ["COB-138"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/validators/range_err3.json",
            65,
            ["range", "a", "b", "c"],
            (
                "Usage:\n  root range [flags]\n\nFlags:\n  -h, --help[=true|false]  "
                " help for range\n\n"
            ),
            "Error: accepts between 1 and 2 arg(s), received 3\n",
            "accepts between 1 and 2 arg(s), received 3",
            True,
            "",
            "root range",
            True,
            [],
            ["COB-138"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/validators/root_unknown.json",
            65,
            ["nope"],
            "",
            (
                'Error: unknown command "nope" for "root"\nRun \'root --help\' for'
                " usage.\n"
            ),
            'unknown command "nope" for "root"',
            True,
            "",
            "root",
            True,
            [],
            ["COB-131"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/flaggroups-all-set-ok/exec.json",
            14,
            ["--a=x", "--b=y"],
            "run: testcmd args=[]\n",
            "",
            "",
            False,
            "",
            "testcmd",
            True,
            [ChangedFlag("a", "string", "x"), ChangedFlag("b", "string", "y")],
            ["COB-152", "COB-153", "COB-154", "COB-155", "COB-156", "COB-157"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/flaggroups-conflicting-groups-unused/exec.json",
            15,
            [],
            "run: testcmd args=[]\n",
            "",
            "",
            False,
            "",
            "testcmd",
            True,
            [],
            ["COB-152", "COB-153", "COB-154", "COB-155", "COB-156", "COB-157"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/flaggroups-exclusive-not-satisfied/exec.json",
            16,
            ["--a=foo", "--b=foo"],
            (
                "Usage:\n  testcmd [flags]\n  testcmd [command]\n\nAvailable"
                " Commands:\n  completion  Generate the autocompletion script for the"
                " specified shell\n  help        Help about any command\n  subcmd     "
                " \n\nFlags:\n      --a string            \n      --b string           "
                " \n      --c string            \n      --d string            \n     "
                " --e string            \n      --f string            \n      --g"
                " string            \n  -h, --help[=true|false]   help for"
                ' testcmd\n\nUse "testcmd [command] --help" for more information about'
                " a command.\n\n"
            ),
            (
                "Error: if any flags in the group [a b c] are set none of the others"
                " can be; [a b] were all set\n"
            ),
            (
                "if any flags in the group [a b c] are set none of the others can be;"
                " [a b] were all set"
            ),
            True,
            "",
            "testcmd",
            True,
            [ChangedFlag("a", "string", "foo"), ChangedFlag("b", "string", "foo")],
            ["COB-152", "COB-153", "COB-154", "COB-155", "COB-156", "COB-157"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/flaggroups-exclusive-sorted-order/exec.json",
            17,
            ["--a=foo", "--b=foo", "--c=foo"],
            (
                "Usage:\n  testcmd [flags]\n  testcmd [command]\n\nAvailable"
                " Commands:\n  completion  Generate the autocompletion script for the"
                " specified shell\n  help        Help about any command\n  subcmd     "
                " \n\nFlags:\n      --a string            \n      --b string           "
                " \n      --c string            \n      --d string            \n     "
                " --e string            \n      --f string            \n      --g"
                " string            \n  -h, --help[=true|false]   help for"
                ' testcmd\n\nUse "testcmd [command] --help" for more information about'
                " a command.\n\n"
            ),
            (
                "Error: if any flags in the group [a b] are set none of the others can"
                " be; [a b] were all set\n"
            ),
            (
                "if any flags in the group [a b] are set none of the others can be; [a"
                " b] were all set"
            ),
            True,
            "",
            "testcmd",
            True,
            [
                ChangedFlag("a", "string", "foo"),
                ChangedFlag("b", "string", "foo"),
                ChangedFlag("c", "string", "foo"),
            ],
            ["COB-152", "COB-153", "COB-154", "COB-155", "COB-156", "COB-157"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/flaggroups-multiple-exclusive-first-error/exec.json",
            18,
            ["--a=foo", "--c=foo", "--d=foo"],
            (
                "Usage:\n  testcmd [flags]\n  testcmd [command]\n\nAvailable"
                " Commands:\n  completion  Generate the autocompletion script for the"
                " specified shell\n  help        Help about any command\n  subcmd     "
                " \n\nFlags:\n      --a string            \n      --b string           "
                " \n      --c string            \n      --d string            \n     "
                " --e string            \n      --f string            \n      --g"
                " string            \n  -h, --help[=true|false]   help for"
                ' testcmd\n\nUse "testcmd [command] --help" for more information about'
                " a command.\n\n"
            ),
            (
                "Error: if any flags in the group [a b c] are set none of the others"
                " can be; [a c] were all set\n"
            ),
            (
                "if any flags in the group [a b c] are set none of the others can be;"
                " [a c] were all set"
            ),
            True,
            "",
            "testcmd",
            True,
            [
                ChangedFlag("a", "string", "foo"),
                ChangedFlag("c", "string", "foo"),
                ChangedFlag("d", "string", "foo"),
            ],
            ["COB-152", "COB-153", "COB-154", "COB-155", "COB-156", "COB-157"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/flaggroups-multiple-one-required-first-error/exec.json",
            19,
            ["--c=foo", "--f=foo"],
            (
                "Usage:\n  testcmd [flags]\n  testcmd [command]\n\nAvailable"
                " Commands:\n  completion  Generate the autocompletion script for the"
                " specified shell\n  help        Help about any command\n  subcmd     "
                " \n\nFlags:\n      --a string            \n      --b string           "
                " \n      --c string            \n      --d string            \n     "
                " --e string            \n      --f string            \n      --g"
                " string            \n  -h, --help[=true|false]   help for"
                ' testcmd\n\nUse "testcmd [command] --help" for more information about'
                " a command.\n\n"
            ),
            "Error: at least one of the flags in the group [a b] is required\n",
            "at least one of the flags in the group [a b] is required",
            True,
            "",
            "testcmd",
            True,
            [ChangedFlag("c", "string", "foo"), ChangedFlag("f", "string", "foo")],
            ["COB-152", "COB-153", "COB-154", "COB-155", "COB-156", "COB-157"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/flaggroups-multiple-required-first-error/exec.json",
            20,
            ["--c=foo", "--d=foo"],
            (
                "Usage:\n  testcmd [flags]\n  testcmd [command]\n\nAvailable"
                " Commands:\n  completion  Generate the autocompletion script for the"
                " specified shell\n  help        Help about any command\n  subcmd     "
                " \n\nFlags:\n      --a string            \n      --b string           "
                " \n      --c string            \n      --d string            \n     "
                " --e string            \n      --f string            \n      --g"
                " string            \n  -h, --help[=true|false]   help for"
                ' testcmd\n\nUse "testcmd [command] --help" for more information about'
                " a command.\n\n"
            ),
            (
                "Error: if any flags in the group [a b c] are set they must all be set;"
                " missing [a b]\n"
            ),
            (
                "if any flags in the group [a b c] are set they must all be set;"
                " missing [a b]"
            ),
            True,
            "",
            "testcmd",
            True,
            [ChangedFlag("c", "string", "foo"), ChangedFlag("d", "string", "foo")],
            ["COB-152", "COB-153", "COB-154", "COB-155", "COB-156", "COB-157"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/flaggroups-no-flags/exec.json",
            21,
            [],
            "run: testcmd args=[]\n",
            "",
            "",
            False,
            "",
            "testcmd",
            True,
            [],
            ["COB-152", "COB-153", "COB-154", "COB-155", "COB-156", "COB-157"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/flaggroups-one-required-not-satisfied/exec.json",
            22,
            ["--c=foo"],
            (
                "Usage:\n  testcmd [flags]\n  testcmd [command]\n\nAvailable"
                " Commands:\n  completion  Generate the autocompletion script for the"
                " specified shell\n  help        Help about any command\n  subcmd     "
                " \n\nFlags:\n      --a string            \n      --b string           "
                " \n      --c string            \n      --d string            \n     "
                " --e string            \n      --f string            \n      --g"
                " string            \n  -h, --help[=true|false]   help for"
                ' testcmd\n\nUse "testcmd [command] --help" for more information about'
                " a command.\n\n"
            ),
            "Error: at least one of the flags in the group [a b] is required\n",
            "at least one of the flags in the group [a b] is required",
            True,
            "",
            "testcmd",
            True,
            [ChangedFlag("c", "string", "foo")],
            ["COB-152", "COB-153", "COB-154", "COB-155", "COB-156", "COB-157"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/flaggroups-one-required-sorted-order/exec.json",
            23,
            ["--c=foo"],
            (
                "Usage:\n  testcmd [flags]\n  testcmd [command]\n\nAvailable"
                " Commands:\n  completion  Generate the autocompletion script for the"
                " specified shell\n  help        Help about any command\n  subcmd     "
                " \n\nFlags:\n      --a string            \n      --b string           "
                " \n      --c string            \n      --d string            \n     "
                " --e string            \n      --f string            \n      --g"
                " string            \n  -h, --help[=true|false]   help for"
                ' testcmd\n\nUse "testcmd [command] --help" for more information about'
                " a command.\n\n"
            ),
            "Error: at least one of the flags in the group [a b] is required\n",
            "at least one of the flags in the group [a b] is required",
            True,
            "",
            "testcmd",
            True,
            [ChangedFlag("c", "string", "foo")],
            ["COB-152", "COB-153", "COB-154", "COB-155", "COB-156", "COB-157"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/flaggroups-persistent-exclusive-fail/exec.json",
            24,
            ["--a=foo", "--e=foo", "--f=foo", "--g=foo"],
            (
                "Usage:\n  testcmd [flags]\n  testcmd [command]\n\nAvailable"
                " Commands:\n  completion  Generate the autocompletion script for the"
                " specified shell\n  help        Help about any command\n  subcmd     "
                " \n\nFlags:\n      --a string            \n      --b string           "
                " \n      --c string            \n      --d string            \n     "
                " --e string            \n      --f string            \n      --g"
                " string            \n  -h, --help[=true|false]   help for"
                ' testcmd\n\nUse "testcmd [command] --help" for more information about'
                " a command.\n\n"
            ),
            (
                "Error: if any flags in the group [f g] are set none of the others can"
                " be; [f g] were all set\n"
            ),
            (
                "if any flags in the group [f g] are set none of the others can be; [f"
                " g] were all set"
            ),
            True,
            "",
            "testcmd",
            True,
            [
                ChangedFlag("a", "string", "foo"),
                ChangedFlag("e", "string", "foo"),
                ChangedFlag("f", "string", "foo"),
                ChangedFlag("g", "string", "foo"),
            ],
            ["COB-152", "COB-153", "COB-154", "COB-155", "COB-156", "COB-157"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/flaggroups-persistent-one-required-exclusive-fail/exec.json",
            25,
            ["--a=foo", "--e=foo", "--f=foo"],
            (
                "Usage:\n  testcmd [flags]\n  testcmd [command]\n\nAvailable"
                " Commands:\n  completion  Generate the autocompletion script for the"
                " specified shell\n  help        Help about any command\n  subcmd     "
                " \n\nFlags:\n      --a string            \n      --b string           "
                " \n      --c string            \n      --d string            \n     "
                " --e string            \n      --f string            \n      --g"
                " string            \n  -h, --help[=true|false]   help for"
                ' testcmd\n\nUse "testcmd [command] --help" for more information about'
                " a command.\n\n"
            ),
            (
                "Error: if any flags in the group [e f] are set none of the others can"
                " be; [e f] were all set\n"
            ),
            (
                "if any flags in the group [e f] are set none of the others can be; [e"
                " f] were all set"
            ),
            True,
            "",
            "testcmd",
            True,
            [
                ChangedFlag("a", "string", "foo"),
                ChangedFlag("e", "string", "foo"),
                ChangedFlag("f", "string", "foo"),
            ],
            ["COB-152", "COB-153", "COB-154", "COB-155", "COB-156", "COB-157"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/flaggroups-persistent-one-required-fail/exec.json",
            26,
            ["--e=foo"],
            (
                "Usage:\n  testcmd [flags]\n  testcmd [command]\n\nAvailable"
                " Commands:\n  completion  Generate the autocompletion script for the"
                " specified shell\n  help        Help about any command\n  subcmd     "
                " \n\nFlags:\n      --a string            \n      --b string           "
                " \n      --c string            \n      --d string            \n     "
                " --e string            \n      --f string            \n      --g"
                " string            \n  -h, --help[=true|false]   help for"
                ' testcmd\n\nUse "testcmd [command] --help" for more information about'
                " a command.\n\n"
            ),
            "Error: at least one of the flags in the group [a b] is required\n",
            "at least one of the flags in the group [a b] is required",
            True,
            "",
            "testcmd",
            True,
            [ChangedFlag("e", "string", "foo")],
            ["COB-152", "COB-153", "COB-154", "COB-155", "COB-156", "COB-157"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/flaggroups-persistent-required-fail/exec.json",
            27,
            ["--a=foo", "--f=foo", "--g=foo"],
            (
                "Usage:\n  testcmd [flags]\n  testcmd [command]\n\nAvailable"
                " Commands:\n  completion  Generate the autocompletion script for the"
                " specified shell\n  help        Help about any command\n  subcmd     "
                " \n\nFlags:\n      --a string            \n      --b string           "
                " \n      --c string            \n      --d string            \n     "
                " --e string            \n      --f string            \n      --g"
                " string            \n  -h, --help[=true|false]   help for"
                ' testcmd\n\nUse "testcmd [command] --help" for more information about'
                " a command.\n\n"
            ),
            (
                "Error: if any flags in the group [a e] are set they must all be set;"
                " missing [e]\n"
            ),
            "if any flags in the group [a e] are set they must all be set; missing [e]",
            True,
            "",
            "testcmd",
            True,
            [
                ChangedFlag("a", "string", "foo"),
                ChangedFlag("f", "string", "foo"),
                ChangedFlag("g", "string", "foo"),
            ],
            ["COB-152", "COB-153", "COB-154", "COB-155", "COB-156", "COB-157"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/flaggroups-required-not-satisfied/exec.json",
            28,
            ["--a=foo"],
            (
                "Usage:\n  testcmd [flags]\n  testcmd [command]\n\nAvailable"
                " Commands:\n  completion  Generate the autocompletion script for the"
                " specified shell\n  help        Help about any command\n  subcmd     "
                " \n\nFlags:\n      --a string            \n      --b string           "
                " \n      --c string            \n      --d string            \n     "
                " --e string            \n      --f string            \n      --g"
                " string            \n  -h, --help[=true|false]   help for"
                ' testcmd\n\nUse "testcmd [command] --help" for more information about'
                " a command.\n\n"
            ),
            (
                "Error: if any flags in the group [a b c] are set they must all be set;"
                " missing [b c]\n"
            ),
            (
                "if any flags in the group [a b c] are set they must all be set;"
                " missing [b c]"
            ),
            True,
            "",
            "testcmd",
            True,
            [ChangedFlag("a", "string", "foo")],
            ["COB-152", "COB-153", "COB-154", "COB-155", "COB-156", "COB-157"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/flaggroups-required-sorted-order/exec.json",
            29,
            ["--a=foo"],
            (
                "Usage:\n  testcmd [flags]\n  testcmd [command]\n\nAvailable"
                " Commands:\n  completion  Generate the autocompletion script for the"
                " specified shell\n  help        Help about any command\n  subcmd     "
                " \n\nFlags:\n      --a string            \n      --b string           "
                " \n      --c string            \n      --d string            \n     "
                " --e string            \n      --f string            \n      --g"
                " string            \n  -h, --help[=true|false]   help for"
                ' testcmd\n\nUse "testcmd [command] --help" for more information about'
                " a command.\n\n"
            ),
            (
                "Error: if any flags in the group [a b] are set they must all be set;"
                " missing [b]\n"
            ),
            "if any flags in the group [a b] are set they must all be set; missing [b]",
            True,
            "",
            "testcmd",
            True,
            [ChangedFlag("a", "string", "foo")],
            ["COB-152", "COB-153", "COB-154", "COB-155", "COB-156", "COB-157"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/flaggroups-subcmd-group-ignored-when-flag-missing/exec.json",
            30,
            ["subcmd", "--e=foo"],
            "run: testcmd subcmd args=[]\n",
            "",
            "",
            False,
            "",
            "testcmd subcmd",
            True,
            [ChangedFlag("e", "string", "foo")],
            ["COB-152", "COB-153", "COB-154", "COB-155", "COB-156", "COB-157"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/flaggroups-subcmd-inherited-one-required/exec.json",
            31,
            ["subcmd"],
            (
                "Usage:\n  testcmd subcmd [flags]\n\nFlags:\n  -h, --help[=true|false] "
                "  help for subcmd\n      --subonly string\n\nGlobal Flags:\n      --e"
                " string   \n      --f string   \n      --g string\n\n"
            ),
            "Error: at least one of the flags in the group [e f] is required\n",
            "at least one of the flags in the group [e f] is required",
            True,
            "",
            "testcmd subcmd",
            True,
            [],
            ["COB-152", "COB-153", "COB-154", "COB-155", "COB-156", "COB-157"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/flaggroups-subcmd-inherited-required/exec.json",
            32,
            ["subcmd", "--e=foo"],
            (
                "Usage:\n  testcmd subcmd [flags]\n\nFlags:\n  -h, --help[=true|false] "
                "  help for subcmd\n      --subonly string\n\nGlobal Flags:\n      --e"
                " string   \n      --f string   \n      --g string\n\n"
            ),
            (
                "Error: if any flags in the group [e f] are set they must all be set;"
                " missing [f]\n"
            ),
            "if any flags in the group [e f] are set they must all be set; missing [f]",
            True,
            "",
            "testcmd subcmd",
            True,
            [ChangedFlag("e", "string", "foo")],
            ["COB-152", "COB-153", "COB-154", "COB-155", "COB-156", "COB-157"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/flaggroups-subcmd-own-exclusive/exec.json",
            33,
            ["subcmd", "--e=foo", "--subonly=bar"],
            (
                "Usage:\n  testcmd subcmd [flags]\n\nFlags:\n  -h, --help[=true|false] "
                "  help for subcmd\n      --subonly string\n\nGlobal Flags:\n      --e"
                " string   \n      --f string   \n      --g string\n\n"
            ),
            (
                "Error: if any flags in the group [e subonly] are set none of the"
                " others can be; [e subonly] were all set\n"
            ),
            (
                "if any flags in the group [e subonly] are set none of the others can"
                " be; [e subonly] were all set"
            ),
            True,
            "",
            "testcmd subcmd",
            True,
            [
                ChangedFlag("e", "string", "foo"),
                ChangedFlag("subonly", "string", "bar"),
            ],
            ["COB-152", "COB-153", "COB-154", "COB-155", "COB-156", "COB-157"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/flaggroups-subcmd-own-group/exec.json",
            34,
            ["subcmd", "--e=foo"],
            (
                "Usage:\n  testcmd subcmd [flags]\n\nFlags:\n  -h, --help[=true|false] "
                "  help for subcmd\n      --subonly string\n\nGlobal Flags:\n      --e"
                " string   \n      --f string   \n      --g string\n\n"
            ),
            (
                "Error: if any flags in the group [e subonly] are set they must all be"
                " set; missing [subonly]\n"
            ),
            (
                "if any flags in the group [e subonly] are set they must all be set;"
                " missing [subonly]"
            ),
            True,
            "",
            "testcmd subcmd",
            True,
            [ChangedFlag("e", "string", "foo")],
            ["COB-152", "COB-153", "COB-154", "COB-155", "COB-156", "COB-157"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/simple/bad_bool.json",
            52,
            ["--bool1=maybe"],
            (
                "Usage:\n  simple [flags]\n  simple [command]\n\nExamples:\n  simple"
                " --string1 x\n  simple -b=false\n\nAvailable Commands:\n  completion "
                " Generate the autocompletion script for the specified shell\n  help   "
                "     Help about any command\n\nFlags:\n      --arr stringArray        "
                "  a string array flag\n      --bool1[=true|false]       a bool flag\n "
                "     --bool2[=true|false]       a bool flag (default true)\n  -b,"
                " --bool3[=true|false]       a bool flag (default true)\n      --color"
                ' color[="always"]   when to use color (default "auto")\n  -d, --dur'
                " duration             a duration flag (default 1m30s)\n      --float1"
                " float             a float flag\n  -f, --float3 float             a"
                " float flag (default 10)\n  -h, --help[=true|false]        help for"
                " simple\n      --int1 int                 an int flag\n      --int2"
                " int                 an int flag (default 10)\n  -i, --int3 int       "
                "          an int flag (default 10)\n      --ints ints               "
                " an int slice flag (default [1,2])\n      --labels stringToString    a"
                " map flag (default [])\n      --string1 string           a string flag"
                ' (default "default-value")\n      --string2 string           a string'
                " flag\n  -s, --string3 string           a string flag\n  -t, --tags"
                " strings             a string slice flag (default [a,b])\n  -v,"
                ' --verbose count            a count flag\n\nUse "simple [command]'
                ' --help" for more information about a command.\n\n'
            ),
            (
                'Error: invalid argument "maybe" for "--bool1" flag: must be true or'
                " false\n"
            ),
            'invalid argument "maybe" for "--bool1" flag: must be true or false',
            True,
            "",
            "simple",
            True,
            [],
            ["COB-047", "COB-206"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/simple/bad_int.json",
            52,
            ["--int1", "abc"],
            (
                "Usage:\n  simple [flags]\n  simple [command]\n\nExamples:\n  simple"
                " --string1 x\n  simple -b=false\n\nAvailable Commands:\n  completion "
                " Generate the autocompletion script for the specified shell\n  help   "
                "     Help about any command\n\nFlags:\n      --arr stringArray        "
                "  a string array flag\n      --bool1[=true|false]       a bool flag\n "
                "     --bool2[=true|false]       a bool flag (default true)\n  -b,"
                " --bool3[=true|false]       a bool flag (default true)\n      --color"
                ' color[="always"]   when to use color (default "auto")\n  -d, --dur'
                " duration             a duration flag (default 1m30s)\n      --float1"
                " float             a float flag\n  -f, --float3 float             a"
                " float flag (default 10)\n  -h, --help[=true|false]        help for"
                " simple\n      --int1 int                 an int flag\n      --int2"
                " int                 an int flag (default 10)\n  -i, --int3 int       "
                "          an int flag (default 10)\n      --ints ints               "
                " an int slice flag (default [1,2])\n      --labels stringToString    a"
                " map flag (default [])\n      --string1 string           a string flag"
                ' (default "default-value")\n      --string2 string           a string'
                " flag\n  -s, --string3 string           a string flag\n  -t, --tags"
                " strings             a string slice flag (default [a,b])\n  -v,"
                ' --verbose count            a count flag\n\nUse "simple [command]'
                ' --help" for more information about a command.\n\n'
            ),
            'Error: invalid argument "abc" for "--int1" flag: must be an integer\n',
            'invalid argument "abc" for "--int1" flag: must be an integer',
            True,
            "",
            "simple",
            True,
            [],
            ["COB-047", "COB-206"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/simple/completion_bash_help.json",
            52,
            ["completion", "bash", "--help"],
            (
                "Generate the autocompletion script for the bash shell.\n\nThis script"
                " depends on the 'bash-completion' package.\nIf it is not installed"
                " already, you can install it via your OS's package manager.\n\nTo load"
                " completions in your current shell session:\n\n\tsource <(simple"
                " completion bash)\n\nTo load completions for every new session,"
                " execute once:\n\n#### Linux:\n\n\tsimple completion bash >"
                " /etc/bash_completion.d/simple\n\n#### macOS:\n\n\tsimple completion"
                " bash > $(brew --prefix)/etc/bash_completion.d/simple\n\nYou will need"
                " to start a new shell for this setup to take effect.\n\nUsage:\n "
                " simple completion bash\n\nFlags:\n  -h, --help[=true|false]          "
                "    help for bash\n      --no-descriptions[=true|false]   disable"
                " completion descriptions\n"
            ),
            "",
            "",
            False,
            "",
            "simple completion bash",
            True,
            [ChangedFlag("help", "bool", "true")],
            ["COB-263"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/simple/completion_extra_arg.json",
            52,
            ["completion", "bash", "extra"],
            (
                "Usage:\n  simple completion bash\n\nFlags:\n  -h, --help[=true|false] "
                "             help for bash\n      --no-descriptions[=true|false]  "
                " disable completion descriptions\n\n"
            ),
            'Error: unknown command "extra" for "simple completion bash"\n',
            'unknown command "extra" for "simple completion bash"',
            True,
            "",
            "simple completion bash",
            True,
            [],
            ["COB-262"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/simple/completion_fish_help.json",
            52,
            ["completion", "fish", "--help"],
            (
                "Generate the autocompletion script for the fish shell.\n\nTo load"
                " completions in your current shell session:\n\n\tsimple completion"
                " fish | source\n\nTo load completions for every new session, execute"
                " once:\n\n\tsimple completion fish >"
                " ~/.config/fish/completions/simple.fish\n\nYou will need to start a"
                " new shell for this setup to take effect.\n\nUsage:\n  simple"
                " completion fish [flags]\n\nFlags:\n  -h, --help[=true|false]         "
                "     help for fish\n      --no-descriptions[=true|false]   disable"
                " completion descriptions\n"
            ),
            "",
            "",
            False,
            "",
            "simple completion fish",
            True,
            [ChangedFlag("help", "bool", "true")],
            ["COB-263"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/simple/completion_help.json",
            52,
            ["completion", "--help"],
            (
                "Generate the autocompletion script for simple for the specified"
                " shell.\nSee each sub-command's help for details on how to use the"
                " generated script.\n\nUsage:\n  simple completion"
                " [command]\n\nAvailable Commands:\n  bash        Generate the"
                " autocompletion script for bash\n  fish        Generate the"
                " autocompletion script for fish\n  powershell  Generate the"
                " autocompletion script for powershell\n  zsh         Generate the"
                " autocompletion script for zsh\n\nFlags:\n  -h, --help[=true|false]  "
                ' help for completion\n\nUse "simple completion [command] --help" for'
                " more information about a command.\n"
            ),
            "",
            "",
            False,
            "",
            "simple completion",
            True,
            [ChangedFlag("help", "bool", "true")],
            ["COB-262", "COB-263"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/simple/completion_noargs.json",
            52,
            ["completion"],
            (
                "Generate the autocompletion script for simple for the specified"
                " shell.\nSee each sub-command's help for details on how to use the"
                " generated script.\n\nUsage:\n  simple completion"
                " [command]\n\nAvailable Commands:\n  bash        Generate the"
                " autocompletion script for bash\n  fish        Generate the"
                " autocompletion script for fish\n  powershell  Generate the"
                " autocompletion script for powershell\n  zsh         Generate the"
                " autocompletion script for zsh\n\nFlags:\n  -h, --help[=true|false]  "
                ' help for completion\n\nUse "simple completion [command] --help" for'
                " more information about a command.\n"
            ),
            "",
            "",
            False,
            "",
            "simple completion",
            True,
            [],
            ["COB-262"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/simple/completion_powershell_help.json",
            52,
            ["completion", "powershell", "--help"],
            (
                "Generate the autocompletion script for powershell.\n\nTo load"
                " completions in your current shell session:\n\n\tsimple completion"
                " powershell | Out-String | Invoke-Expression\n\nTo load completions"
                " for every new session, add the output of the above command\nto your"
                " powershell profile.\n\nUsage:\n  simple completion powershell"
                " [flags]\n\nFlags:\n  -h, --help[=true|false]              help for"
                " powershell\n      --no-descriptions[=true|false]   disable completion"
                " descriptions\n"
            ),
            "",
            "",
            False,
            "",
            "simple completion powershell",
            True,
            [ChangedFlag("help", "bool", "true")],
            ["COB-263"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/simple/completion_zsh_help.json",
            52,
            ["completion", "zsh", "--help"],
            (
                "Generate the autocompletion script for the zsh shell.\n\nIf shell"
                " completion is not already enabled in your environment you will"
                " need\nto enable it.  You can execute the following once:\n\n\techo"
                ' "autoload -U compinit; compinit" >> ~/.zshrc\n\nTo load completions'
                " in your current shell session:\n\n\tsource <(simple completion"
                " zsh)\n\nTo load completions for every new session, execute"
                " once:\n\n#### Linux:\n\n\tsimple completion zsh >"
                ' "${fpath[1]}/_simple"\n\n#### macOS:\n\n\tsimple completion zsh >'
                " $(brew --prefix)/share/zsh/site-functions/_simple\n\nYou will need to"
                " start a new shell for this setup to take effect.\n\nUsage:\n  simple"
                " completion zsh [flags]\n\nFlags:\n  -h, --help[=true|false]          "
                "    help for zsh\n      --no-descriptions[=true|false]   disable"
                " completion descriptions\n"
            ),
            "",
            "",
            False,
            "",
            "simple completion zsh",
            True,
            [ChangedFlag("help", "bool", "true")],
            ["COB-263"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/simple/double_dash.json",
            52,
            ["--", "--bool1", "x"],
            'run: simple args=["--bool1","x"]\n',
            "",
            "",
            False,
            "",
            "simple",
            True,
            [],
            ["COB-087", "COB-115"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/simple/empty_arg.json",
            52,
            [""],
            'run: simple args=[""]\n',
            "",
            "",
            False,
            "",
            "simple",
            True,
            [],
            ["COB-068"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/simple/flags_all.json",
            52,
            [
                "--string1=x",
                "-s",
                "y",
                "--int1",
                "3",
                "-i5",
                "--float1=1.5",
                "-f",
                "2",
                "--bool1",
                "-b=false",
                "-d",
                "2s",
                "-t",
                "x,y",
                "--tags=z",
                "--arr",
                "a,b",
                "--arr",
                "c",
                "--ints=3,4",
                "--labels",
                "k=v",
                "-vvv",
                "pos1",
                "pos2",
            ],
            "",
            (
                'Error: unknown command "pos1" for "simple"\nRun \'simple --help\' for'
                " usage.\n"
            ),
            'unknown command "pos1" for "simple"',
            True,
            "",
            "simple",
            True,
            [],
            ["COB-065", "COB-087"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/simple/help_cmd.json",
            52,
            ["help"],
            (
                "A simple command.\n\nIt has a long description.\n\nUsage:\n  simple"
                " [flags]\n  simple [command]\n\nExamples:\n  simple --string1 x\n "
                " simple -b=false\n\nAvailable Commands:\n  completion  Generate the"
                " autocompletion script for the specified shell\n  help        Help"
                " about any command\n\nFlags:\n      --arr stringArray          a"
                " string array flag\n      --bool1[=true|false]       a bool flag\n    "
                "  --bool2[=true|false]       a bool flag (default true)\n  -b,"
                " --bool3[=true|false]       a bool flag (default true)\n      --color"
                ' color[="always"]   when to use color (default "auto")\n  -d, --dur'
                " duration             a duration flag (default 1m30s)\n      --float1"
                " float             a float flag\n  -f, --float3 float             a"
                " float flag (default 10)\n  -h, --help[=true|false]        help for"
                " simple\n      --int1 int                 an int flag\n      --int2"
                " int                 an int flag (default 10)\n  -i, --int3 int       "
                "          an int flag (default 10)\n      --ints ints               "
                " an int slice flag (default [1,2])\n      --labels stringToString    a"
                " map flag (default [])\n      --string1 string           a string flag"
                ' (default "default-value")\n      --string2 string           a string'
                " flag\n  -s, --string3 string           a string flag\n  -t, --tags"
                " strings             a string slice flag (default [a,b])\n  -v,"
                ' --verbose count            a count flag\n\nUse "simple [command]'
                ' --help" for more information about a command.\n'
            ),
            "",
            "",
            False,
            "",
            "simple help",
            True,
            [],
            ["COB-247", "COB-252"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/simple/help_flag.json",
            52,
            ["--help"],
            (
                "A simple command.\n\nIt has a long description.\n\nUsage:\n  simple"
                " [flags]\n  simple [command]\n\nExamples:\n  simple --string1 x\n "
                " simple -b=false\n\nAvailable Commands:\n  completion  Generate the"
                " autocompletion script for the specified shell\n  help        Help"
                " about any command\n\nFlags:\n      --arr stringArray          a"
                " string array flag\n      --bool1[=true|false]       a bool flag\n    "
                "  --bool2[=true|false]       a bool flag (default true)\n  -b,"
                " --bool3[=true|false]       a bool flag (default true)\n      --color"
                ' color[="always"]   when to use color (default "auto")\n  -d, --dur'
                " duration             a duration flag (default 1m30s)\n      --float1"
                " float             a float flag\n  -f, --float3 float             a"
                " float flag (default 10)\n  -h, --help[=true|false]        help for"
                " simple\n      --int1 int                 an int flag\n      --int2"
                " int                 an int flag (default 10)\n  -i, --int3 int       "
                "          an int flag (default 10)\n      --ints ints               "
                " an int slice flag (default [1,2])\n      --labels stringToString    a"
                " map flag (default [])\n      --string1 string           a string flag"
                ' (default "default-value")\n      --string2 string           a string'
                " flag\n  -s, --string3 string           a string flag\n  -t, --tags"
                " strings             a string slice flag (default [a,b])\n  -v,"
                ' --verbose count            a count flag\n\nUse "simple [command]'
                ' --help" for more information about a command.\n'
            ),
            "",
            "",
            False,
            "",
            "simple",
            True,
            [ChangedFlag("help", "bool", "true")],
            ["COB-083", "COB-173", "COB-174"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/simple/help_short.json",
            52,
            ["-h"],
            (
                "A simple command.\n\nIt has a long description.\n\nUsage:\n  simple"
                " [flags]\n  simple [command]\n\nExamples:\n  simple --string1 x\n "
                " simple -b=false\n\nAvailable Commands:\n  completion  Generate the"
                " autocompletion script for the specified shell\n  help        Help"
                " about any command\n\nFlags:\n      --arr stringArray          a"
                " string array flag\n      --bool1[=true|false]       a bool flag\n    "
                "  --bool2[=true|false]       a bool flag (default true)\n  -b,"
                " --bool3[=true|false]       a bool flag (default true)\n      --color"
                ' color[="always"]   when to use color (default "auto")\n  -d, --dur'
                " duration             a duration flag (default 1m30s)\n      --float1"
                " float             a float flag\n  -f, --float3 float             a"
                " float flag (default 10)\n  -h, --help[=true|false]        help for"
                " simple\n      --int1 int                 an int flag\n      --int2"
                " int                 an int flag (default 10)\n  -i, --int3 int       "
                "          an int flag (default 10)\n      --ints ints               "
                " an int slice flag (default [1,2])\n      --labels stringToString    a"
                " map flag (default [])\n      --string1 string           a string flag"
                ' (default "default-value")\n      --string2 string           a string'
                " flag\n  -s, --string3 string           a string flag\n  -t, --tags"
                " strings             a string slice flag (default [a,b])\n  -v,"
                ' --verbose count            a count flag\n\nUse "simple [command]'
                ' --help" for more information about a command.\n'
            ),
            "",
            "",
            False,
            "",
            "simple",
            True,
            [ChangedFlag("help", "bool", "true")],
            ["COB-083"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/simple/help_unknown_topic.json",
            52,
            ["help", "nope"],
            (
                "Unknown help topic [`nope`]\nUsage:\n  simple [flags]\n  simple"
                " [command]\n\nExamples:\n  simple --string1 x\n  simple"
                " -b=false\n\nAvailable Commands:\n  completion  Generate the"
                " autocompletion script for the specified shell\n  help        Help"
                " about any command\n\nFlags:\n      --arr stringArray          a"
                " string array flag\n      --bool1[=true|false]       a bool flag\n    "
                "  --bool2[=true|false]       a bool flag (default true)\n  -b,"
                " --bool3[=true|false]       a bool flag (default true)\n      --color"
                ' color[="always"]   when to use color (default "auto")\n  -d, --dur'
                " duration             a duration flag (default 1m30s)\n      --float1"
                " float             a float flag\n  -f, --float3 float             a"
                " float flag (default 10)\n      --int1 int                 an int"
                " flag\n      --int2 int                 an int flag (default 10)\n "
                " -i, --int3 int                 an int flag (default 10)\n      --ints"
                " ints                an int slice flag (default [1,2])\n      --labels"
                " stringToString    a map flag (default [])\n      --string1 string    "
                '       a string flag (default "default-value")\n      --string2 string'
                "           a string flag\n  -s, --string3 string           a string"
                " flag\n  -t, --tags strings             a string slice flag (default"
                ' [a,b])\n  -v, --verbose count            a count flag\n\nUse "simple'
                ' [command] --help" for more information about a command.\n'
            ),
            "",
            "",
            False,
            "",
            "simple help",
            True,
            [],
            ["COB-247"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/simple/help_unknown_topic_backquote.json",
            52,
            ["help", "a`b", "c d"],
            (
                'Unknown help topic ["a`b" `c d`]\nUsage:\n  simple [flags]\n  simple'
                " [command]\n\nExamples:\n  simple --string1 x\n  simple"
                " -b=false\n\nAvailable Commands:\n  completion  Generate the"
                " autocompletion script for the specified shell\n  help        Help"
                " about any command\n\nFlags:\n      --arr stringArray          a"
                " string array flag\n      --bool1[=true|false]       a bool flag\n    "
                "  --bool2[=true|false]       a bool flag (default true)\n  -b,"
                " --bool3[=true|false]       a bool flag (default true)\n      --color"
                ' color[="always"]   when to use color (default "auto")\n  -d, --dur'
                " duration             a duration flag (default 1m30s)\n      --float1"
                " float             a float flag\n  -f, --float3 float             a"
                " float flag (default 10)\n      --int1 int                 an int"
                " flag\n      --int2 int                 an int flag (default 10)\n "
                " -i, --int3 int                 an int flag (default 10)\n      --ints"
                " ints                an int slice flag (default [1,2])\n      --labels"
                " stringToString    a map flag (default [])\n      --string1 string    "
                '       a string flag (default "default-value")\n      --string2 string'
                "           a string flag\n  -s, --string3 string           a string"
                " flag\n  -t, --tags strings             a string slice flag (default"
                ' [a,b])\n  -v, --verbose count            a count flag\n\nUse "simple'
                ' [command] --help" for more information about a command.\n'
            ),
            "",
            "",
            False,
            "",
            "simple help",
            True,
            [],
            ["COB-247"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/simple/man_extra_arg.json",
            52,
            ["man", "x"],
            (
                "Usage:\n  simple man [flags]\n\nFlags:\n  -h, --help[=true|false]  "
                " help for man\n\n"
            ),
            'Error: unknown command "x" for "simple man"\n',
            'unknown command "x" for "simple man"',
            True,
            "",
            "simple man",
            True,
            [],
            ["COB-132"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/simple/man_hidden_runs.json",
            52,
            ["man"],
            "run: simple man args=[]\n",
            "",
            "",
            False,
            "",
            "simple man",
            True,
            [],
            ["COB-028"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/simple/missing_value.json",
            52,
            ["--string1"],
            (
                "Usage:\n  simple [flags]\n  simple [command]\n\nExamples:\n  simple"
                " --string1 x\n  simple -b=false\n\nAvailable Commands:\n  completion "
                " Generate the autocompletion script for the specified shell\n  help   "
                "     Help about any command\n\nFlags:\n      --arr stringArray        "
                "  a string array flag\n      --bool1[=true|false]       a bool flag\n "
                "     --bool2[=true|false]       a bool flag (default true)\n  -b,"
                " --bool3[=true|false]       a bool flag (default true)\n      --color"
                ' color[="always"]   when to use color (default "auto")\n  -d, --dur'
                " duration             a duration flag (default 1m30s)\n      --float1"
                " float             a float flag\n  -f, --float3 float             a"
                " float flag (default 10)\n  -h, --help[=true|false]        help for"
                " simple\n      --int1 int                 an int flag\n      --int2"
                " int                 an int flag (default 10)\n  -i, --int3 int       "
                "          an int flag (default 10)\n      --ints ints               "
                " an int slice flag (default [1,2])\n      --labels stringToString    a"
                " map flag (default [])\n      --string1 string           a string flag"
                ' (default "default-value")\n      --string2 string           a string'
                " flag\n  -s, --string3 string           a string flag\n  -t, --tags"
                " strings             a string slice flag (default [a,b])\n  -v,"
                ' --verbose count            a count flag\n\nUse "simple [command]'
                ' --help" for more information about a command.\n\n'
            ),
            "Error: flag needs an argument: --string1\n",
            "flag needs an argument: --string1",
            True,
            "",
            "simple",
            True,
            [],
            ["COB-047", "COB-206"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/simple/no_args.json",
            52,
            [],
            "run: simple args=[]\n",
            "",
            "",
            False,
            "",
            "simple",
            True,
            [],
            ["COB-045", "COB-087"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/simple/noopt_color_alone.json",
            52,
            ["--color"],
            "run: simple args=[]\n",
            "",
            "",
            False,
            "",
            "simple",
            True,
            [ChangedFlag("color", "string", "always")],
            ["COB-087"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/simple/noopt_color_space.json",
            52,
            ["--color", "never"],
            "",
            (
                'Error: unknown command "never" for "simple"\nRun \'simple --help\' for'
                " usage.\n"
            ),
            'unknown command "never" for "simple"',
            True,
            "",
            "simple",
            True,
            [],
            ["COB-087"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/simple/noopt_color_value.json",
            52,
            ["--color=never", "file"],
            "",
            (
                'Error: unknown command "file" for "simple"\nRun \'simple --help\' for'
                " usage.\n"
            ),
            'unknown command "file" for "simple"',
            True,
            "",
            "simple",
            True,
            [],
            ["COB-087"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/simple/repeat_help.json",
            52,
            ["--help"],
            (
                "A simple command.\n\nIt has a long description.\n\nUsage:\n  simple"
                " [flags]\n  simple [command]\n\nExamples:\n  simple --string1 x\n "
                " simple -b=false\n\nAvailable Commands:\n  completion  Generate the"
                " autocompletion script for the specified shell\n  help        Help"
                " about any command\n\nFlags:\n      --arr stringArray          a"
                " string array flag\n      --bool1[=true|false]       a bool flag\n    "
                "  --bool2[=true|false]       a bool flag (default true)\n  -b,"
                " --bool3[=true|false]       a bool flag (default true)\n      --color"
                ' color[="always"]   when to use color (default "auto")\n  -d, --dur'
                " duration             a duration flag (default 1m30s)\n      --float1"
                " float             a float flag\n  -f, --float3 float             a"
                " float flag (default 10)\n  -h, --help[=true|false]        help for"
                " simple\n      --int1 int                 an int flag\n      --int2"
                " int                 an int flag (default 10)\n  -i, --int3 int       "
                "          an int flag (default 10)\n      --ints ints               "
                " an int slice flag (default [1,2])\n      --labels stringToString    a"
                " map flag (default [])\n      --string1 string           a string flag"
                ' (default "default-value")\n      --string2 string           a string'
                " flag\n  -s, --string3 string           a string flag\n  -t, --tags"
                " strings             a string slice flag (default [a,b])\n  -v,"
                ' --verbose count            a count flag\n\nUse "simple [command]'
                ' --help" for more information about a command.\n'
            ),
            "",
            "",
            False,
            "",
            "simple",
            True,
            [ChangedFlag("help", "bool", "true")],
            ["COB-049"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/simple/unknown_flag.json",
            52,
            ["--nope"],
            (
                "Usage:\n  simple [flags]\n  simple [command]\n\nExamples:\n  simple"
                " --string1 x\n  simple -b=false\n\nAvailable Commands:\n  completion "
                " Generate the autocompletion script for the specified shell\n  help   "
                "     Help about any command\n\nFlags:\n      --arr stringArray        "
                "  a string array flag\n      --bool1[=true|false]       a bool flag\n "
                "     --bool2[=true|false]       a bool flag (default true)\n  -b,"
                " --bool3[=true|false]       a bool flag (default true)\n      --color"
                ' color[="always"]   when to use color (default "auto")\n  -d, --dur'
                " duration             a duration flag (default 1m30s)\n      --float1"
                " float             a float flag\n  -f, --float3 float             a"
                " float flag (default 10)\n  -h, --help[=true|false]        help for"
                " simple\n      --int1 int                 an int flag\n      --int2"
                " int                 an int flag (default 10)\n  -i, --int3 int       "
                "          an int flag (default 10)\n      --ints ints               "
                " an int slice flag (default [1,2])\n      --labels stringToString    a"
                " map flag (default [])\n      --string1 string           a string flag"
                ' (default "default-value")\n      --string2 string           a string'
                " flag\n  -s, --string3 string           a string flag\n  -t, --tags"
                " strings             a string slice flag (default [a,b])\n  -v,"
                ' --verbose count            a count flag\n\nUse "simple [command]'
                ' --help" for more information about a command.\n\n'
            ),
            "Error: unknown flag: --nope\n",
            "unknown flag: --nope",
            True,
            "",
            "simple",
            True,
            [],
            ["COB-047", "COB-206"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/simple/unknown_shorthand.json",
            52,
            ["-x"],
            (
                "Usage:\n  simple [flags]\n  simple [command]\n\nExamples:\n  simple"
                " --string1 x\n  simple -b=false\n\nAvailable Commands:\n  completion "
                " Generate the autocompletion script for the specified shell\n  help   "
                "     Help about any command\n\nFlags:\n      --arr stringArray        "
                "  a string array flag\n      --bool1[=true|false]       a bool flag\n "
                "     --bool2[=true|false]       a bool flag (default true)\n  -b,"
                " --bool3[=true|false]       a bool flag (default true)\n      --color"
                ' color[="always"]   when to use color (default "auto")\n  -d, --dur'
                " duration             a duration flag (default 1m30s)\n      --float1"
                " float             a float flag\n  -f, --float3 float             a"
                " float flag (default 10)\n  -h, --help[=true|false]        help for"
                " simple\n      --int1 int                 an int flag\n      --int2"
                " int                 an int flag (default 10)\n  -i, --int3 int       "
                "          an int flag (default 10)\n      --ints ints               "
                " an int slice flag (default [1,2])\n      --labels stringToString    a"
                " map flag (default [])\n      --string1 string           a string flag"
                ' (default "default-value")\n      --string2 string           a string'
                " flag\n  -s, --string3 string           a string flag\n  -t, --tags"
                " strings             a string slice flag (default [a,b])\n  -v,"
                ' --verbose count            a count flag\n\nUse "simple [command]'
                ' --help" for more information about a command.\n\n'
            ),
            "Error: unknown shorthand flag: 'x' in -x\n",
            "unknown shorthand flag: 'x' in -x",
            True,
            "",
            "simple",
            True,
            [],
            ["COB-047", "COB-206"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/simple/version_no_version.json",
            52,
            ["--version"],
            (
                "Usage:\n  simple [flags]\n  simple [command]\n\nExamples:\n  simple"
                " --string1 x\n  simple -b=false\n\nAvailable Commands:\n  completion "
                " Generate the autocompletion script for the specified shell\n  help   "
                "     Help about any command\n\nFlags:\n      --arr stringArray        "
                "  a string array flag\n      --bool1[=true|false]       a bool flag\n "
                "     --bool2[=true|false]       a bool flag (default true)\n  -b,"
                " --bool3[=true|false]       a bool flag (default true)\n      --color"
                ' color[="always"]   when to use color (default "auto")\n  -d, --dur'
                " duration             a duration flag (default 1m30s)\n      --float1"
                " float             a float flag\n  -f, --float3 float             a"
                " float flag (default 10)\n  -h, --help[=true|false]        help for"
                " simple\n      --int1 int                 an int flag\n      --int2"
                " int                 an int flag (default 10)\n  -i, --int3 int       "
                "          an int flag (default 10)\n      --ints ints               "
                " an int slice flag (default [1,2])\n      --labels stringToString    a"
                " map flag (default [])\n      --string1 string           a string flag"
                ' (default "default-value")\n      --string2 string           a string'
                " flag\n  -s, --string3 string           a string flag\n  -t, --tags"
                " strings             a string slice flag (default [a,b])\n  -v,"
                ' --verbose count            a count flag\n\nUse "simple [command]'
                ' --help" for more information about a command.\n\n'
            ),
            "Error: unknown flag: --version\n",
            "unknown flag: --version",
            True,
            "",
            "simple",
            True,
            [],
            ["COB-111"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/allowlist/child_unknown_ok.json",
            0,
            ["child", "--unknown", "x"],
            "run: root child args=[]\n",
            "",
            "",
            False,
            "",
            "root child",
            True,
            [],
            ["COB-005", "COB-006"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/allowlist/root_unknown_err.json",
            0,
            ["--unknown"],
            (
                "Usage:\n  root [flags]\n  root [command]\n\nAvailable Commands:\n "
                " child       \n  completion  Generate the autocompletion script for"
                " the specified shell\n  help        Help about any command\n  sibling "
                '    \n\nFlags:\n  -h, --help[=true|false]   help for root\n\nUse "root'
                ' [command] --help" for more information about a command.\n\n'
            ),
            "Error: unknown flag: --unknown\n",
            "unknown flag: --unknown",
            True,
            "",
            "root",
            True,
            [],
            ["COB-006"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/allowlist/sibling_unknown_err.json",
            0,
            ["sibling", "--unknown"],
            (
                "Usage:\n  root sibling [flags]\n\nFlags:\n  -h, --help[=true|false]  "
                " help for sibling\n\n"
            ),
            "Error: unknown flag: --unknown\n",
            "unknown flag: --unknown",
            True,
            "",
            "root sibling",
            True,
            [],
            ["COB-006"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/case-insensitive/alias_mixed.json",
            1,
            ["AlTeRnAtIvE"],
            "run: root child args=[]\n",
            "",
            "",
            False,
            "",
            "root child",
            True,
            [],
            ["COB-072"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/case-insensitive/grand.json",
            1,
            ["child", "grandchild"],
            "run: root child GrandChild args=[]\n",
            "",
            "",
            False,
            "",
            "root child GrandChild",
            True,
            [],
            ["COB-072"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/case-insensitive/unicode_fold.json",
            1,
            ["chİld"],
            "",
            (
                'Error: unknown command "chİld" for "root"\n\nDid you mean'
                " this?\n\tchild\n\nRun 'root --help' for usage.\n"
            ),
            'unknown command "chİld" for "root"\n\nDid you mean this?\n\tchild\n',
            True,
            "",
            "root",
            True,
            [],
            ["COB-072"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/case-insensitive/upper.json",
            1,
            ["CHILD"],
            "run: root child args=[]\n",
            "",
            "",
            False,
            "",
            "root child",
            True,
            [],
            ["COB-072"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/case-sensitive/grand.json",
            2,
            ["child", "grandchild"],
            'run: root child args=["grandchild"]\n',
            "",
            "",
            False,
            "",
            "root child",
            True,
            [],
            ["COB-072"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/case-sensitive/upper.json",
            2,
            ["CHILD"],
            "",
            (
                'Error: unknown command "CHILD" for "root"\n\nDid you mean'
                " this?\n\tchild\n\nRun 'root --help' for usage.\n"
            ),
            'unknown command "CHILD" for "root"\n\nDid you mean this?\n\tchild\n',
            True,
            "",
            "root",
            True,
            [],
            ["COB-072"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/deprecated/deprecated_cmd.json",
            8,
            ["olds", "x"],
            (
                'Command "olds" is deprecated, use news instead\nrun: root olds'
                ' args=["x"]\n'
            ),
            "",
            "",
            False,
            "",
            "root olds",
            True,
            [],
            ["COB-080"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/deprecated/deprecated_flag.json",
            8,
            ["--old", "x"],
            "Flag --old has been deprecated, use --new\nrun: root args=[]\n",
            "",
            "",
            False,
            "",
            "root",
            True,
            [ChangedFlag("old", "string", "x")],
            ["COB-106"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/deprecated/deprecated_shorthand.json",
            8,
            ["-b"],
            "Flag shorthand -b has been deprecated, use --both\nrun: root args=[]\n",
            "",
            "",
            False,
            "",
            "root",
            True,
            [ChangedFlag("both", "bool", "true")],
            ["COB-106"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/deprecated/help.json",
            8,
            ["--help"],
            (
                "Usage:\n  root [flags]\n  root [command]\n\nAvailable Commands:\n "
                " completion  Generate the autocompletion script for the specified"
                " shell\n  help        Help about any command\n  news        New"
                " sub\n\nFlags:\n      --both[=true|false]   short deprecated\n  -h,"
                " --help[=true|false]   help for root\n      --new string          new"
                ' flag\n\nUse "root [command] --help" for more information about a'
                " command.\n"
            ),
            "",
            "",
            False,
            "",
            "root",
            True,
            [ChangedFlag("help", "bool", "true")],
            ["COB-104"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/disable-flag-parsing/raw_help_passthrough.json",
            9,
            ["raw", "--help"],
            'run: root raw args=["--help"]\n',
            "",
            "",
            False,
            "",
            "root raw",
            True,
            [],
            ["COB-087"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/disable-flag-parsing/raw_passthrough.json",
            9,
            ["raw", "-v", "-race", "-file", "foo.go"],
            'run: root raw args=["-v","-race","-file","foo.go"]\n',
            "",
            "",
            False,
            "",
            "root raw",
            True,
            [],
            ["COB-087", "COB-118"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/disable-flag-parsing/root_missing_required.json",
            9,
            ["x"],
            "",
            'Error: unknown command "x" for "root"\nRun \'root --help\' for usage.\n',
            'unknown command "x" for "root"',
            True,
            "",
            "root",
            True,
            [],
            ["COB-150"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/empty-use/help.json",
            10,
            ["--help"],
            (
                "Usage:\n   [flags]\n   [command]\n\nAvailable Commands:\n  completion "
                " Generate the autocompletion script for the specified shell\n  help   "
                "     Help about any command\n  sub         Sub\n\nFlags:\n  -h,"
                ' --help[=true|false]   help for this command\n\nUse " [command]'
                ' --help" for more information about a command.\n'
            ),
            "",
            "",
            False,
            "",
            "",
            True,
            [ChangedFlag("help", "bool", "true")],
            ["COB-021", "COB-107"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/empty-use/sub_help.json",
            10,
            ["sub", "--help"],
            (
                "Sub\n\nUsage:\n   sub [flags]\n\nFlags:\n  -h, --help[=true|false]  "
                " help for sub\n"
            ),
            "",
            "",
            False,
            "",
            " sub",
            True,
            [ChangedFlag("help", "bool", "true")],
            ["COB-032"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/empty-use/unknown.json",
            10,
            ["x"],
            "",
            'Error: unknown command "x" for ""\nRun \' --help\' for usage.\n',
            'unknown command "x" for ""',
            True,
            "",
            "",
            True,
            [],
            ["COB-131"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/errprefix/plain.json",
            11,
            ["plain", "--unknown-flag"],
            (
                "Usage:\n  root plain [flags]\n\nFlags:\n  -h, --help[=true|false]  "
                " help for plain\n\n"
            ),
            "root error prefix: unknown flag: --unknown-flag\n",
            "unknown flag: --unknown-flag",
            True,
            "",
            "root plain",
            True,
            [],
            ["COB-204"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/errprefix/root.json",
            11,
            ["--unknown-flag"],
            (
                "Usage:\n  root [flags]\n  root [command]\n\nAvailable Commands:\n "
                " completion  Generate the autocompletion script for the specified"
                " shell\n  help        Help about any command\n  plain       \n  sub   "
                "      \n\nFlags:\n  -h, --help[=true|false]   help for root\n\nUse"
                ' "root [command] --help" for more information about a command.\n\n'
            ),
            "root error prefix: unknown flag: --unknown-flag\n",
            "unknown flag: --unknown-flag",
            True,
            "",
            "root",
            True,
            [],
            ["COB-204"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/errprefix/sub.json",
            11,
            ["sub", "--unknown-flag"],
            (
                "Usage:\n  root sub [flags]\n\nFlags:\n  -h, --help[=true|false]   help"
                " for sub\n\n"
            ),
            "sub error prefix: unknown flag: --unknown-flag\n",
            "unknown flag: --unknown-flag",
            True,
            "",
            "root sub",
            True,
            [],
            ["COB-204"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/errprefix/unknown_cmd.json",
            11,
            ["nope"],
            "",
            (
                'root error prefix: unknown command "nope" for "root"\nRun \'root'
                " --help' for usage.\n"
            ),
            'unknown command "nope" for "root"',
            True,
            "",
            "root",
            True,
            [],
            ["COB-044", "COB-204"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/flagerror/long_help.json",
            13,
            ["--help"],
            "Usage:\n  c [flags]\n\nFlags:\n      --help[=true|false]   help for c\n",
            "",
            "",
            False,
            "",
            "c",
            True,
            [ChangedFlag("help", "bool", "true")],
            ["COB-112"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/flagerror/short_help_undefined.json",
            13,
            ["-h"],
            "Usage:\n  c [flags]\n\nFlags:\n      --help[=true|false]   help for c\n",
            "",
            "",
            False,
            "",
            "c",
            True,
            [],
            ["COB-112"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/flagerror/unknown.json",
            13,
            ["--unknown-flag"],
            "Usage:\n  c [flags]\n\nFlags:\n      --help[=true|false]   help for c\n\n",
            "Error: This is expected: unknown flag: --unknown-flag\n",
            "This is expected: unknown flag: --unknown-flag",
            True,
            "",
            "c",
            True,
            [],
            ["COB-082"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/groups-wrong/exec.json",
            35,
            ["a"],
            "",
            "",
            "",
            False,
            "group id 'nope' is not defined for subcommand 'root a'",
            "",
            False,
            [],
            ["COB-050"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/groups-wrong-completion/exec.json",
            36,
            ["a"],
            "",
            "",
            "",
            False,
            "group id 'nope' is not defined for subcommand 'root completion'",
            "",
            False,
            [],
            ["COB-050"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/groups-wrong-help/exec.json",
            37,
            ["a"],
            "",
            "",
            "",
            False,
            "group id 'nope' is not defined for subcommand 'root help'",
            "",
            False,
            [],
            ["COB-050"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/groups-wrong-nested/exec.json",
            38,
            ["a"],
            "",
            "",
            "",
            False,
            "group id 'g2' is not defined for subcommand 'root a b'",
            "",
            False,
            [],
            ["COB-050"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/help-topics/group.json",
            39,
            ["group"],
            (
                "Non-runnable parent\n\nUsage:\n  root group [command]\n\nAvailable"
                " Commands:\n  leaf        Leaf\n\nFlags:\n  -h, --help[=true|false]  "
                ' help for group\n\nUse "root group [command] --help" for more'
                " information about a command.\n"
            ),
            "",
            "",
            False,
            "",
            "root group",
            True,
            [],
            ["COB-085"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/help-topics/group_args.json",
            39,
            ["group", "x"],
            (
                "Non-runnable parent\n\nUsage:\n  root group [command]\n\nAvailable"
                " Commands:\n  leaf        Leaf\n\nFlags:\n  -h, --help[=true|false]  "
                ' help for group\n\nUse "root group [command] --help" for more'
                " information about a command.\n"
            ),
            "",
            "",
            False,
            "",
            "root group",
            True,
            [],
            ["COB-085"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/help-topics/help.json",
            39,
            ["--help"],
            (
                "Root\n\nUsage:\n  root [command]\n\nAvailable Commands:\n  cmd        "
                " Runnable\n  completion  Generate the autocompletion script for the"
                " specified shell\n  group       Non-runnable parent\n  help       "
                " Help about any command\n\nFlags:\n  -h, --help[=true|false]   help"
                " for root\n\nAdditional help topics:\n  root topic      A help"
                ' topic\n\nUse "root [command] --help" for more information about a'
                " command.\n"
            ),
            "",
            "",
            False,
            "",
            "root",
            True,
            [ChangedFlag("help", "bool", "true")],
            ["COB-176"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/help-topics/help_topic.json",
            39,
            ["help", "topic"],
            "Topic long text.\n\n",
            "",
            "",
            False,
            "",
            "root help",
            True,
            [],
            ["COB-173"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/help-topics/root_args_no_run.json",
            39,
            ["x"],
            "",
            'Error: unknown command "x" for "root"\nRun \'root --help\' for usage.\n',
            'unknown command "x" for "root"',
            True,
            "",
            "root",
            True,
            [],
            ["COB-085", "COB-131"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/help-topics/root_no_run.json",
            39,
            [],
            (
                "Root\n\nUsage:\n  root [command]\n\nAvailable Commands:\n  cmd        "
                " Runnable\n  completion  Generate the autocompletion script for the"
                " specified shell\n  group       Non-runnable parent\n  help       "
                " Help about any command\n\nFlags:\n  -h, --help[=true|false]   help"
                " for root\n\nAdditional help topics:\n  root topic      A help"
                ' topic\n\nUse "root [command] --help" for more information about a'
                " command.\n"
            ),
            "",
            "",
            False,
            "",
            "root",
            True,
            [],
            ["COB-085", "COB-176"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/help-topics/topic.json",
            39,
            ["topic"],
            "Topic long text.\n\n",
            "",
            "",
            False,
            "",
            "root topic",
            True,
            [],
            ["COB-085"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/hooks-traverse/child.json",
            41,
            ["child", "one", "two"],
            (
                'persistent_pre_run: root child args=["one","two"]\npersistent_pre_run:'
                ' root child args=["one","two"]\npre_run: root child'
                ' args=["one","two"]\nrun: root child args=["one","two"]\npost_run:'
                ' root child args=["one","two"]\npersistent_post_run: root child'
                ' args=["one","two"]\npersistent_post_run: root child'
                ' args=["one","two"]\n'
            ),
            "",
            "",
            False,
            "",
            "root child",
            True,
            [],
            ["COB-090", "COB-094"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/hooks-traverse/grandchild.json",
            41,
            ["child", "grandchild", "x"],
            (
                "persistent_pre_run: root child grandchild"
                ' args=["x"]\npersistent_pre_run: root child grandchild'
                ' args=["x"]\nrun: root child grandchild'
                ' args=["x"]\npersistent_post_run: root child grandchild'
                ' args=["x"]\npersistent_post_run: root child grandchild args=["x"]\n'
            ),
            "",
            "",
            False,
            "",
            "root child grandchild",
            True,
            [],
            ["COB-090", "COB-094"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/hooks/args_error_no_hooks.json",
            40,
            ["args"],
            (
                "Usage:\n  root args [flags]\n\nFlags:\n  -h, --help[=true|false]  "
                " help for args\n\n"
            ),
            "Error: accepts 1 arg(s), received 0\n",
            "accepts 1 arg(s), received 0",
            True,
            "",
            "root args",
            True,
            [],
            ["COB-088", "COB-137"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/hooks/child.json",
            40,
            ["child", "one", "two"],
            (
                'persistent_pre_run: root child args=["one","two"]\npre_run: root child'
                ' args=["one","two"]\nrun: root child args=["one","two"]\npost_run:'
                ' root child args=["one","two"]\npersistent_post_run: root child'
                ' args=["one","two"]\n'
            ),
            "",
            "",
            False,
            "",
            "root child",
            True,
            [],
            ["COB-089", "COB-094", "COB-095"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/hooks/grandchild_inherits.json",
            40,
            ["child", "grandchild", "x"],
            (
                'persistent_pre_run: root child grandchild args=["x"]\nrun: root child'
                ' grandchild args=["x"]\npersistent_post_run: root child grandchild'
                ' args=["x"]\n'
            ),
            "",
            "",
            False,
            "",
            "root child grandchild",
            True,
            [],
            ["COB-089", "COB-094"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/hooks/pre_run_error.json",
            40,
            ["fail"],
            (
                "persistent_pre_run: root fail args=[]\npre_run: root fail"
                " args=[]\nUsage:\n  root fail [flags]\n\nFlags:\n  -h,"
                " --help[=true|false]   help for fail\n\n"
            ),
            "Error: pre-run failed\n",
            "pre-run failed",
            True,
            "",
            "root fail",
            True,
            [],
            ["COB-093", "COB-047"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/hooks/root.json",
            40,
            ["one", "two"],
            "",
            'Error: unknown command "one" for "root"\nRun \'root --help\' for usage.\n',
            'unknown command "one" for "root"',
            True,
            "",
            "root",
            True,
            [],
            ["COB-089", "COB-091", "COB-093", "COB-094", "COB-095"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/hooks/run_error.json",
            40,
            ["runfail"],
            (
                "persistent_pre_run: root runfail args=[]\npre_run: root runfail"
                " args=[]\nrun: root runfail args=[]\nUsage:\n  root runfail"
                " [flags]\n\nFlags:\n  -h, --help[=true|false]   help for runfail\n\n"
            ),
            "Error: run failed\n",
            "run failed",
            True,
            "",
            "root runfail",
            True,
            [],
            ["COB-093", "COB-047"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/minimal/args.json",
            42,
            ["a", "b"],
            'run: min args=["a","b"]\n',
            "",
            "",
            False,
            "",
            "min",
            True,
            [],
            ["COB-131"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/minimal/completion_bash_explicit.json",
            42,
            ["completion", "bash"],
            (
                "# bash completion V2 for min                                  -*-"
                " shell-script -*-\n\n__min_debug()\n{\n    if [[ -n"
                ' ${BASH_COMP_DEBUG_FILE-} ]]; then\n        echo "$*" >>'
                ' "${BASH_COMP_DEBUG_FILE}"\n    fi\n}\n\n# Macs have bash3 for which'
                " the bash-completion package doesn't include\n# _init_completion."
                " This is a minimal version of that"
                " function.\n__min_init_completion()\n{\n    COMPREPLY=()\n   "
                ' _get_comp_words_by_ref "$@" cur prev words cword\n}\n\n# This'
                " function calls the min program to obtain the completion\n# results"
                " and the directive.  It fills the 'out' and 'directive'"
                " vars.\n__min_get_completion_results() {\n    local requestComp"
                " lastParam lastChar args\n\n    # Prepare the command to request"
                " completions for the program.\n    # Calling ${words[0]} instead of"
                ' directly min allows handling aliases\n    args=("${words[@]:1}")\n   '
                ' requestComp="${words[0]} __complete ${args[*]}"\n\n   '
                " lastParam=${words[$((${#words[@]}-1))]}\n   "
                " lastChar=${lastParam:$((${#lastParam}-1)):1}\n    __min_debug"
                ' "lastParam ${lastParam}, lastChar ${lastChar}"\n\n    if [[ -z ${cur}'
                " && ${lastChar} != = ]]; then\n        # If the last parameter is"
                " complete (there is a space following it)\n        # We add an extra"
                " empty parameter so we can indicate this to the go method.\n       "
                ' __min_debug "Adding extra empty parameter"\n       '
                " requestComp=\"${requestComp} ''\"\n    fi\n\n    # When completing a"
                " flag with an = (e.g., min -n=<TAB>)\n    # bash focuses on the part"
                " after the =, so we need to remove\n    # the flag part from $cur\n   "
                ' if [[ ${cur} == -*=* ]]; then\n        cur="${cur#*=}"\n    fi\n\n   '
                ' __min_debug "Calling ${requestComp}"\n    # Use eval to handle any'
                ' environment variables and such\n    out=$(eval "${requestComp}"'
                " 2>/dev/null)\n\n    # Extract the directive integer at the very end"
                " of the output following a colon (:)\n    directive=${out##*:}\n    #"
                " Remove the directive\n    out=${out%:*}\n    if [[ ${directive} =="
                ' "${out}" ]]; then\n        # There is not directive specified\n      '
                '  directive=0\n    fi\n    __min_debug "The completion directive is:'
                ' ${directive}"\n    __min_debug "The completions are:'
                ' ${out}"\n}\n\n__min_process_completion_results() {\n    local'
                " shellCompDirectiveError=1\n    local shellCompDirectiveNoSpace=2\n   "
                " local shellCompDirectiveNoFileComp=4\n    local"
                " shellCompDirectiveFilterFileExt=8\n    local"
                " shellCompDirectiveFilterDirs=16\n    local"
                " shellCompDirectiveKeepOrder=32\n\n    if (((directive &"
                " shellCompDirectiveError) != 0)); then\n        # Error code.  No"
                ' completion.\n        __min_debug "Received error from custom'
                ' completion go code"\n        return\n    else\n        if'
                " (((directive & shellCompDirectiveNoSpace) != 0)); then\n           "
                " if [[ $(type -t compopt) == builtin ]]; then\n               "
                ' __min_debug "Activating no space"\n                compopt -o'
                ' nospace\n            else\n                __min_debug "No space'
                ' directive not supported in this version of bash"\n            fi\n   '
                "     fi\n        if (((directive & shellCompDirectiveKeepOrder) !="
                " 0)); then\n            if [[ $(type -t compopt) == builtin ]]; then\n"
                "                # no sort isn't supported for bash less than < 4.4\n "
                "               if [[ ${BASH_VERSINFO[0]} -lt 4 || ("
                " ${BASH_VERSINFO[0]} -eq 4 && ${BASH_VERSINFO[1]} -lt 4 ) ]]; then\n  "
                '                  __min_debug "No sort directive not supported in this'
                ' version of bash"\n                else\n                   '
                ' __min_debug "Activating keep order"\n                    compopt -o'
                " nosort\n                fi\n            else\n               "
                ' __min_debug "No sort directive not supported in this version of'
                ' bash"\n            fi\n        fi\n        if (((directive &'
                " shellCompDirectiveNoFileComp) != 0)); then\n            if [[ $(type"
                " -t compopt) == builtin ]]; then\n                __min_debug"
                ' "Activating no file completion"\n                compopt +o default\n'
                '            else\n                __min_debug "No file completion'
                ' directive not supported in this version of bash"\n            fi\n   '
                "     fi\n    fi\n\n    # Separate activeHelp from normal completions\n"
                "    local completions=()\n    local activeHelp=()\n   "
                " __min_extract_activeHelp\n\n    if (((directive &"
                " shellCompDirectiveFilterFileExt) != 0)); then\n        # File"
                ' extension filtering\n        local fullFilter="" filter'
                " filteringCmd\n\n        # Do not use quotes around the $completions"
                " variable or else newline\n        # characters will be kept.\n       "
                " for filter in ${completions[*]}; do\n           "
                ' fullFilter+="$filter|"\n        done\n\n       '
                ' filteringCmd="_filedir $fullFilter"\n        __min_debug "File'
                ' filtering command: $filteringCmd"\n        $filteringCmd\n    elif'
                " (((directive & shellCompDirectiveFilterDirs) != 0)); then\n        #"
                " File completion for directories only\n\n        local subdir\n       "
                " subdir=${completions[0]}\n        if [[ -n $subdir ]]; then\n        "
                '    __min_debug "Listing directories in $subdir"\n            pushd'
                ' "$subdir" >/dev/null 2>&1 && _filedir -d && popd >/dev/null 2>&1 ||'
                ' return\n        else\n            __min_debug "Listing directories in'
                ' ."\n            _filedir -d\n        fi\n    else\n       '
                " __min_handle_completion_types\n    fi\n\n   "
                ' __min_handle_special_char "$cur" :\n    __min_handle_special_char'
                ' "$cur" =\n\n    # Print the activeHelp statements before we finish\n '
                "   __min_handle_activeHelp\n}\n\n__min_handle_activeHelp() {\n    #"
                " Print the activeHelp statements\n    if ((${#activeHelp[*]} != 0));"
                " then\n        if [ -z $COMP_TYPE ]; then\n            # Bash v3 does"
                ' not set the COMP_TYPE variable.\n            printf "\\n";\n         '
                '   printf "%s\\n" "${activeHelp[@]}"\n            printf "\\n"\n      '
                "      __min_reprint_commandLine\n            return\n        fi\n\n   "
                "     # Only print ActiveHelp on the second TAB press\n        if ["
                ' $COMP_TYPE -eq 63 ]; then\n            printf "\\n"\n           '
                ' printf "%s\\n" "${activeHelp[@]}"\n\n            if'
                " ((${#COMPREPLY[*]} == 0)); then\n                # When there are no"
                " completion choices from the program, file completion\n               "
                " # may kick in if the program has not disabled it; in such a case, we"
                " want\n                # to know if any files will match what the user"
                " typed, so that we know if\n                # there will be"
                " completions presented, so that we know how to handle ActiveHelp.\n   "
                "             # To find out, we actually trigger the file completion"
                " ourselves;\n                # the call to _filedir will fill"
                " COMPREPLY if files match.\n                if (((directive &"
                " shellCompDirectiveNoFileComp) == 0)); then\n                   "
                ' __min_debug "Listing files"\n                    _filedir\n          '
                "      fi\n            fi\n\n            if ((${#COMPREPLY[*]} != 0));"
                " then\n                # If there are completion choices to be shown,"
                " print a delimiter.\n                # Re-printing the command-line"
                " will automatically be done\n                # by the shell when it"
                ' prints the completion choices.\n                printf -- "--"\n     '
                "       else\n                # When there are no completion choices at"
                " all, we need\n                # to re-print the command-line since"
                " the shell will\n                # not be doing it itself.\n          "
                "      __min_reprint_commandLine\n            fi\n        elif ["
                " $COMP_TYPE -eq 37 ] || [ $COMP_TYPE -eq 42 ]; then\n            # For"
                " completion type: menu-complete/menu-complete-backward and"
                " insert-completions\n            # the completions are immediately"
                " inserted into the command-line, so we first\n            # print the"
                " activeHelp message and reprint the command-line since the shell"
                ' won\'t.\n            printf "\\n"\n            printf "%s\\n"'
                ' "${activeHelp[@]}"\n\n            __min_reprint_commandLine\n       '
                " fi\n    fi\n}\n\n__min_reprint_commandLine() {\n    # The prompt"
                " format is only available from bash 4.4.\n    # We test if it is"
                " available before using it.\n    if (x=${PS1@P}) 2> /dev/null; then\n "
                '       printf "%s" "${PS1@P}${COMP_LINE[@]}"\n    else\n        #'
                " Can't print the prompt.  Just print the\n        # text the user had"
                ' typed, it is workable enough.\n        printf "%s"'
                ' "${COMP_LINE[@]}"\n    fi\n}\n\n# Separate activeHelp lines from real'
                " completions.\n# Fills the $activeHelp and $completions"
                " arrays.\n__min_extract_activeHelp() {\n    local"
                ' activeHelpMarker="_activeHelp_ "\n    local'
                " endIndex=${#activeHelpMarker}\n\n    while IFS='' read -r comp;"
                " do\n        [[ -z $comp ]] && continue\n\n        if [["
                " ${comp:0:endIndex} == $activeHelpMarker ]]; then\n           "
                ' comp=${comp:endIndex}\n            __min_debug "ActiveHelp found:'
                ' $comp"\n            if [[ -n $comp ]]; then\n               '
                ' activeHelp+=("$comp")\n            fi\n        else\n            #'
                " Not an activeHelp line but a normal completion\n           "
                ' completions+=("$comp")\n        fi\n    done'
                ' <<<"${out}"\n}\n\n__min_handle_completion_types() {\n    __min_debug'
                ' "__min_handle_completion_types: COMP_TYPE is $COMP_TYPE"\n\n    case'
                " $COMP_TYPE in\n    37|42)\n        # Type:"
                " menu-complete/menu-complete-backward and insert-completions\n       "
                " # If the user requested inserting one completion at a time, or all\n "
                "       # completions at once on the command-line we must remove the"
                " descriptions.\n        #"
                " https://github.com/spf13/cobra/issues/1508\n\n        # If there are"
                " no completions, we don't need to do anything\n        (("
                " ${#completions[@]} == 0 )) && return 0\n\n        local"
                " tab=$'\\t'\n\n        # Strip any description and escape the"
                " completion to handled special characters\n        IFS=$'\\n' read"
                " -ra completions -d '' < <(printf \"%q\\n\""
                ' "${completions[@]%%$tab*}")\n\n        # Only consider the'
                " completions that match\n        IFS=$'\\n' read -ra COMPREPLY -d"
                " '' < <(IFS=$'\\n'; compgen -W \"${completions[*]}\" --"
                ' "${cur}")\n\n        # compgen looses the escaping so we need to'
                " escape all completions again since they will\n        # all be"
                " inserted on the command-line.\n        IFS=$'\\n' read -ra"
                ' COMPREPLY -d \'\' < <(printf "%q\\n" "${COMPREPLY[@]}")\n       '
                " ;;\n\n    *)\n        # Type: complete (normal completion)\n       "
                " __min_handle_standard_completion_case\n        ;;\n   "
                " esac\n}\n\n__min_handle_standard_completion_case() {\n    local"
                " tab=$'\\t'\n\n    # If there are no completions, we don't need to"
                " do anything\n    (( ${#completions[@]} == 0 )) && return 0\n\n    #"
                " Short circuit to optimize if we don't have descriptions\n    if [["
                ' "${completions[*]}" != *$tab* ]]; then\n        # First, escape the'
                " completions to handle special characters\n        IFS=$'\\n' read"
                ' -ra completions -d \'\' < <(printf "%q\\n" "${completions[@]}")\n    '
                "    # Only consider the completions that match what the user typed\n  "
                "      IFS=$'\\n' read -ra COMPREPLY -d '' < <(IFS=$'\\n';"
                ' compgen -W "${completions[*]}" -- "${cur}")\n\n        # compgen'
                " looses the escaping so, if there is only a single completion, we need"
                " to\n        # escape it again because it will be inserted on the"
                " command-line.  If there are multiple\n        # completions, we"
                " don't want to escape them because they will be printed in a list\n  "
                "      # and we don't want to show escape characters in that list.\n  "
                "      if (( ${#COMPREPLY[@]} == 1 )); then\n           "
                ' COMPREPLY[0]=$(printf "%q" "${COMPREPLY[0]}")\n        fi\n       '
                " return 0\n    fi\n\n    local longest=0\n    local compline\n    #"
                " Look for the longest completion so that we can format things nicely\n"
                '    for compline in "${completions[@]}"; do\n        [[ -z $compline'
                " ]] && continue\n\n        # Before checking if the completion matches"
                " what the user typed,\n        # we need to strip any description and"
                " escape the completion to handle special\n        # characters because"
                " those escape characters are part of what the user typed.\n        #"
                ' Don\'t call "printf" in a sub-shell because it will be much slower\n '
                '       # since we are in a loop.\n        printf -v comp "%q"'
                ' "${compline%%$tab*}" &>/dev/null || comp=$(printf "%q"'
                ' "${compline%%$tab*}")\n\n        # Only consider the completions that'
                ' match\n        [[ $comp == "$cur"* ]] || continue\n\n        # The'
                " completions matches.  Add it to the list of full completions"
                " including\n        # its description.  We don't escape the"
                " completion because it may get printed\n        # in a list if there"
                " are more than one and we don't want show escape characters\n       "
                ' # in that list.\n        COMPREPLY+=("$compline")\n\n        # Strip'
                " any description before checking the length, and again, don't"
                " escape\n        # the completion because this length is only used"
                " when printing the completions\n        # in a list and we don't want"
                " show escape characters in that list.\n       "
                " comp=${compline%%$tab*}\n        if ((${#comp}>longest)); then\n     "
                "       longest=${#comp}\n        fi\n    done\n\n    # If there is a"
                " single completion left, remove the description text and escape any"
                " special characters\n    if ((${#COMPREPLY[*]} == 1)); then\n       "
                ' __min_debug "COMPREPLY[0]: ${COMPREPLY[0]}"\n       '
                ' COMPREPLY[0]=$(printf "%q" "${COMPREPLY[0]%%$tab*}")\n       '
                ' __min_debug "Removed description from single completion, which is'
                ' now: ${COMPREPLY[0]}"\n    else\n        # Format the descriptions\n '
                "       __min_format_comp_descriptions $longest\n   "
                ' fi\n}\n\n__min_handle_special_char()\n{\n    local comp="$1"\n   '
                ' local char=$2\n    if [[ "$comp" == *${char}* && "$COMP_WORDBREAKS"'
                " == *${char}* ]]; then\n        local"
                ' word=${comp%"${comp##*${char}}"}\n        local'
                " idx=${#COMPREPLY[*]}\n        while ((--idx >= 0)); do\n           "
                ' COMPREPLY[idx]=${COMPREPLY[idx]#"$word"}\n        done\n   '
                " fi\n}\n\n__min_format_comp_descriptions()\n{\n    local"
                " tab=$'\\t'\n    local comp desc maxdesclength\n    local"
                " longest=$1\n\n    local i ci\n    for ci in ${!COMPREPLY[*]}; do\n   "
                "     comp=${COMPREPLY[ci]}\n        # Properly format the description"
                " string which follows a tab character if there is one\n        if [["
                ' "$comp" == *$tab* ]]; then\n            __min_debug "Original comp:'
                ' $comp"\n            desc=${comp#*$tab}\n           '
                " comp=${comp%%$tab*}\n\n            # $COLUMNS stores the current"
                " shell width.\n            # Remove an extra 4 because we add 2 spaces"
                " and 2 parentheses.\n            maxdesclength=$(( COLUMNS - longest -"
                " 4 ))\n\n            # Make sure we can fit a description of at least"
                " 8 characters\n            # if we are to align the descriptions.\n   "
                "         if ((maxdesclength > 8)); then\n                # Add the"
                " proper number of spaces to align the descriptions\n               "
                " for ((i = ${#comp} ; i < longest ; i++)); do\n                   "
                ' comp+=" "\n                done\n            else\n                #'
                " Don't pad the descriptions so we can fit more text after the"
                " completion\n                maxdesclength=$(( COLUMNS - ${#comp} - 4"
                " ))\n            fi\n\n            # If there is enough space for any"
                " description text,\n            # truncate the descriptions that are"
                " too long for the shell width\n            if ((maxdesclength > 0));"
                " then\n                if ((${#desc} > maxdesclength)); then\n        "
                "            desc=${desc:0:$(( maxdesclength - 1 ))}\n                 "
                '   desc+="…"\n                fi\n                comp+="  ($desc)"\n '
                "           fi\n            COMPREPLY[ci]=$comp\n           "
                ' __min_debug "Final comp: $comp"\n        fi\n   '
                " done\n}\n\n__start_min()\n{\n    local cur prev words cword split\n\n"
                "    COMPREPLY=()\n\n    # Call _init_completion from the"
                " bash-completion package\n    # to prepare the arguments properly\n   "
                " if declare -F _init_completion >/dev/null 2>&1; then\n       "
                " _init_completion -n =: || return\n    else\n       "
                " __min_init_completion -n =: || return\n    fi\n\n    __min_debug\n   "
                ' __min_debug "========= starting completion logic =========="\n   '
                ' __min_debug "cur is ${cur}, words[*] is ${words[*]}, #words[@] is'
                ' ${#words[@]}, cword is $cword"\n\n    # The user could have moved the'
                " cursor backwards on the command-line.\n    # We need to trigger"
                " completion from the $cword location, so we need\n    # to truncate"
                " the command-line ($words) up to the $cword location.\n   "
                ' words=("${words[@]:0:$cword+1}")\n    __min_debug "Truncated'
                ' words[*]: ${words[*]},"\n\n    local out directive\n   '
                " __min_get_completion_results\n   "
                " __min_process_completion_results\n}\n\nif [[ $(type -t compopt) ="
                ' "builtin" ]]; then\n    complete -o default -F __start_min'
                " min\nelse\n    complete -o default -o nospace -F __start_min"
                " min\nfi\n\n# ex: ts=4 sw=4 et filetype=sh\n"
            ),
            "",
            "",
            False,
            "",
            "min completion bash",
            True,
            [],
            ["COB-261"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/minimal/completion_word_is_arg.json",
            42,
            ["completion"],
            (
                "Generate the autocompletion script for min for the specified"
                " shell.\nSee each sub-command's help for details on how to use the"
                " generated script.\n\nUsage:\n  min completion [command]\n\nAvailable"
                " Commands:\n  bash        Generate the autocompletion script for"
                " bash\n  fish        Generate the autocompletion script for fish\n "
                " powershell  Generate the autocompletion script for powershell\n  zsh "
                "        Generate the autocompletion script for zsh\n\nFlags:\n  -h,"
                ' --help[=true|false]   help for completion\n\nUse "min completion'
                ' [command] --help" for more information about a command.\n'
            ),
            "",
            "",
            False,
            "",
            "min completion",
            True,
            [],
            ["COB-261"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/minimal/help.json",
            42,
            ["--help"],
            (
                "Usage:\n  min [flags]\n\nFlags:\n  -h, --help[=true|false]   help for"
                " min\n"
            ),
            "",
            "",
            False,
            "",
            "min",
            True,
            [ChangedFlag("help", "bool", "true")],
            ["COB-245"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/minimal/help_word_is_arg.json",
            42,
            ["help"],
            'run: min args=["help"]\n',
            "",
            "",
            False,
            "",
            "min",
            True,
            [],
            ["COB-245"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/nested/alias.json",
            43,
            ["oth", "x"],
            'run: root other args=["x"]\n',
            "",
            "",
            False,
            "",
            "root other",
            True,
            [],
            ["COB-064", "COB-074"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/nested/alias_short.json",
            43,
            ["o"],
            "run: root other args=[]\n",
            "",
            "",
            False,
            "",
            "root other",
            True,
            [],
            ["COB-064"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/nested/child_arg_accepted.json",
            43,
            ["parent", "child", "a", "b"],
            'run: root parent child args=["a","b"]\n',
            "",
            "",
            False,
            "",
            "root parent child",
            True,
            [],
            ["COB-131"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/nested/child_flags.json",
            43,
            ["-v", "parent", "-p", "3", "child", "--baz", "f1"],
            'run: root parent child args=["f1"]\n',
            "",
            "",
            False,
            "",
            "root parent child",
            True,
            [
                ChangedFlag("baz", "bool", "true"),
                ChangedFlag("pflag", "int", "3"),
                ChangedFlag("verbose", "bool", "true"),
            ],
            ["COB-065", "COB-116"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/nested/double_dash.json",
            43,
            ["parent", "child", "--", "-v", "x"],
            'run: root parent child args=["-v","x"]\n',
            "",
            "",
            False,
            "",
            "root parent child",
            True,
            [],
            ["COB-087", "COB-115"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/nested/flags_before_command.json",
            43,
            ["--config", "x.yaml", "parent", "child"],
            "run: root parent child args=[]\n",
            "",
            "",
            False,
            "",
            "root parent child",
            True,
            [ChangedFlag("config", "string", "x.yaml")],
            ["COB-065"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/nested/help_child.json",
            43,
            ["help", "parent", "child"],
            (
                "Child command\n\nUsage:\n  root parent child [file]"
                " [flags]\n\nFlags:\n      --baz[=true|false]    child baz usage\n     "
                ' --config string       shadows root config (default "child.yaml")\n   '
                "   --foo[=true|false]    child foo usage\n  -h, --help[=true|false]  "
                " help for child\n\nGlobal Flags:\n      --bar[=true|false]      "
                " parent bar usage\n  -p, --pflag int              parent persistent"
                " (default 1)\n  -v, --verbose[=true|false]   verbose output\n"
            ),
            "",
            "",
            False,
            "",
            "root help",
            True,
            [],
            ["COB-247", "COB-251"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/nested/help_child_flag.json",
            43,
            ["parent", "child", "--help"],
            (
                "Child command\n\nUsage:\n  root parent child [file]"
                " [flags]\n\nFlags:\n      --baz[=true|false]    child baz usage\n     "
                ' --config string       shadows root config (default "child.yaml")\n   '
                "   --foo[=true|false]    child foo usage\n  -h, --help[=true|false]  "
                " help for child\n\nGlobal Flags:\n      --bar[=true|false]      "
                " parent bar usage\n  -p, --pflag int              parent persistent"
                " (default 1)\n  -v, --verbose[=true|false]   verbose output\n"
            ),
            "",
            "",
            False,
            "",
            "root parent child",
            True,
            [ChangedFlag("help", "bool", "true")],
            ["COB-177"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/nested/help_nested_unknown.json",
            43,
            ["help", "parent", "nope"],
            (
                "Parent command\n\nUsage:\n  root parent [flags]\n  root parent"
                " [command]\n\nAvailable Commands:\n  child       Child"
                " command\n\nFlags:\n      --foo[=true|false]    parent foo usage\n "
                " -h, --help[=true|false]   help for parent\n  -p, --pflag int         "
                "  parent persistent (default 1)\n\nGlobal Flags:\n     "
                " --bar[=true|false]       parent bar usage\n  -c, --config file       "
                "     config file\n  -v, --verbose[=true|false]   verbose output\n\nUse"
                ' "root parent [command] --help" for more information about a'
                " command.\n"
            ),
            "",
            "",
            False,
            "",
            "root help",
            True,
            [],
            ["COB-248"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/nested/parent_local_unknown_to_child.json",
            43,
            ["parent", "child", "--foo", "--local", "x"],
            (
                "Usage:\n  root parent child [file] [flags]\n\nFlags:\n     "
                " --baz[=true|false]    child baz usage\n      --config string      "
                ' shadows root config (default "child.yaml")\n      --foo[=true|false] '
                "   child foo usage\n  -h, --help[=true|false]   help for"
                " child\n\nGlobal Flags:\n      --bar[=true|false]       parent bar"
                " usage\n  -p, --pflag int              parent persistent (default 1)\n"
                "  -v, --verbose[=true|false]   verbose output\n\n"
            ),
            "Error: unknown flag: --local\n",
            "unknown flag: --local",
            True,
            "",
            "root parent child",
            True,
            [ChangedFlag("foo", "bool", "true")],
            ["COB-066"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/nested/parent_unknown_word.json",
            43,
            ["parent", "nope"],
            'run: root parent args=["nope"]\n',
            "",
            "",
            False,
            "",
            "root parent",
            True,
            [],
            ["COB-131"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/nested/persistent_after_positional.json",
            43,
            ["parent", "child", "f1", "--verbose"],
            'run: root parent child args=["f1"]\n',
            "",
            "",
            False,
            "",
            "root parent child",
            True,
            [ChangedFlag("verbose", "bool", "true")],
            ["COB-116"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/nested/root_local_unknown_to_child.json",
            43,
            ["-l", "x", "parent", "child"],
            (
                "Usage:\n  root parent child [file] [flags]\n\nFlags:\n     "
                " --baz[=true|false]    child baz usage\n      --config string      "
                ' shadows root config (default "child.yaml")\n      --foo[=true|false] '
                "   child foo usage\n  -h, --help[=true|false]   help for"
                " child\n\nGlobal Flags:\n      --bar[=true|false]       parent bar"
                " usage\n  -p, --pflag int              parent persistent (default 1)\n"
                "  -v, --verbose[=true|false]   verbose output\n\n"
            ),
            "Error: unknown shorthand flag: 'l' in -l\n",
            "unknown shorthand flag: 'l' in -l",
            True,
            "",
            "root parent child",
            True,
            [],
            ["COB-066"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/nested/shadowed_config.json",
            43,
            ["parent", "child", "--config", "y"],
            "run: root parent child args=[]\n",
            "",
            "",
            False,
            "",
            "root parent child",
            True,
            [ChangedFlag("config", "string", "y")],
            ["COB-101", "COB-103"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/nested/unknown_root_word.json",
            43,
            ["nope"],
            "",
            (
                'Error: unknown command "nope" for "root"\nRun \'root --help\' for'
                " usage.\n"
            ),
            'unknown command "nope" for "root"',
            True,
            "",
            "root",
            True,
            [],
            ["COB-044", "COB-131"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/noopt/long_noopt_then_word.json",
            44,
            ["--color", "sub"],
            "run: root sub args=[]\n",
            "",
            "",
            False,
            "",
            "root sub",
            True,
            [ChangedFlag("color", "string", "always")],
            ["COB-060"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/noopt/short_bool_then_word.json",
            44,
            ["-q", "sub"],
            "run: root sub args=[]\n",
            "",
            "",
            False,
            "",
            "root sub",
            True,
            [ChangedFlag("quiet", "bool", "true")],
            ["COB-060"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/noopt/short_noopt_equals.json",
            44,
            ["-c=never", "sub"],
            "run: root sub args=[]\n",
            "",
            "",
            False,
            "",
            "root sub",
            True,
            [ChangedFlag("color", "string", "never")],
            ["COB-060"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/noopt/short_noopt_last.json",
            44,
            ["sub", "-c"],
            "run: root sub args=[]\n",
            "",
            "",
            False,
            "",
            "root sub",
            True,
            [ChangedFlag("color", "string", "always")],
            ["COB-060"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/plugin-empty-display/help.json",
            47,
            ["--help"],
            (
                "Usage:\n   [flags]\n\nFlags:\n  -h, --help[=true|false]      help for"
                " this command\n  -v, --version[=true|false]   version for\n"
            ),
            "",
            "",
            False,
            "",
            "",
            True,
            [ChangedFlag("help", "bool", "true")],
            ["COB-031", "COB-107"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/plugin/help.json",
            46,
            ["--help"],
            (
                "Usage:\n  kubectl plugin [flags]\n  kubectl plugin"
                " [command]\n\nAvailable Commands:\n  completion  Generate the"
                " autocompletion script for the specified shell\n  help        Help"
                " about any command\n  sub         Sub command\n\nFlags:\n  -h,"
                " --help[=true|false]      help for kubectl plugin\n  -v,"
                ' --version[=true|false]   version for kubectl plugin\n\nUse "kubectl'
                ' plugin [command] --help" for more information about a command.\n'
            ),
            "",
            "",
            False,
            "",
            "kubectl plugin",
            True,
            [ChangedFlag("help", "bool", "true")],
            ["COB-034"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/plugin/help_help.json",
            46,
            ["help", "help"],
            (
                "Help provides help for any command in the application.\nSimply type"
                " kubectl plugin help [path to command] for full details.\n\nUsage:\n "
                " kubectl plugin help [command] [flags]\n\nFlags:\n  -h,"
                " --help[=true|false]   help for help\n"
            ),
            "",
            "",
            False,
            "",
            "kubectl plugin help",
            True,
            [],
            ["COB-034", "COB-246"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/plugin/sub_help.json",
            46,
            ["sub", "--help"],
            (
                "Sub command\n\nUsage:\n  kubectl plugin sub [arg] [flags]\n\nFlags:\n "
                " -h, --help[=true|false]   help for sub\n"
            ),
            "",
            "",
            False,
            "",
            "kubectl plugin sub",
            True,
            [ChangedFlag("help", "bool", "true")],
            ["COB-034"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/plugin/unknown.json",
            46,
            ["nope"],
            (
                "Usage:\n  kubectl plugin [flags]\n  kubectl plugin"
                " [command]\n\nAvailable Commands:\n  completion  Generate the"
                " autocompletion script for the specified shell\n  help        Help"
                " about any command\n  sub         Sub command\n\nFlags:\n  -h,"
                " --help[=true|false]      help for kubectl plugin\n  -v,"
                ' --version[=true|false]   version for kubectl plugin\n\nUse "kubectl'
                ' plugin [command] --help" for more information about a command.\n\n'
            ),
            'Error: unknown command "nope" for "kubectl plugin"\n',
            'unknown command "nope" for "kubectl plugin"',
            True,
            "",
            "kubectl plugin",
            True,
            [],
            ["COB-044"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/plugin/version.json",
            46,
            ["--version"],
            "kubectl plugin version 1.0.0\n",
            "",
            "",
            False,
            "",
            "kubectl plugin",
            True,
            [ChangedFlag("version", "bool", "true")],
            ["COB-181"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/prefix/alias_prefix.json",
            48,
            ["sa"],
            "run: root echo args=[]\n",
            "",
            "",
            False,
            "",
            "root echo",
            True,
            [],
            ["COB-064", "COB-073"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/prefix/ambiguous.json",
            48,
            ["st"],
            "",
            (
                'Error: unknown command "st" for "root"\n\nDid you mean'
                " this?\n\tstatus\n\tstart\n\nRun 'root --help' for usage.\n"
            ),
            (
                'unknown command "st" for "root"\n\nDid you mean'
                " this?\n\tstatus\n\tstart\n"
            ),
            True,
            "",
            "root",
            True,
            [],
            ["COB-064"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/prefix/case_sensitive_prefix.json",
            48,
            ["ACM"],
            "",
            (
                'Error: unknown command "ACM" for "root"\n\nDid you mean'
                " this?\n\taCmd\n\nRun 'root --help' for usage.\n"
            ),
            'unknown command "ACM" for "root"\n\nDid you mean this?\n\taCmd\n',
            True,
            "",
            "root",
            True,
            [],
            ["COB-072"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/prefix/prefix_a.json",
            48,
            ["a"],
            "run: root aCmd args=[]\n",
            "",
            "",
            False,
            "",
            "root aCmd",
            True,
            [],
            ["COB-064", "COB-073"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/prefix/unique_sta_r.json",
            48,
            ["star"],
            "run: root start args=[]\n",
            "",
            "",
            False,
            "",
            "root start",
            True,
            [],
            ["COB-064"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/required/all_set.json",
            49,
            ["--foo1", "x", "--foo2", "x", "--bar1", "x", "--bar2", "x"],
            "run: root args=[]\n",
            "",
            "",
            False,
            "",
            "root",
            True,
            [
                ChangedFlag("bar1", "string", "x"),
                ChangedFlag("bar2", "string", "x"),
                ChangedFlag("foo1", "string", "x"),
                ChangedFlag("foo2", "string", "x"),
            ],
            ["COB-150"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/required/child_missing_persistent.json",
            49,
            ["child"],
            (
                "Usage:\n  root child [flags]\n\nFlags:\n  -h, --help[=true|false]  "
                " help for child\n\nGlobal Flags:\n      --foo1 string   \n      --foo2"
                " string\n\n"
            ),
            'Error: required flag(s) "foo1", "foo2" not set\n',
            'required flag(s) "foo1", "foo2" not set',
            True,
            "",
            "root child",
            True,
            [],
            ["COB-150"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/required/help_skips_required.json",
            49,
            ["--help"],
            (
                "Usage:\n  root [flags]\n  root [command]\n\nAvailable Commands:\n "
                " child       \n  completion  Generate the autocompletion script for"
                " the specified shell\n  help        Help about any command\n  raw     "
                "    \n\nFlags:\n      --bar1 string         \n      --bar2 string     "
                "    \n      --foo1 string         \n      --foo2 string         \n "
                ' -h, --help[=true|false]   help for root\n\nUse "root [command]'
                ' --help" for more information about a command.\n'
            ),
            "",
            "",
            False,
            "",
            "root",
            True,
            [ChangedFlag("help", "bool", "true")],
            ["COB-083"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/required/missing_all.json",
            49,
            [],
            (
                "Usage:\n  root [flags]\n  root [command]\n\nAvailable Commands:\n "
                " child       \n  completion  Generate the autocompletion script for"
                " the specified shell\n  help        Help about any command\n  raw     "
                "    \n\nFlags:\n      --bar1 string         \n      --bar2 string     "
                "    \n      --foo1 string         \n      --foo2 string         \n "
                ' -h, --help[=true|false]   help for root\n\nUse "root [command]'
                ' --help" for more information about a command.\n\n'
            ),
            'Error: required flag(s) "bar1", "bar2", "foo1", "foo2" not set\n',
            'required flag(s) "bar1", "bar2", "foo1", "foo2" not set',
            True,
            "",
            "root",
            True,
            [],
            ["COB-150"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/required/missing_some.json",
            49,
            ["--foo1", "x", "--bar2=y"],
            (
                "Usage:\n  root [flags]\n  root [command]\n\nAvailable Commands:\n "
                " child       \n  completion  Generate the autocompletion script for"
                " the specified shell\n  help        Help about any command\n  raw     "
                "    \n\nFlags:\n      --bar1 string         \n      --bar2 string     "
                "    \n      --foo1 string         \n      --foo2 string         \n "
                ' -h, --help[=true|false]   help for root\n\nUse "root [command]'
                ' --help" for more information about a command.\n\n'
            ),
            'Error: required flag(s) "bar1", "foo2" not set\n',
            'required flag(s) "bar1", "foo2" not set',
            True,
            "",
            "root",
            True,
            [ChangedFlag("bar2", "string", "y"), ChangedFlag("foo1", "string", "x")],
            ["COB-150"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/required/raw_child_skips.json",
            49,
            ["raw", "--x"],
            'run: root raw args=["--x"]\n',
            "",
            "",
            False,
            "",
            "root raw",
            True,
            [],
            ["COB-118"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/silence-usage/loud.json",
            51,
            ["loud"],
            (
                "run: root loud args=[]\nUsage:\n  root loud [flags]\n\nFlags:\n  -h,"
                " --help[=true|false]   help for loud\n\n"
            ),
            "Error: boom\n",
            "boom",
            True,
            "",
            "root loud",
            True,
            [],
            ["COB-047", "COB-189"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/silence-usage/quiet.json",
            51,
            ["quiet"],
            (
                "run: root quiet args=[]\nUsage:\n  root quiet [flags]\n\nFlags:\n  -h,"
                " --help[=true|false]   help for quiet\n\n"
            ),
            "",
            "boom",
            True,
            "",
            "root quiet",
            True,
            [],
            ["COB-047"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/silence-usage/sub.json",
            51,
            ["sub"],
            "run: root sub args=[]\n",
            "Error: boom\n",
            "boom",
            True,
            "",
            "root sub",
            True,
            [],
            ["COB-047"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/silence/run_error.json",
            50,
            ["sub"],
            "run: root sub args=[]\n",
            "",
            "boom",
            True,
            "",
            "root sub",
            True,
            [],
            ["COB-047"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/silence/unknown.json",
            50,
            ["nope"],
            "",
            "",
            'unknown command "nope" for "root"',
            True,
            "",
            "root",
            True,
            [],
            ["COB-048"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/sorting-disabled/help.json",
            54,
            ["--help"],
            (
                "Usage:\n  root [flags]\n  root [command]\n\nAvailable Commands:\n "
                " middle      m\n  Zeta        Z\n  alpha       a\n  beta        b\n "
                " help        Help about any command\n  completion  Generate the"
                " autocompletion script for the specified shell\n\nFlags:\n  -h,"
                ' --help[=true|false]   help for root\n\nUse "root [command] --help"'
                " for more information about a command.\n"
            ),
            "",
            "",
            False,
            "",
            "root",
            True,
            [ChangedFlag("help", "bool", "true")],
            ["COB-024"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/sorting/help.json",
            53,
            ["--help"],
            (
                "Usage:\n  root [flags]\n  root [command]\n\nAvailable Commands:\n "
                " Zeta        Z\n  alpha       a\n  beta        b\n  completion "
                " Generate the autocompletion script for the specified shell\n  help   "
                "     Help about any command\n  middle      m\n\nFlags:\n  -h,"
                ' --help[=true|false]   help for root\n\nUse "root [command] --help"'
                " for more information about a command.\n"
            ),
            "",
            "",
            False,
            "",
            "root",
            True,
            [ChangedFlag("help", "bool", "true")],
            ["COB-024"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/suggest-disabled/typo_time.json",
            57,
            ["time"],
            "",
            (
                'Error: unknown command "time" for "root"\nRun \'root --help\' for'
                " usage.\n"
            ),
            'unknown command "time" for "root"',
            True,
            "",
            "root",
            True,
            [],
            ["COB-222"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/suggest-distance/deprecated_not_suggested.json",
            58,
            ["olf"],
            "",
            'Error: unknown command "olf" for "root"\nRun \'root --help\' for usage.\n',
            'unknown command "olf" for "root"',
            True,
            "",
            "root",
            True,
            [],
            ["COB-224"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/suggest-distance/help_not_suggested.json",
            58,
            ["hepl"],
            "",
            (
                'Error: unknown command "hepl" for "root"\nRun \'root --help\' for'
                " usage.\n"
            ),
            'unknown command "hepl" for "root"',
            True,
            "",
            "root",
            True,
            [],
            ["COB-224"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/suggest-distance/hidden_not_suggested.json",
            58,
            ["secrt"],
            "",
            (
                'Error: unknown command "secrt" for "root"\nRun \'root --help\' for'
                " usage.\n"
            ),
            'unknown command "secrt" for "root"',
            True,
            "",
            "root",
            True,
            [],
            ["COB-224"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/suggest-distance/topic_suggested.json",
            58,
            ["topik"],
            "",
            (
                'Error: unknown command "topik" for "root"\n\nDid you mean'
                " this?\n\ttimes\n\nRun 'root --help' for usage.\n"
            ),
            'unknown command "topik" for "root"\n\nDid you mean this?\n\ttimes\n',
            True,
            "",
            "root",
            True,
            [],
            ["COB-221"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/suggest-distance/typo_s.json",
            58,
            ["s"],
            "",
            (
                'Error: unknown command "s" for "root"\n\nDid you mean'
                " this?\n\ttimes\n\tstatus\n\nRun 'root --help' for usage.\n"
            ),
            'unknown command "s" for "root"\n\nDid you mean this?\n\ttimes\n\tstatus\n',
            True,
            "",
            "root",
            True,
            [],
            ["COB-221"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/suggest-distance/typo_xxxxx.json",
            58,
            ["stattimes"],
            "",
            (
                'Error: unknown command "stattimes" for "root"\n\nDid you mean'
                " this?\n\ttimes\n\tstatus\n\nRun 'root --help' for usage.\n"
            ),
            (
                'unknown command "stattimes" for "root"\n\nDid you mean'
                " this?\n\ttimes\n\tstatus\n"
            ),
            True,
            "",
            "root",
            True,
            [],
            ["COB-221", "COB-222"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/suggest/typo_TIMES.json",
            56,
            ["TIMES"],
            "",
            (
                'Error: unknown command "TIMES" for "root"\n\nDid you mean'
                " this?\n\ttimes\n\nRun 'root --help' for usage.\n"
            ),
            'unknown command "TIMES" for "root"\n\nDid you mean this?\n\ttimes\n',
            True,
            "",
            "root",
            True,
            [],
            ["COB-220", "COB-221", "COB-222", "COB-223"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/suggest/typo_counts.json",
            56,
            ["counts"],
            "",
            (
                'Error: unknown command "counts" for "root"\n\nDid you mean'
                " this?\n\ttimes\n\nRun 'root --help' for usage.\n"
            ),
            'unknown command "counts" for "root"\n\nDid you mean this?\n\ttimes\n',
            True,
            "",
            "root",
            True,
            [],
            ["COB-220", "COB-221", "COB-222", "COB-223"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/suggest/typo_foo.json",
            56,
            ["foo"],
            "",
            'Error: unknown command "foo" for "root"\nRun \'root --help\' for usage.\n',
            'unknown command "foo" for "root"',
            True,
            "",
            "root",
            True,
            [],
            ["COB-220", "COB-221", "COB-222", "COB-223"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/suggest/typo_ri.json",
            56,
            ["ri"],
            "",
            'Error: unknown command "ri" for "root"\nRun \'root --help\' for usage.\n',
            'unknown command "ri" for "root"',
            True,
            "",
            "root",
            True,
            [],
            ["COB-220", "COB-221", "COB-222", "COB-223"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/suggest/typo_rimes.json",
            56,
            ["rimes"],
            "",
            (
                'Error: unknown command "rimes" for "root"\n\nDid you mean'
                " this?\n\ttimes\n\nRun 'root --help' for usage.\n"
            ),
            'unknown command "rimes" for "root"\n\nDid you mean this?\n\ttimes\n',
            True,
            "",
            "root",
            True,
            [],
            ["COB-220", "COB-221", "COB-222", "COB-223"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/suggest/typo_t.json",
            56,
            ["t"],
            "",
            (
                'Error: unknown command "t" for "root"\n\nDid you mean'
                " this?\n\ttimes\n\nRun 'root --help' for usage.\n"
            ),
            'unknown command "t" for "root"\n\nDid you mean this?\n\ttimes\n',
            True,
            "",
            "root",
            True,
            [],
            ["COB-220", "COB-221", "COB-222", "COB-223"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/suggest/typo_ti.json",
            56,
            ["ti"],
            "",
            (
                'Error: unknown command "ti" for "root"\n\nDid you mean'
                " this?\n\ttimes\n\nRun 'root --help' for usage.\n"
            ),
            'unknown command "ti" for "root"\n\nDid you mean this?\n\ttimes\n',
            True,
            "",
            "root",
            True,
            [],
            ["COB-220", "COB-221", "COB-222", "COB-223"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/suggest/typo_tiems.json",
            56,
            ["tiems"],
            "",
            (
                'Error: unknown command "tiems" for "root"\n\nDid you mean'
                " this?\n\ttimes\n\nRun 'root --help' for usage.\n"
            ),
            'unknown command "tiems" for "root"\n\nDid you mean this?\n\ttimes\n',
            True,
            "",
            "root",
            True,
            [],
            ["COB-220", "COB-221", "COB-222", "COB-223"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/suggest/typo_time.json",
            56,
            ["time"],
            "",
            (
                'Error: unknown command "time" for "root"\n\nDid you mean'
                " this?\n\ttimes\n\nRun 'root --help' for usage.\n"
            ),
            'unknown command "time" for "root"\n\nDid you mean this?\n\ttimes\n',
            True,
            "",
            "root",
            True,
            [],
            ["COB-220", "COB-221", "COB-222", "COB-223"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/suggest/typo_timeS.json",
            56,
            ["timeS"],
            "",
            (
                'Error: unknown command "timeS" for "root"\n\nDid you mean'
                " this?\n\ttimes\n\nRun 'root --help' for usage.\n"
            ),
            'unknown command "timeS" for "root"\n\nDid you mean this?\n\ttimes\n',
            True,
            "",
            "root",
            True,
            [],
            ["COB-220", "COB-221", "COB-222", "COB-223"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/suggest/typo_timely.json",
            56,
            ["timely"],
            "",
            (
                'Error: unknown command "timely" for "root"\n\nDid you mean'
                " this?\n\ttimes\n\nRun 'root --help' for usage.\n"
            ),
            'unknown command "timely" for "root"\n\nDid you mean this?\n\ttimes\n',
            True,
            "",
            "root",
            True,
            [],
            ["COB-220", "COB-221", "COB-222", "COB-223"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/suggest/typo_timezone.json",
            56,
            ["timezone"],
            "",
            (
                'Error: unknown command "timezone" for "root"\nRun \'root --help\' for'
                " usage.\n"
            ),
            'unknown command "timezone" for "root"',
            True,
            "",
            "root",
            True,
            [],
            ["COB-220", "COB-221", "COB-222", "COB-223"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/suggest/typo_tims.json",
            56,
            ["tims"],
            "",
            (
                'Error: unknown command "tims" for "root"\n\nDid you mean'
                " this?\n\ttimes\n\nRun 'root --help' for usage.\n"
            ),
            'unknown command "tims" for "root"\n\nDid you mean this?\n\ttimes\n',
            True,
            "",
            "root",
            True,
            [],
            ["COB-220", "COB-221", "COB-222", "COB-223"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/traverse/bad_child_flag.json",
            61,
            ["child", "--nope"],
            (
                "Usage:\n  root child [flags]\n  root child [command]\n\nAvailable"
                " Commands:\n  grand       \n\nFlags:\n  -h, --help[=true|false]   help"
                ' for child\n  -i, --int int\n\nUse "root child [command] --help" for'
                " more information about a command.\n\n"
            ),
            "Error: unknown flag: --nope\n",
            "unknown flag: --nope",
            True,
            "",
            "root child",
            True,
            [],
            ["COB-070"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/traverse/bad_parent_flag.json",
            61,
            ["--nope", "child"],
            (
                "Usage:\n  root [flags]\n  root [command]\n\nAvailable Commands:\n "
                " child       \n  completion  Generate the autocompletion script for"
                " the specified shell\n  help        Help about any command\n\nFlags:\n"
                "  -f, --flag[=true|false]   \n  -h, --help[=true|false]   help for"
                ' root\n  -s, --str string\n\nUse "root [command] --help" for more'
                " information about a command.\n\n"
            ),
            "Error: unknown flag: --nope\n",
            "unknown flag: --nope",
            True,
            "",
            "root",
            True,
            [],
            ["COB-070"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/traverse/no_parent_flags.json",
            61,
            ["child", "x"],
            'run: root child args=["x"]\n',
            "",
            "",
            False,
            "",
            "root child",
            True,
            [],
            ["COB-070"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/traverse/parent_flags.json",
            61,
            ["--str", "ok", "child", "-i", "3"],
            "run: root child args=[]\n",
            "",
            "",
            False,
            "",
            "root child",
            True,
            [ChangedFlag("int", "int", "3")],
            ["COB-069", "COB-070"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/traverse/two_subcommands.json",
            61,
            ["-f", "child", "grand"],
            "run: root child grand args=[]\n",
            "",
            "",
            False,
            "",
            "root child grand",
            True,
            [],
            ["COB-070"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/unknownflag/case01.json",
            63,
            ["--namespace", "foo", "--unknown", "child", "--bar"],
            (
                "Usage:\n  root [flags]\n  root [command]\n\nAvailable Commands:\n "
                " child       \n  completion  Generate the autocompletion script for"
                " the specified shell\n  help        Help about any command\n\nFlags:\n"
                "  -h, --help[=true|false]   help for root\n      --namespace string   "
                ' a string flag\n\nUse "root [command] --help" for more information'
                " about a command.\n\n"
            ),
            "Error: unknown flag: --unknown\n",
            "unknown flag: --unknown",
            True,
            "",
            "root",
            True,
            [ChangedFlag("namespace", "string", "foo")],
            ["COB-075"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/unknownflag/case02.json",
            63,
            ["--namespace", "foo", "child", "--unknown", "--bar"],
            (
                "Usage:\n  root child [flags]\n\nFlags:\n      --bar[=true|false]    a"
                " boolean flag\n  -h, --help[=true|false]   help for child\n\nGlobal"
                " Flags:\n      --namespace string   a string flag\n\n"
            ),
            "Error: unknown flag: --unknown\n",
            "unknown flag: --unknown",
            True,
            "",
            "root child",
            True,
            [ChangedFlag("namespace", "string", "foo")],
            ["COB-075"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/unknownflag/case03.json",
            63,
            ["--namespace", "foo", "child", "--bar", "--unknown"],
            (
                "Usage:\n  root child [flags]\n\nFlags:\n      --bar[=true|false]    a"
                " boolean flag\n  -h, --help[=true|false]   help for child\n\nGlobal"
                " Flags:\n      --namespace string   a string flag\n\n"
            ),
            "Error: unknown flag: --unknown\n",
            "unknown flag: --unknown",
            True,
            "",
            "root child",
            True,
            [
                ChangedFlag("bar", "bool", "true"),
                ChangedFlag("namespace", "string", "foo"),
            ],
            ["COB-075"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/unknownflag/case04.json",
            63,
            ["--unknown", "--namespace=foo", "child", "--bar"],
            (
                "Usage:\n  root child [flags]\n\nFlags:\n      --bar[=true|false]    a"
                " boolean flag\n  -h, --help[=true|false]   help for child\n\nGlobal"
                " Flags:\n      --namespace string   a string flag\n\n"
            ),
            "Error: unknown flag: --unknown\n",
            "unknown flag: --unknown",
            True,
            "",
            "root child",
            True,
            [],
            ["COB-075"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/unknownflag/case05.json",
            63,
            ["--namespace=foo", "--unknown", "child", "--bar"],
            (
                "Usage:\n  root [flags]\n  root [command]\n\nAvailable Commands:\n "
                " child       \n  completion  Generate the autocompletion script for"
                " the specified shell\n  help        Help about any command\n\nFlags:\n"
                "  -h, --help[=true|false]   help for root\n      --namespace string   "
                ' a string flag\n\nUse "root [command] --help" for more information'
                " about a command.\n\n"
            ),
            "Error: unknown flag: --unknown\n",
            "unknown flag: --unknown",
            True,
            "",
            "root",
            True,
            [ChangedFlag("namespace", "string", "foo")],
            ["COB-075"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/unknownflag/case06.json",
            63,
            ["--namespace=foo", "child", "--unknown", "--bar"],
            (
                "Usage:\n  root child [flags]\n\nFlags:\n      --bar[=true|false]    a"
                " boolean flag\n  -h, --help[=true|false]   help for child\n\nGlobal"
                " Flags:\n      --namespace string   a string flag\n\n"
            ),
            "Error: unknown flag: --unknown\n",
            "unknown flag: --unknown",
            True,
            "",
            "root child",
            True,
            [ChangedFlag("namespace", "string", "foo")],
            ["COB-075"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/unknownflag/case07.json",
            63,
            ["--namespace=foo", "child", "--bar", "--unknown"],
            (
                "Usage:\n  root child [flags]\n\nFlags:\n      --bar[=true|false]    a"
                " boolean flag\n  -h, --help[=true|false]   help for child\n\nGlobal"
                " Flags:\n      --namespace string   a string flag\n\n"
            ),
            "Error: unknown flag: --unknown\n",
            "unknown flag: --unknown",
            True,
            "",
            "root child",
            True,
            [
                ChangedFlag("bar", "bool", "true"),
                ChangedFlag("namespace", "string", "foo"),
            ],
            ["COB-075"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/unknownflag/case08.json",
            63,
            ["--unknown", "--namespace=foo", "child", "--bar=true"],
            (
                "Usage:\n  root child [flags]\n\nFlags:\n      --bar[=true|false]    a"
                " boolean flag\n  -h, --help[=true|false]   help for child\n\nGlobal"
                " Flags:\n      --namespace string   a string flag\n\n"
            ),
            "Error: unknown flag: --unknown\n",
            "unknown flag: --unknown",
            True,
            "",
            "root child",
            True,
            [],
            ["COB-075"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/unknownflag/case09.json",
            63,
            ["--namespace=foo", "--unknown", "child", "--bar=true"],
            (
                "Usage:\n  root [flags]\n  root [command]\n\nAvailable Commands:\n "
                " child       \n  completion  Generate the autocompletion script for"
                " the specified shell\n  help        Help about any command\n\nFlags:\n"
                "  -h, --help[=true|false]   help for root\n      --namespace string   "
                ' a string flag\n\nUse "root [command] --help" for more information'
                " about a command.\n\n"
            ),
            "Error: unknown flag: --unknown\n",
            "unknown flag: --unknown",
            True,
            "",
            "root",
            True,
            [ChangedFlag("namespace", "string", "foo")],
            ["COB-075"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/unknownflag/case10.json",
            63,
            ["--namespace=foo", "child", "--unknown", "--bar=true"],
            (
                "Usage:\n  root child [flags]\n\nFlags:\n      --bar[=true|false]    a"
                " boolean flag\n  -h, --help[=true|false]   help for child\n\nGlobal"
                " Flags:\n      --namespace string   a string flag\n\n"
            ),
            "Error: unknown flag: --unknown\n",
            "unknown flag: --unknown",
            True,
            "",
            "root child",
            True,
            [ChangedFlag("namespace", "string", "foo")],
            ["COB-075"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/unknownflag/case11.json",
            63,
            ["--namespace=foo", "child", "--bar=true", "--unknown"],
            (
                "Usage:\n  root child [flags]\n\nFlags:\n      --bar[=true|false]    a"
                " boolean flag\n  -h, --help[=true|false]   help for child\n\nGlobal"
                " Flags:\n      --namespace string   a string flag\n\n"
            ),
            "Error: unknown flag: --unknown\n",
            "unknown flag: --unknown",
            True,
            "",
            "root child",
            True,
            [
                ChangedFlag("bar", "bool", "true"),
                ChangedFlag("namespace", "string", "foo"),
            ],
            ["COB-075"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/unknownflag/version_before_sub_no_version.json",
            63,
            ["--version", "child"],
            (
                "Usage:\n  root [flags]\n  root [command]\n\nAvailable Commands:\n "
                " child       \n  completion  Generate the autocompletion script for"
                " the specified shell\n  help        Help about any command\n\nFlags:\n"
                "  -h, --help[=true|false]   help for root\n      --namespace string   "
                ' a string flag\n\nUse "root [command] --help" for more information'
                " about a command.\n\n"
            ),
            "Error: unknown flag: --version\n",
            "unknown flag: --version",
            True,
            "",
            "root",
            True,
            [],
            ["COB-111"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/valid-args/alias_invalid.json",
            64,
            ["po"],
            (
                "Usage:\n  root [flags]\n\nFlags:\n  -h, --help[=true|false]   help for"
                " root\n\n"
            ),
            'Error: invalid argument "po" for "root"\n',
            'invalid argument "po" for "root"',
            True,
            "",
            "root",
            True,
            [],
            ["COB-133"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/valid-args/valid.json",
            64,
            ["pod"],
            'run: root args=["pod"]\n',
            "",
            "",
            False,
            "",
            "root",
            True,
            [],
            ["COB-003", "COB-133"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/version-empty-name/help.json",
            67,
            ["--help"],
            (
                "Usage:\n   [flags]\n\nFlags:\n  -h, --help[=true|false]      help for"
                " this command\n  -v, --version[=true|false]   version for this"
                " command\n"
            ),
            "",
            "",
            False,
            "",
            "",
            True,
            [ChangedFlag("help", "bool", "true")],
            ["COB-107", "COB-109"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/version-nonbool/help.json",
            68,
            ["--help", "x"],
            (
                '"help" flag declared as non-bool. Please correct your code\nUsage:\n '
                " root [flags]\n\nFlags:\n      --help string      string help flag\n  "
                "    --version string   string version flag\n\n"
            ),
            "Error: trying to get bool value of flag of type string\n",
            "trying to get bool value of flag of type string",
            True,
            "",
            "root",
            True,
            [ChangedFlag("help", "string", "x")],
            ["COB-083"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/version-nonbool/run.json",
            68,
            ["a"],
            (
                '"help" flag declared as non-bool. Please correct your code\nUsage:\n '
                " root [flags]\n\nFlags:\n      --help string      string help flag\n  "
                "    --version string   string version flag\n\n"
            ),
            "Error: trying to get bool value of flag of type string\n",
            "trying to get bool value of flag of type string",
            True,
            "",
            "root",
            True,
            [],
            ["COB-083"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/version-nonbool/version.json",
            68,
            ["--version", "x"],
            (
                '"help" flag declared as non-bool. Please correct your code\nUsage:\n '
                " root [flags]\n\nFlags:\n      --help string      string help flag\n  "
                "    --version string   string version flag\n\n"
            ),
            "Error: trying to get bool value of flag of type string\n",
            "trying to get bool value of flag of type string",
            True,
            "",
            "root",
            True,
            [ChangedFlag("version", "string", "x")],
            ["COB-084"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/version-short-taken/help.json",
            69,
            ["--help"],
            (
                "Usage:\n  root [flags]\n\nFlags:\n  -h, --help[=true|false]      help"
                " for root\n  -v, --verbose[=true|false]   verbose\n     "
                " --version[=true|false]   version for root\n"
            ),
            "",
            "",
            False,
            "",
            "root",
            True,
            [ChangedFlag("help", "bool", "true")],
            ["COB-109"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/version-short-taken/long.json",
            69,
            ["--version"],
            "root version 1.0.0\n",
            "",
            "",
            False,
            "",
            "root",
            True,
            [ChangedFlag("version", "bool", "true")],
            ["COB-109"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/version-short-taken/short_is_verbose.json",
            69,
            ["-v"],
            "run: root args=[]\n",
            "",
            "",
            False,
            "",
            "root",
            True,
            [ChangedFlag("verbose", "bool", "true")],
            ["COB-109"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/version-user-flag/help.json",
            71,
            ["--help"],
            (
                "Usage:\n  root [flags]\n\nFlags:\n  -h, --help[=true|false]      help"
                " for root\n      --version[=true|false]   user version flag\n"
            ),
            "",
            "",
            False,
            "",
            "root",
            True,
            [ChangedFlag("help", "bool", "true")],
            ["COB-109"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/version-user-flag/long.json",
            71,
            ["--version"],
            "root version 1.0.0\n",
            "",
            "",
            False,
            "",
            "root",
            True,
            [ChangedFlag("version", "bool", "true")],
            ["COB-084"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/version-user-flag/short.json",
            71,
            ["-v"],
            (
                "Usage:\n  root [flags]\n\nFlags:\n  -h, --help[=true|false]      help"
                " for root\n      --version[=true|false]   user version flag\n\n"
            ),
            "Error: unknown shorthand flag: 'v' in -v\n",
            "unknown shorthand flag: 'v' in -v",
            True,
            "",
            "root",
            True,
            [],
            ["COB-109"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/version/help.json",
            66,
            ["--help"],
            (
                "Usage:\n  root [flags]\n  root [command]\n\nAvailable Commands:\n "
                " completion  Generate the autocompletion script for the specified"
                " shell\n  help        Help about any command\n  sub         \n  vsub  "
                "      \n\nFlags:\n  -h, --help[=true|false]      help for root\n  -v,"
                ' --version[=true|false]   version for root\n\nUse "root [command]'
                ' --help" for more information about a command.\n'
            ),
            "",
            "",
            False,
            "",
            "root",
            True,
            [ChangedFlag("help", "bool", "true")],
            ["COB-188"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/version/help_cmd.json",
            66,
            ["help"],
            (
                "Usage:\n  root [flags]\n  root [command]\n\nAvailable Commands:\n "
                " completion  Generate the autocompletion script for the specified"
                " shell\n  help        Help about any command\n  sub         \n  vsub  "
                "      \n\nFlags:\n  -h, --help[=true|false]      help for root\n  -v,"
                ' --version[=true|false]   version for root\n\nUse "root [command]'
                ' --help" for more information about a command.\n'
            ),
            "",
            "",
            False,
            "",
            "root help",
            True,
            [],
            ["COB-188"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/version/long.json",
            66,
            ["--version"],
            "root version 1.0.0\n",
            "",
            "",
            False,
            "",
            "root",
            True,
            [ChangedFlag("version", "bool", "true")],
            ["COB-084", "COB-190"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/version/short.json",
            66,
            ["-v"],
            "root version 1.0.0\n",
            "",
            "",
            False,
            "",
            "root",
            True,
            [ChangedFlag("version", "bool", "true")],
            ["COB-084", "COB-109"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/version/short_version_before_sub.json",
            66,
            ["-v", "sub"],
            "root version 1.0.0\n",
            "",
            "",
            False,
            "",
            "root",
            True,
            [ChangedFlag("version", "bool", "true")],
            ["COB-075"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/version/sub_short_version_unknown.json",
            66,
            ["sub", "-v"],
            (
                "Usage:\n  root sub [flags]\n\nFlags:\n  -h, --help[=true|false]   help"
                " for sub\n\n"
            ),
            "Error: unknown shorthand flag: 'v' in -v\n",
            "unknown shorthand flag: 'v' in -v",
            True,
            "",
            "root sub",
            True,
            [],
            ["COB-110"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/version/sub_version_unknown.json",
            66,
            ["sub", "--version"],
            (
                "Usage:\n  root sub [flags]\n\nFlags:\n  -h, --help[=true|false]   help"
                " for sub\n\n"
            ),
            "Error: unknown flag: --version\n",
            "unknown flag: --version",
            True,
            "",
            "root sub",
            True,
            [],
            ["COB-110"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/version/vsub_help.json",
            66,
            ["vsub", "--help"],
            (
                "Usage:\n  root vsub [flags]\n\nFlags:\n  -h, --help[=true|false]     "
                " help for vsub\n  -v, --version[=true|false]   version for vsub\n"
            ),
            "",
            "",
            False,
            "",
            "root vsub",
            True,
            [ChangedFlag("help", "bool", "true")],
            ["COB-109"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/version/vsub_version.json",
            66,
            ["vsub", "--version"],
            "vsub version 2.0\n",
            "",
            "",
            False,
            "",
            "root vsub",
            True,
            [ChangedFlag("version", "bool", "true")],
            ["COB-109"],
            [],
        )
    )
    out.append(
        ExecCase(
            "exec/version/with_arg.json",
            66,
            ["--version", "arg1"],
            "root version 1.0.0\n",
            "",
            "",
            False,
            "",
            "root",
            True,
            [ChangedFlag("version", "bool", "true")],
            ["COB-084"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/alias_one.json",
            3,
            ["__complete", "one", ""],
            "alpha\tA desc\nbeta\tB desc\ngamma\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-064", "COB-289"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/completion_bash_dash.json",
            3,
            ["__complete", "completion", "bash", "-"],
            (
                "--pbool\tpersistent bool\n--pflag\tpersistent flag\n-p\tpersistent"
                " flag\n--help\thelp for bash\n-h\thelp for"
                " bash\n--no-descriptions\tdisable completion descriptions\n:4\n"
            ),
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-264"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/completion_bash_empty.json",
            3,
            ["__complete", "completion", "bash", ""],
            ":4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-263"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/completion_empty.json",
            3,
            ["__complete", "completion", ""],
            (
                "bash\tGenerate the autocompletion script for bash\nfish\tGenerate the"
                " autocompletion script for fish\npowershell\tGenerate the"
                " autocompletion script for powershell\nzsh\tGenerate the"
                " autocompletion script for zsh\n:4\n"
            ),
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-262"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/directive_0.json",
            3,
            ["__complete", "d0", ""],
            "x\tdesc x\n:0\n",
            "Completion ended with directive: ShellCompDirectiveDefault\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/directive_1.json",
            3,
            ["__complete", "d1", ""],
            "x\tdesc x\n:1\n",
            "Completion ended with directive: ShellCompDirectiveError\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/directive_16.json",
            3,
            ["__complete", "d16", ""],
            "x\tdesc x\n:16\n",
            "Completion ended with directive: ShellCompDirectiveFilterDirs\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/directive_2.json",
            3,
            ["__complete", "d2", ""],
            "x\tdesc x\n:2\n",
            "Completion ended with directive: ShellCompDirectiveNoSpace\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/directive_32.json",
            3,
            ["__complete", "d32", ""],
            "x\tdesc x\n:32\n",
            "Completion ended with directive: ShellCompDirectiveKeepOrder\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/directive_4.json",
            3,
            ["__complete", "d4", ""],
            "x\tdesc x\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/directive_6.json",
            3,
            ["__complete", "d6", ""],
            "x\tdesc x\n:6\n",
            (
                "Completion ended with directive: ShellCompDirectiveNoSpace,"
                " ShellCompDirectiveNoFileComp\n"
            ),
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/directive_63.json",
            3,
            ["__complete", "d63", ""],
            "x\tdesc x\n:63\n",
            (
                "Completion ended with directive: ShellCompDirectiveError,"
                " ShellCompDirectiveNoSpace, ShellCompDirectiveNoFileComp,"
                " ShellCompDirectiveFilterFileExt, ShellCompDirectiveFilterDirs,"
                " ShellCompDirectiveKeepOrder\n"
            ),
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/directive_64.json",
            3,
            ["__complete", "d64", ""],
            "x\tdesc x\n:64\n",
            (
                "Completion ended with directive: ERROR: unexpected ShellCompDirective"
                " value: 64\n"
            ),
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/directive_8.json",
            3,
            ["__complete", "d8", ""],
            "x\tdesc x\n:8\n",
            "Completion ended with directive: ShellCompDirectiveFilterFileExt\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/echo_args.json",
            3,
            ["__complete", "echo", "a", "b", ""],
            'args=["a","b"] to_complete=""\n:0\n',
            "Completion ended with directive: ShellCompDirectiveDefault\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-286", "COB-291"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/echo_bad_flag_parse.json",
            3,
            ["__complete", "echo", "--str"],
            "--str\ta string\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-284"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/echo_flag_value_no_fn.json",
            3,
            ["__complete", "echo", "-s", ""],
            ":0\n",
            "Completion ended with directive: ShellCompDirectiveDefault\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-283", "COB-291"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/echo_flags_names.json",
            3,
            ["__complete", "echo", "-"],
            (
                "--pbool\tpersistent bool\n--pflag\tpersistent flag\n-p\tpersistent"
                " flag\n--bool\ta bool\n-b\ta bool\n--help\thelp for echo\n-h\thelp for"
                " echo\n--str\ta string\n-s\ta string\n:4\n"
            ),
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-288"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/echo_persistent_short_value.json",
            3,
            ["__complete", "echo", "-p", ""],
            "red\tthe colour red\ngreen\nblue\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-283"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/echo_persistent_value.json",
            3,
            ["__complete", "echo", "--pflag", "g"],
            "green\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-283", "COB-291"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/echo_with_flags.json",
            3,
            ["__complete", "echo", "-s", "x", "-b", "a", "pre"],
            'args=["a"] to_complete="pre"\n:0\n',
            "Completion ended with directive: ShellCompDirectiveDefault\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-286"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/empty.json",
            3,
            ["__complete", ""],
            (
                "completion\tGenerate the autocompletion script for the specified"
                " shell\nd0\tdirective 0\nd1\tdirective 1\nd16\tdirective"
                " 16\nd2\tdirective 2\nd32\tdirective 32\nd4\tdirective"
                " 4\nd6\tdirective 6\nd63\tdirective 63\nd64\tdirective"
                " 64\nd8\tdirective 8\necho\tEcho args\nfgroups\tFlag"
                " groups\nfirst\tFirst command\nhelp\tHelp about any"
                " command\nmulti\tShorthand clusters\nnested\tNested"
                " parent\nnoparse\tNo flag parsing\npositional\tNo subcommands after"
                " args\nsecond\tSecond command\n:4\n"
            ),
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-281", "COB-289", "COB-294"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/env_cobra_active_help_0.json",
            3,
            ["__complete", "second", ""],
            "--count\thow many\napple\tfruit\nbanana\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-321"],
            ["COBRA_ACTIVE_HELP=0"],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/env_cobra_descriptions_0.json",
            3,
            ["__complete", "first", ""],
            "alpha\nbeta\ngamma\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-322"],
            ["COBRA_COMPLETION_DESCRIPTIONS=0"],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/env_descriptions_invalid.json",
            3,
            ["__complete", "first", ""],
            "alpha\tA desc\nbeta\tB desc\ngamma\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292"],
            ["PROG_COMPLETION_DESCRIPTIONS=nah"],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/env_prog_active_help_0.json",
            3,
            ["__complete", "second", ""],
            "--count\thow many\napple\tfruit\nbanana\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-321", "COB-322"],
            ["PROG_ACTIVE_HELP=0"],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/env_prog_active_help_1_cobra_0.json",
            3,
            ["__complete", "second", ""],
            "--count\thow many\napple\tfruit\nbanana\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-321"],
            ["COBRA_ACTIVE_HELP=0", "PROG_ACTIVE_HELP=1"],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/env_prog_descriptions_false.json",
            3,
            ["__complete", "first", ""],
            "alpha\nbeta\ngamma\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-322"],
            ["PROG_COMPLETION_DESCRIPTIONS=false"],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/env_prog_descriptions_true_cobra_false.json",
            3,
            ["__complete", "first", ""],
            "alpha\tA desc\nbeta\tB desc\ngamma\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-322"],
            [
                "COBRA_COMPLETION_DESCRIPTIONS=false",
                "PROG_COMPLETION_DESCRIPTIONS=true",
            ],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/f.json",
            3,
            ["__complete", "f"],
            "fgroups\tFlag groups\nfirst\tFirst command\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-289"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/fgroups_exclusive.json",
            3,
            ["__complete", "fgroups", "--xa", "x", "--"],
            "--oa\toa\n--ob\tob\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-158"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/fgroups_names.json",
            3,
            ["__complete", "fgroups", "-"],
            "--oa\toa\n--ob\tob\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-158", "COB-298"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/fgroups_one_required_set.json",
            3,
            ["__complete", "fgroups", "--oa", "x", "-"],
            (
                "--pbool\tpersistent bool\n--pflag\tpersistent flag\n-p\tpersistent"
                " flag\n--help\thelp for fgroups\n-h\thelp for"
                " fgroups\n--ob\tob\n--ra\tra\n--rb\trb\n--xa\txa\n--xb\txb\n:4\n"
            ),
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-158"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/fgroups_required_together.json",
            3,
            ["__complete", "fgroups", "--ra", "x", "-"],
            "--oa\toa\n--ob\tob\n--rb\trb\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-158"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/first_a.json",
            3,
            ["__complete", "first", "a"],
            "alpha\tA desc\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-289"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/first_arg_alias.json",
            3,
            ["__complete", "first", "d"],
            "delta\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-289"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/first_empty.json",
            3,
            ["__complete", "first", ""],
            "alpha\tA desc\nbeta\tB desc\ngamma\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-289"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/first_second_arg.json",
            3,
            ["__complete", "first", "alpha", ""],
            ":0\n",
            "Completion ended with directive: ShellCompDirectiveDefault\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-289"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/help_empty.json",
            3,
            ["__complete", "help", ""],
            (
                "completion\tGenerate the autocompletion script for the specified"
                " shell\nd0\tdirective 0\nd1\tdirective 1\nd16\tdirective"
                " 16\nd2\tdirective 2\nd32\tdirective 32\nd4\tdirective"
                " 4\nd6\tdirective 6\nd63\tdirective 63\nd64\tdirective"
                " 64\nd8\tdirective 8\necho\tEcho args\nfgroups\tFlag"
                " groups\nfirst\tFirst command\nhelp\tHelp about any"
                " command\nmulti\tShorthand clusters\nnested\tNested"
                " parent\nnoparse\tNo flag parsing\npositional\tNo subcommands after"
                " args\nsecond\tSecond command\n:4\n"
            ),
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-250"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/help_help.json",
            3,
            ["__complete", "help", "help", ""],
            ":4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-250"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/help_n.json",
            3,
            ["__complete", "help", "n"],
            "nested\tNested parent\nnoparse\tNo flag parsing\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-250"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/help_nested.json",
            3,
            ["__complete", "help", "nested", ""],
            "leaf1\tLeaf one\nleaf2\tLeaf two\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-250"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/help_unknown.json",
            3,
            ["__complete", "help", "nope", ""],
            ":4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-250"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/hidden_still_completes_args.json",
            3,
            ["__complete", "hidden", ""],
            ":0\n",
            "Completion ended with directive: ShellCompDirectiveDefault\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-294"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/multi_cluster_equals.json",
            3,
            ["__complete", "multi", "-asd="],
            "d1\nd2\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-298"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/multi_cluster_value.json",
            3,
            ["__complete", "multi", "-asd", ""],
            "d1\nd2\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-298"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/multi_names.json",
            3,
            ["__complete", "multi", "-"],
            (
                "--pbool\tpersistent bool\n--pflag\tpersistent flag\n-p\tpersistent"
                " flag\n--aaa\ta\n-a\ta\n--ddd\td\n-d\td\n--help\thelp for"
                " multi\n-h\thelp for multi\n--sss\ts\n-s\ts\n:4\n"
            ),
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-298"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/nested_empty.json",
            3,
            ["__complete", "nested", ""],
            "leaf1\tLeaf one\nleaf2\tLeaf two\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-289"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/nested_leaf.json",
            3,
            ["__complete", "nested", "leaf1", ""],
            ":0\n",
            "Completion ended with directive: ShellCompDirectiveDefault\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-289"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/nodesc-empty.json",
            3,
            ["__completeNoDesc", ""],
            "completion\nd0\nd1\nd16\nd2\nd32\nd4\nd6\nd63\nd64\nd8\necho\nfgroups\nfirst\nhelp\nmulti\nnested\nnoparse\npositional\nsecond\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/nodesc-first_empty.json",
            3,
            ["__completeNoDesc", "first", ""],
            "alpha\nbeta\ngamma\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/nodesc-second_dash.json",
            3,
            ["__completeNoDesc", "second", "-"],
            "--count\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/noparse_dash.json",
            3,
            ["__complete", "noparse", "-"],
            (
                "--pbool\tpersistent bool\n--pflag\tpersistent flag\n-p\tpersistent"
                ' flag\nargs=[] to_complete="-"\n:0\n'
            ),
            "Completion ended with directive: ShellCompDirectiveDefault\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-288"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/noparse_flags.json",
            3,
            ["__complete", "noparse", "--x", "y", ""],
            'args=["--x","y"] to_complete=""\n:0\n',
            "Completion ended with directive: ShellCompDirectiveDefault\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-283", "COB-286"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/positional_after_arg.json",
            3,
            ["__complete", "positional", "x", ""],
            ":0\n",
            "Completion ended with directive: ShellCompDirectiveDefault\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-295"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/positional_after_local_flag.json",
            3,
            ["__complete", "positional", "--loc", ""],
            ":0\n",
            "Completion ended with directive: ShellCompDirectiveDefault\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-295"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/positional_sub.json",
            3,
            ["__complete", "positional", ""],
            "inner\tInner\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-289"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/root_flag_names.json",
            3,
            ["__complete", "-"],
            (
                "--help\thelp for prog\n-h\thelp for prog\n--pbool\tpersistent"
                " bool\n--pflag\tpersistent flag\n-p\tpersistent flag\n--rlocal\troot"
                " local\n:4\n"
            ),
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-288"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/root_flag_names_dd.json",
            3,
            ["__complete", "--"],
            (
                "--help\thelp for prog\n--pbool\tpersistent bool\n--pflag\tpersistent"
                " flag\n--rlocal\troot local\n:4\n"
            ),
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-288"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/root_flag_value.json",
            3,
            ["__complete", "--pflag", ""],
            "red\tthe colour red\ngreen\nblue\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-283"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/root_local_flag_then_empty.json",
            3,
            ["__complete", "--rlocal", "x", ""],
            ":0\n",
            "Completion ended with directive: ShellCompDirectiveDefault\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-289", "COB-295"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/root_persistent_flag_then_empty.json",
            3,
            ["__complete", "--pbool", ""],
            (
                "completion\tGenerate the autocompletion script for the specified"
                " shell\nd0\tdirective 0\nd1\tdirective 1\nd16\tdirective"
                " 16\nd2\tdirective 2\nd32\tdirective 32\nd4\tdirective"
                " 4\nd6\tdirective 6\nd63\tdirective 63\nd64\tdirective"
                " 64\nd8\tdirective 8\necho\tEcho args\nfgroups\tFlag"
                " groups\nfirst\tFirst command\nhelp\tHelp about any"
                " command\nmulti\tShorthand clusters\nnested\tNested"
                " parent\nnoparse\tNo flag parsing\npositional\tNo subcommands after"
                " args\nsecond\tSecond command\n:4\n"
            ),
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [ChangedFlag("pbool", "bool", "true")],
            ["COB-280", "COB-292", "COB-289"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/s.json",
            3,
            ["__complete", "s"],
            "second\tSecond command\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-289"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/second_a.json",
            3,
            ["__complete", "second", "a"],
            "apple\tfruit\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-291"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/second_after_dashdash.json",
            3,
            ["__complete", "second", "--", "--m"],
            ":4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-284"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/second_after_dashdash_value.json",
            3,
            ["__complete", "second", "--", "--mode", ""],
            "apple\tfruit\nbanana\n_activeHelp_ pick a fruit\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-284"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/second_anyfile.json",
            3,
            ["__complete", "second", "--anyfile", ""],
            ":0\n",
            "Completion ended with directive: ShellCompDirectiveDefault\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-287"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/second_cluster_mode.json",
            3,
            ["__complete", "second", "-vm", ""],
            "fast\tquick mode\nslow\tslow mode\n_activeHelp_ choose a mode\n:36\n",
            (
                "Completion ended with directive: ShellCompDirectiveNoFileComp,"
                " ShellCompDirectiveKeepOrder\n"
            ),
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-283"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/second_cluster_mode_equals.json",
            3,
            ["__complete", "second", "-vlm=f"],
            "fast\tquick mode\n:36\n",
            (
                "Completion ended with directive: ShellCompDirectiveNoFileComp,"
                " ShellCompDirectiveKeepOrder\n"
            ),
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-283"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/second_dash.json",
            3,
            ["__complete", "second", "-"],
            "--count\thow many\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-288", "COB-290"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/second_dash_count_set.json",
            3,
            ["__complete", "second", "--count", "1", "-"],
            (
                "--pbool\tpersistent bool\n--pflag\tpersistent flag\n-p\tpersistent"
                " flag\n--anyfile\tany file\n--dir\ta directory\n--file\tinput"
                " file\n-f\tinput file\n--help\thelp for second\n-h\thelp for"
                " second\n--level\tlevel\n-l\tlevel\n--mode\tthe mode\n-m\tthe"
                " mode\n--opt\toptional value\n-o\toptional"
                " value\n--tags\ttags\n--verbose\tverbose\n-v\tverbose\n:4\n"
            ),
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-288"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/second_dashdash.json",
            3,
            ["__complete", "second", "--"],
            "--count\thow many\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-288", "COB-290"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/second_dashdash_count_set.json",
            3,
            ["__complete", "second", "--count", "1", "--"],
            (
                "--pbool\tpersistent bool\n--pflag\tpersistent flag\n--anyfile\tany"
                " file\n--dir\ta directory\n--file\tinput file\n--help\thelp for"
                " second\n--level\tlevel\n--mode\tthe mode\n--opt\toptional"
                " value\n--tags\ttags\n--verbose\tverbose\n:4\n"
            ),
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-288"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/second_dir.json",
            3,
            ["__complete", "second", "--dir", ""],
            ":16\n",
            "Completion ended with directive: ShellCompDirectiveFilterDirs\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-287"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/second_empty.json",
            3,
            ["__complete", "second", ""],
            "--count\thow many\napple\tfruit\nbanana\n_activeHelp_ pick a fruit\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-291", "COB-320"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/second_file.json",
            3,
            ["__complete", "second", "--file", ""],
            "yaml\njson\n:8\n",
            "Completion ended with directive: ShellCompDirectiveFilterFileExt\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-287"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/second_flag_prefix_ta.json",
            3,
            ["__complete", "second", "--count", "1", "--ta"],
            "--tags\ttags\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-288"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/second_help_set.json",
            3,
            ["__complete", "second", "--help", ""],
            ":4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-285"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/second_mode_equals.json",
            3,
            ["__complete", "second", "--mode=f"],
            "fast\tquick mode\n:36\n",
            (
                "Completion ended with directive: ShellCompDirectiveNoFileComp,"
                " ShellCompDirectiveKeepOrder\n"
            ),
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-283"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/second_mode_short.json",
            3,
            ["__complete", "second", "-m", ""],
            "fast\tquick mode\nslow\tslow mode\n_activeHelp_ choose a mode\n:36\n",
            (
                "Completion ended with directive: ShellCompDirectiveNoFileComp,"
                " ShellCompDirectiveKeepOrder\n"
            ),
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-283"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/second_mode_short_equals.json",
            3,
            ["__complete", "second", "-m=s"],
            "slow\tslow mode\n:36\n",
            (
                "Completion ended with directive: ShellCompDirectiveNoFileComp,"
                " ShellCompDirectiveKeepOrder\n"
            ),
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-283"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/second_mode_value.json",
            3,
            ["__complete", "second", "--mode", ""],
            "fast\tquick mode\nslow\tslow mode\n_activeHelp_ choose a mode\n:36\n",
            (
                "Completion ended with directive: ShellCompDirectiveNoFileComp,"
                " ShellCompDirectiveKeepOrder\n"
            ),
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-283", "COB-291"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/second_mode_value_f.json",
            3,
            ["__complete", "second", "--mode", "f"],
            "fast\tquick mode\n:36\n",
            (
                "Completion ended with directive: ShellCompDirectiveNoFileComp,"
                " ShellCompDirectiveKeepOrder\n"
            ),
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-283", "COB-291"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/second_opt_equals.json",
            3,
            ["__complete", "second", "--opt="],
            "yes\nno\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-283"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/second_opt_noopt.json",
            3,
            ["__complete", "second", "--opt", ""],
            "--count\thow many\napple\tfruit\nbanana\n_activeHelp_ pick a fruit\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-283"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/second_short_opt_noopt.json",
            3,
            ["__complete", "second", "-o", ""],
            "--count\thow many\napple\tfruit\nbanana\n_activeHelp_ pick a fruit\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-283"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/second_tags_repeat.json",
            3,
            ["__complete", "second", "--count", "1", "--tags", "a", "--t"],
            "--tags\ttags\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-288"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/second_unknown_flag.json",
            3,
            ["__complete", "second", "--nope", ""],
            ":0\n",
            "Completion ended with directive: ShellCompDirectiveDefault\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-283"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/second_unknown_flag_equals.json",
            3,
            ["__complete", "second", "--nope="],
            ":0\n",
            "Completion ended with directive: ShellCompDirectiveDefault\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-283"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/second_verbose_then_arg.json",
            3,
            ["__complete", "second", "-v", ""],
            "--count\thow many\napple\tfruit\nbanana\n_activeHelp_ pick a fruit\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-283"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/unknown_cmd.json",
            3,
            ["__complete", "nope", ""],
            ":0\n",
            "Completion ended with directive: ShellCompDirectiveDefault\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-281"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete/x_no_match.json",
            3,
            ["__complete", "x"],
            ":4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-289"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete-disabled-cmd/empty.json",
            4,
            ["__complete", ""],
            "help\tHelp about any command\nsub\tSub\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-260"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete-hidden-cmd/empty.json",
            5,
            ["__complete", ""],
            "help\tHelp about any command\nsub\tSub\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-267", "COB-294"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete-lone-root/args.json",
            6,
            ["__complete", "a", ""],
            'args=["a"] to_complete=""\n:4\n',
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "__complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-281"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete-lone-root/empty.json",
            6,
            ["__complete", ""],
            'args=[] to_complete=""\n:4\n',
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "__complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-281"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete-options/empty.json",
            7,
            ["__complete", ""],
            (
                "completion\tGenerate the autocompletion script for the specified"
                " shell\nfn\tHas fn\nhelp\tHelp about any command\nown\tOwn"
                " directive\nsub\tSub cmd\n:4\n"
            ),
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-289"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete-options/fn_directive.json",
            7,
            ["__complete", "fn", ""],
            "yaml\n:8\n",
            "Completion ended with directive: ShellCompDirectiveFilterFileExt\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-289", "COB-291"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete-options/own_directive.json",
            7,
            ["__complete", "own", ""],
            ":2\n",
            "Completion ended with directive: ShellCompDirectiveNoSpace\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-289"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/complete-options/sub_default_directive.json",
            7,
            ["__complete", "sub", ""],
            ":4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "prog __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-289"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/minimal/completion_sub.json",
            42,
            ["__complete", "completion", ""],
            (
                "bash\tGenerate the autocompletion script for bash\nfish\tGenerate the"
                " autocompletion script for fish\npowershell\tGenerate the"
                " autocompletion script for powershell\nzsh\tGenerate the"
                " autocompletion script for zsh\n:4\n"
            ),
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "min __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-261"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/minimal/empty.json",
            42,
            ["__complete", ""],
            ":0\n",
            "Completion ended with directive: ShellCompDirectiveDefault\n",
            "",
            False,
            "",
            "__complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-261", "COB-281"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/traverse/child_flags.json",
            61,
            ["__complete", "--str", "x", "child", "-"],
            "--help\thelp for child\n-h\thelp for child\n--int\n-i\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "root __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-281", "COB-288"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/traverse/subcommands.json",
            61,
            ["__complete", "-s", "x", ""],
            (
                "child\ncompletion\tGenerate the autocompletion script for the"
                " specified shell\nhelp\tHelp about any command\n:4\n"
            ),
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "root __complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-281", "COB-289"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/valid-args/alias_only.json",
            64,
            ["__complete", "sv"],
            "svc\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "__complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-289"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/valid-args/empty.json",
            64,
            ["__complete", ""],
            "pod\tA pod\nservice\tA service\nnode\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "__complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-289"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/valid-args/nodesc-empty.json",
            64,
            ["__completeNoDesc", ""],
            "pod\nservice\nnode\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "__complete",
            True,
            [],
            ["COB-280", "COB-292"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/valid-args/p.json",
            64,
            ["__complete", "p"],
            "pod\tA pod\n:4\n",
            "Completion ended with directive: ShellCompDirectiveNoFileComp\n",
            "",
            False,
            "",
            "__complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-289"],
            [],
        )
    )
    out.append(
        ExecCase(
            "complete/valid-args/second.json",
            64,
            ["__complete", "pod", ""],
            ":0\n",
            "Completion ended with directive: ShellCompDirectiveDefault\n",
            "",
            False,
            "",
            "__complete",
            True,
            [],
            ["COB-280", "COB-292", "COB-289"],
            [],
        )
    )
    return out^


def w512_find_cases() -> List[FindCase]:
    var out = List[FindCase]()
    out.append(
        FindCase(
            "find/find/find_01.json",
            12,
            False,
            ["child"],
            "root child",
            [],
            "",
            False,
            ["COB-062"],
        )
    )
    out.append(
        FindCase(
            "find/find/find_02.json",
            12,
            False,
            ["child", "child"],
            "root child",
            ["child"],
            "",
            False,
            ["COB-062"],
        )
    )
    out.append(
        FindCase(
            "find/find/find_03.json",
            12,
            False,
            ["child", "foo", "child", "bar", "child", "baz", "child"],
            "root child",
            ["foo", "child", "bar", "child", "baz", "child"],
            "",
            False,
            ["COB-062"],
        )
    )
    out.append(
        FindCase(
            "find/find/find_04.json",
            12,
            False,
            ["-f", "child", "child"],
            "root child",
            ["-f", "child"],
            "",
            False,
            ["COB-062"],
        )
    )
    out.append(
        FindCase(
            "find/find/find_05.json",
            12,
            False,
            ["child", "-f", "child"],
            "root child",
            ["-f", "child"],
            "",
            False,
            ["COB-062"],
        )
    )
    out.append(
        FindCase(
            "find/find/find_06.json",
            12,
            False,
            ["-b", "child", "child"],
            "root child",
            ["-b", "child"],
            "",
            False,
            ["COB-062"],
        )
    )
    out.append(
        FindCase(
            "find/find/find_07.json",
            12,
            False,
            ["child", "-b", "child"],
            "root child",
            ["-b", "child"],
            "",
            False,
            ["COB-062"],
        )
    )
    out.append(
        FindCase(
            "find/find/find_08.json",
            12,
            False,
            ["child", "-b"],
            "root child",
            ["-b"],
            "",
            False,
            ["COB-062"],
        )
    )
    out.append(
        FindCase(
            "find/find/find_09.json",
            12,
            False,
            ["-b", "-f", "child", "child"],
            "root child",
            ["-b", "-f", "child"],
            "",
            False,
            ["COB-062"],
        )
    )
    out.append(
        FindCase(
            "find/find/find_10.json",
            12,
            False,
            ["-f", "child", "-b", "something", "child"],
            "root child",
            ["-f", "child", "-b", "something"],
            "",
            False,
            ["COB-062"],
        )
    )
    out.append(
        FindCase(
            "find/find/find_11.json",
            12,
            False,
            ["-f", "child", "child", "-b"],
            "root child",
            ["-f", "child", "-b"],
            "",
            False,
            ["COB-062"],
        )
    )
    out.append(
        FindCase(
            "find/find/find_12.json",
            12,
            False,
            ["-f=child", "-b=something", "child"],
            "root child",
            ["-f=child", "-b=something"],
            "",
            False,
            ["COB-062"],
        )
    )
    out.append(
        FindCase(
            "find/find/find_13.json",
            12,
            False,
            ["--foo", "child", "--bar", "something", "child"],
            "root child",
            ["--foo", "child", "--bar", "something"],
            "",
            False,
            ["COB-062"],
        )
    )
    out.append(
        FindCase(
            "find/nested/find_01.json",
            43,
            False,
            ["parent", "child"],
            "root parent child",
            [],
            "",
            False,
            ["COB-062"],
        )
    )
    out.append(
        FindCase(
            "find/nested/find_02.json",
            43,
            False,
            ["-c", "x", "parent", "child", "y"],
            "root parent child",
            ["-c", "x", "y"],
            "",
            False,
            ["COB-060", "COB-062"],
        )
    )
    out.append(
        FindCase(
            "find/nested/find_03.json",
            43,
            False,
            ["--config", "parent", "child"],
            "root",
            ["--config", "parent", "child"],
            'unknown command "child" for "root"',
            True,
            ["COB-060", "COB-062"],
        )
    )
    out.append(
        FindCase(
            "find/nested/find_04.json",
            43,
            False,
            ["-v", "parent", "child"],
            "root parent child",
            ["-v"],
            "",
            False,
            ["COB-060", "COB-062"],
        )
    )
    out.append(
        FindCase(
            "find/nested/find_05.json",
            43,
            False,
            ["parent", "--", "child"],
            "root parent",
            ["--", "child"],
            "",
            False,
            ["COB-060", "COB-062"],
        )
    )
    out.append(
        FindCase(
            "find/nested/find_06.json",
            43,
            False,
            ["nope"],
            "root",
            ["nope"],
            'unknown command "nope" for "root"',
            True,
            ["COB-062", "COB-063", "COB-131"],
        )
    )
    out.append(
        FindCase(
            "find/nested/find_07.json",
            43,
            False,
            ["parent", "nope"],
            "root parent",
            ["nope"],
            "",
            False,
            ["COB-062", "COB-131"],
        )
    )
    out.append(
        FindCase(
            "find/nested/find_08.json",
            43,
            False,
            ["o", "parent"],
            "root other",
            ["parent"],
            "",
            False,
            ["COB-064"],
        )
    )
    out.append(
        FindCase(
            "find/nested/find_09.json",
            43,
            False,
            ["", "parent"],
            "root parent",
            [""],
            "",
            False,
            ["COB-068"],
        )
    )
    out.append(
        FindCase(
            "find/nested/find_10.json",
            43,
            False,
            ["--unknown", "parent", "child"],
            "root",
            ["--unknown", "parent", "child"],
            'unknown command "child" for "root"',
            True,
            ["COB-060", "COB-075"],
        )
    )
    out.append(
        FindCase(
            "find/nested/traverse_11.json",
            43,
            True,
            ["-v", "parent", "-p", "2", "child", "x"],
            "root",
            ["-v", "parent", "-p", "2", "child", "x"],
            "",
            False,
            ["COB-069"],
        )
    )
    out.append(
        FindCase(
            "find/nested/traverse_12.json",
            43,
            True,
            ["--config", "f", "parent", "child"],
            "root parent child",
            [],
            "",
            False,
            ["COB-069"],
        )
    )
    out.append(
        FindCase(
            "find/nested/traverse_13.json",
            43,
            True,
            ["--nope", "parent"],
            "root",
            ["--nope", "parent"],
            "",
            False,
            ["COB-069", "COB-070"],
        )
    )
    out.append(
        FindCase(
            "find/nested/traverse_14.json",
            43,
            True,
            ["parent", "--foo", "child"],
            "root parent child",
            [],
            "",
            False,
            ["COB-069"],
        )
    )
    out.append(
        FindCase(
            "find/nested/traverse_15.json",
            43,
            True,
            ["parent", "child", "--zzz"],
            "root parent child",
            ["--zzz"],
            "",
            False,
            ["COB-070"],
        )
    )
    out.append(
        FindCase(
            "find/nested/traverse_16.json",
            43,
            True,
            ["nope", "x"],
            "root",
            ["nope", "x"],
            "",
            False,
            ["COB-069"],
        )
    )
    out.append(
        FindCase(
            "find/noopt/find_03.json",
            44,
            False,
            ["--color", "sub"],
            "root sub",
            ["--color"],
            "",
            False,
            ["COB-060"],
        )
    )
    out.append(
        FindCase(
            "find/noopt/find_04.json",
            44,
            False,
            ["-q", "sub"],
            "root sub",
            ["-q"],
            "",
            False,
            ["COB-060"],
        )
    )
    out.append(
        FindCase(
            "find/noopt/traverse_05.json",
            44,
            True,
            ["-c", "sub"],
            "root",
            ["-c", "sub"],
            "",
            False,
            ["COB-069"],
        )
    )
    out.append(
        FindCase(
            "find/noopt/traverse_06.json",
            44,
            True,
            ["--color", "sub"],
            "root",
            ["--color", "sub"],
            "",
            False,
            ["COB-069"],
        )
    )
    out.append(
        FindCase(
            "find/stripflags/find_01.json",
            55,
            False,
            ["foo", "bar"],
            "c foo",
            ["bar"],
            "",
            False,
            ["COB-060", "COB-061", "COB-062"],
        )
    )
    out.append(
        FindCase(
            "find/stripflags/find_02.json",
            55,
            False,
            ["foo", "--str", "-s"],
            "c foo",
            ["--str", "-s"],
            "",
            False,
            ["COB-060", "COB-061", "COB-062"],
        )
    )
    out.append(
        FindCase(
            "find/stripflags/find_03.json",
            55,
            False,
            ["-s", "foo", "--str", "bar"],
            "c",
            ["-s", "foo", "--str", "bar"],
            "",
            False,
            ["COB-060", "COB-061", "COB-062"],
        )
    )
    out.append(
        FindCase(
            "find/stripflags/find_04.json",
            55,
            False,
            ["-i10", "echo"],
            "c echo",
            ["-i10"],
            "",
            False,
            ["COB-060", "COB-061", "COB-062"],
        )
    )
    out.append(
        FindCase(
            "find/stripflags/find_05.json",
            55,
            False,
            ["-i=10", "echo"],
            "c echo",
            ["-i=10"],
            "",
            False,
            ["COB-060", "COB-061", "COB-062"],
        )
    )
    out.append(
        FindCase(
            "find/stripflags/find_06.json",
            55,
            False,
            ["--int=100", "echo"],
            "c echo",
            ["--int=100"],
            "",
            False,
            ["COB-060", "COB-061", "COB-062"],
        )
    )
    out.append(
        FindCase(
            "find/stripflags/find_07.json",
            55,
            False,
            ["-ib", "echo", "-sfoo", "baz"],
            "c echo",
            ["-ib", "-sfoo", "baz"],
            "",
            False,
            ["COB-060", "COB-061", "COB-062"],
        )
    )
    out.append(
        FindCase(
            "find/stripflags/find_08.json",
            55,
            False,
            ["-i=baz", "bar", "-i", "foo", "blah"],
            "c bar",
            ["-i=baz", "-i", "foo", "blah"],
            "",
            False,
            ["COB-060", "COB-061", "COB-062"],
        )
    )
    out.append(
        FindCase(
            "find/stripflags/find_09.json",
            55,
            False,
            ["--int=baz", "-sbar", "-i", "foo", "blah"],
            "c blah",
            ["--int=baz", "-sbar", "-i", "foo"],
            "",
            False,
            ["COB-060", "COB-061", "COB-062"],
        )
    )
    out.append(
        FindCase(
            "find/stripflags/find_10.json",
            55,
            False,
            ["--bool", "bar", "-i", "foo", "blah"],
            "c bar",
            ["--bool", "-i", "foo", "blah"],
            "",
            False,
            ["COB-060", "COB-061", "COB-062"],
        )
    )
    out.append(
        FindCase(
            "find/stripflags/find_11.json",
            55,
            False,
            ["-b", "bar", "-i", "foo", "blah"],
            "c bar",
            ["-b", "-i", "foo", "blah"],
            "",
            False,
            ["COB-060", "COB-061", "COB-062"],
        )
    )
    out.append(
        FindCase(
            "find/stripflags/find_12.json",
            55,
            False,
            ["--persist", "bar"],
            "c bar",
            ["--persist"],
            "",
            False,
            ["COB-060", "COB-061", "COB-062"],
        )
    )
    out.append(
        FindCase(
            "find/stripflags/find_13.json",
            55,
            False,
            ["-p", "bar"],
            "c bar",
            ["-p"],
            "",
            False,
            ["COB-060", "COB-061", "COB-062"],
        )
    )
    out.append(
        FindCase(
            "find/stripflags/find_14.json",
            55,
            False,
            ["-s", "echo"],
            "c",
            ["-s", "echo"],
            "",
            False,
            ["COB-060", "COB-061", "COB-062"],
        )
    )
    out.append(
        FindCase(
            "find/stripflags/find_15.json",
            55,
            False,
            ["-s"],
            "c",
            ["-s"],
            "",
            False,
            ["COB-060", "COB-061", "COB-062"],
        )
    )
    out.append(
        FindCase(
            "find/stripflags/find_16.json",
            55,
            False,
            ["--str", "echo", "bar"],
            "c bar",
            ["--str", "echo"],
            "",
            False,
            ["COB-060", "COB-061", "COB-062"],
        )
    )
    return out^


def w512_exec_cases_for(req: String) -> List[ExecCase]:
    """Exec cases whose MANIFEST row names `req` (resolved at
    generation time from the exact source paths; no file IO here)."""
    var all = w512_exec_cases()
    var out = List[ExecCase]()
    # (req, exact case source paths), generated:
    if req == "COB-003":
        for c in all:
            if (
                c.source == "exec/validators/onlyvalid_desc_value_err.json"
                or c.source == "exec/valid-args/valid.json"
            ):
                out.append(c.copy())
    if req == "COB-005":
        for c in all:
            if c.source == "exec/allowlist/child_unknown_ok.json":
                out.append(c.copy())
    if req == "COB-006":
        for c in all:
            if (
                c.source == "exec/allowlist/child_unknown_ok.json"
                or c.source == "exec/allowlist/root_unknown_err.json"
                or c.source == "exec/allowlist/sibling_unknown_err.json"
            ):
                out.append(c.copy())
    if req == "COB-021":
        for c in all:
            if c.source == "exec/empty-use/help.json":
                out.append(c.copy())
    if req == "COB-024":
        for c in all:
            if (
                c.source == "exec/sorting-disabled/help.json"
                or c.source == "exec/sorting/help.json"
            ):
                out.append(c.copy())
    if req == "COB-028":
        for c in all:
            if c.source == "exec/simple/man_hidden_runs.json":
                out.append(c.copy())
    if req == "COB-031":
        for c in all:
            if c.source == "exec/plugin-empty-display/help.json":
                out.append(c.copy())
    if req == "COB-032":
        for c in all:
            if c.source == "exec/empty-use/sub_help.json":
                out.append(c.copy())
    if req == "COB-034":
        for c in all:
            if (
                c.source == "exec/plugin/help.json"
                or c.source == "exec/plugin/help_help.json"
                or c.source == "exec/plugin/sub_help.json"
            ):
                out.append(c.copy())
    if req == "COB-044":
        for c in all:
            if (
                c.source == "exec/errprefix/unknown_cmd.json"
                or c.source == "exec/nested/unknown_root_word.json"
                or c.source == "exec/plugin/unknown.json"
            ):
                out.append(c.copy())
    if req == "COB-045":
        for c in all:
            if c.source == "exec/simple/no_args.json":
                out.append(c.copy())
    if req == "COB-047":
        for c in all:
            if (
                c.source == "exec/simple/bad_bool.json"
                or c.source == "exec/simple/bad_int.json"
                or c.source == "exec/simple/missing_value.json"
                or c.source == "exec/simple/unknown_flag.json"
                or c.source == "exec/simple/unknown_shorthand.json"
                or c.source == "exec/hooks/pre_run_error.json"
                or c.source == "exec/hooks/run_error.json"
                or c.source == "exec/silence-usage/loud.json"
                or c.source == "exec/silence-usage/quiet.json"
                or c.source == "exec/silence-usage/sub.json"
                or c.source == "exec/silence/run_error.json"
            ):
                out.append(c.copy())
    if req == "COB-048":
        for c in all:
            if c.source == "exec/silence/unknown.json":
                out.append(c.copy())
    if req == "COB-049":
        for c in all:
            if c.source == "exec/simple/repeat_help.json":
                out.append(c.copy())
    if req == "COB-050":
        for c in all:
            if (
                c.source == "exec/groups-wrong/exec.json"
                or c.source == "exec/groups-wrong-completion/exec.json"
                or c.source == "exec/groups-wrong-help/exec.json"
                or c.source == "exec/groups-wrong-nested/exec.json"
            ):
                out.append(c.copy())
    if req == "COB-060":
        for c in all:
            if (
                c.source == "exec/noopt/long_noopt_then_word.json"
                or c.source == "exec/noopt/short_bool_then_word.json"
                or c.source == "exec/noopt/short_noopt_equals.json"
                or c.source == "exec/noopt/short_noopt_last.json"
            ):
                out.append(c.copy())
    if req == "COB-064":
        for c in all:
            if (
                c.source == "exec/nested/alias.json"
                or c.source == "exec/nested/alias_short.json"
                or c.source == "exec/prefix/alias_prefix.json"
                or c.source == "exec/prefix/ambiguous.json"
                or c.source == "exec/prefix/prefix_a.json"
                or c.source == "exec/prefix/unique_sta_r.json"
            ):
                out.append(c.copy())
    if req == "COB-065":
        for c in all:
            if (
                c.source == "exec/simple/flags_all.json"
                or c.source == "exec/nested/child_flags.json"
                or c.source == "exec/nested/flags_before_command.json"
            ):
                out.append(c.copy())
    if req == "COB-066":
        for c in all:
            if (
                c.source == "exec/nested/parent_local_unknown_to_child.json"
                or c.source == "exec/nested/root_local_unknown_to_child.json"
            ):
                out.append(c.copy())
    if req == "COB-068":
        for c in all:
            if c.source == "exec/simple/empty_arg.json":
                out.append(c.copy())
    if req == "COB-069":
        for c in all:
            if c.source == "exec/traverse/parent_flags.json":
                out.append(c.copy())
    if req == "COB-070":
        for c in all:
            if (
                c.source == "exec/traverse/bad_child_flag.json"
                or c.source == "exec/traverse/bad_parent_flag.json"
                or c.source == "exec/traverse/no_parent_flags.json"
                or c.source == "exec/traverse/parent_flags.json"
                or c.source == "exec/traverse/two_subcommands.json"
            ):
                out.append(c.copy())
    if req == "COB-072":
        for c in all:
            if (
                c.source == "exec/case-insensitive/alias_mixed.json"
                or c.source == "exec/case-insensitive/grand.json"
                or c.source == "exec/case-insensitive/unicode_fold.json"
                or c.source == "exec/case-insensitive/upper.json"
                or c.source == "exec/case-sensitive/grand.json"
                or c.source == "exec/case-sensitive/upper.json"
                or c.source == "exec/prefix/case_sensitive_prefix.json"
            ):
                out.append(c.copy())
    if req == "COB-073":
        for c in all:
            if (
                c.source == "exec/prefix/alias_prefix.json"
                or c.source == "exec/prefix/prefix_a.json"
            ):
                out.append(c.copy())
    if req == "COB-074":
        for c in all:
            if c.source == "exec/nested/alias.json":
                out.append(c.copy())
    if req == "COB-075":
        for c in all:
            if (
                c.source == "exec/unknownflag/case01.json"
                or c.source == "exec/unknownflag/case02.json"
                or c.source == "exec/unknownflag/case03.json"
                or c.source == "exec/unknownflag/case04.json"
                or c.source == "exec/unknownflag/case05.json"
                or c.source == "exec/unknownflag/case06.json"
                or c.source == "exec/unknownflag/case07.json"
                or c.source == "exec/unknownflag/case08.json"
                or c.source == "exec/unknownflag/case09.json"
                or c.source == "exec/unknownflag/case10.json"
                or c.source == "exec/unknownflag/case11.json"
                or c.source == "exec/version/short_version_before_sub.json"
            ):
                out.append(c.copy())
    if req == "COB-080":
        for c in all:
            if c.source == "exec/deprecated/deprecated_cmd.json":
                out.append(c.copy())
    if req == "COB-082":
        for c in all:
            if c.source == "exec/flagerror/unknown.json":
                out.append(c.copy())
    if req == "COB-083":
        for c in all:
            if (
                c.source == "exec/simple/help_flag.json"
                or c.source == "exec/simple/help_short.json"
                or c.source == "exec/required/help_skips_required.json"
                or c.source == "exec/version-nonbool/help.json"
                or c.source == "exec/version-nonbool/run.json"
            ):
                out.append(c.copy())
    if req == "COB-084":
        for c in all:
            if (
                c.source == "exec/version-nonbool/version.json"
                or c.source == "exec/version-user-flag/long.json"
                or c.source == "exec/version/long.json"
                or c.source == "exec/version/short.json"
                or c.source == "exec/version/with_arg.json"
            ):
                out.append(c.copy())
    if req == "COB-085":
        for c in all:
            if (
                c.source == "exec/validators/child_help_ignores_args.json"
                or c.source == "exec/help-topics/group.json"
                or c.source == "exec/help-topics/group_args.json"
                or c.source == "exec/help-topics/root_args_no_run.json"
                or c.source == "exec/help-topics/root_no_run.json"
                or c.source == "exec/help-topics/topic.json"
            ):
                out.append(c.copy())
    if req == "COB-087":
        for c in all:
            if (
                c.source == "exec/simple/double_dash.json"
                or c.source == "exec/simple/flags_all.json"
                or c.source == "exec/simple/no_args.json"
                or c.source == "exec/simple/noopt_color_alone.json"
                or c.source == "exec/simple/noopt_color_space.json"
                or c.source == "exec/simple/noopt_color_value.json"
                or c.source == "exec/disable-flag-parsing/raw_help_passthrough.json"
                or c.source == "exec/disable-flag-parsing/raw_passthrough.json"
                or c.source == "exec/nested/double_dash.json"
            ):
                out.append(c.copy())
    if req == "COB-088":
        for c in all:
            if c.source == "exec/hooks/args_error_no_hooks.json":
                out.append(c.copy())
    if req == "COB-089":
        for c in all:
            if (
                c.source == "exec/hooks/child.json"
                or c.source == "exec/hooks/grandchild_inherits.json"
                or c.source == "exec/hooks/root.json"
            ):
                out.append(c.copy())
    if req == "COB-090":
        for c in all:
            if (
                c.source == "exec/hooks-traverse/child.json"
                or c.source == "exec/hooks-traverse/grandchild.json"
            ):
                out.append(c.copy())
    if req == "COB-091":
        for c in all:
            if c.source == "exec/hooks/root.json":
                out.append(c.copy())
    if req == "COB-093":
        for c in all:
            if (
                c.source == "exec/hooks/pre_run_error.json"
                or c.source == "exec/hooks/root.json"
                or c.source == "exec/hooks/run_error.json"
            ):
                out.append(c.copy())
    if req == "COB-094":
        for c in all:
            if (
                c.source == "exec/hooks-traverse/child.json"
                or c.source == "exec/hooks-traverse/grandchild.json"
                or c.source == "exec/hooks/child.json"
                or c.source == "exec/hooks/grandchild_inherits.json"
                or c.source == "exec/hooks/root.json"
            ):
                out.append(c.copy())
    if req == "COB-095":
        for c in all:
            if (
                c.source == "exec/hooks/child.json"
                or c.source == "exec/hooks/root.json"
            ):
                out.append(c.copy())
    if req == "COB-101":
        for c in all:
            if c.source == "exec/nested/shadowed_config.json":
                out.append(c.copy())
    if req == "COB-103":
        for c in all:
            if c.source == "exec/nested/shadowed_config.json":
                out.append(c.copy())
    if req == "COB-104":
        for c in all:
            if c.source == "exec/deprecated/help.json":
                out.append(c.copy())
    if req == "COB-106":
        for c in all:
            if (
                c.source == "exec/deprecated/deprecated_flag.json"
                or c.source == "exec/deprecated/deprecated_shorthand.json"
            ):
                out.append(c.copy())
    if req == "COB-107":
        for c in all:
            if (
                c.source == "exec/empty-use/help.json"
                or c.source == "exec/plugin-empty-display/help.json"
                or c.source == "exec/version-empty-name/help.json"
            ):
                out.append(c.copy())
    if req == "COB-109":
        for c in all:
            if (
                c.source == "exec/version-empty-name/help.json"
                or c.source == "exec/version-short-taken/help.json"
                or c.source == "exec/version-short-taken/long.json"
                or c.source == "exec/version-short-taken/short_is_verbose.json"
                or c.source == "exec/version-user-flag/help.json"
                or c.source == "exec/version-user-flag/short.json"
                or c.source == "exec/version/short.json"
                or c.source == "exec/version/vsub_help.json"
                or c.source == "exec/version/vsub_version.json"
            ):
                out.append(c.copy())
    if req == "COB-110":
        for c in all:
            if (
                c.source == "exec/version/sub_short_version_unknown.json"
                or c.source == "exec/version/sub_version_unknown.json"
            ):
                out.append(c.copy())
    if req == "COB-111":
        for c in all:
            if (
                c.source == "exec/simple/version_no_version.json"
                or c.source == "exec/unknownflag/version_before_sub_no_version.json"
            ):
                out.append(c.copy())
    if req == "COB-112":
        for c in all:
            if (
                c.source == "exec/flagerror/long_help.json"
                or c.source == "exec/flagerror/short_help_undefined.json"
            ):
                out.append(c.copy())
    if req == "COB-115":
        for c in all:
            if (
                c.source == "exec/simple/double_dash.json"
                or c.source == "exec/nested/double_dash.json"
            ):
                out.append(c.copy())
    if req == "COB-116":
        for c in all:
            if (
                c.source == "exec/nested/child_flags.json"
                or c.source == "exec/nested/persistent_after_positional.json"
            ):
                out.append(c.copy())
    if req == "COB-118":
        for c in all:
            if (
                c.source == "exec/disable-flag-parsing/raw_passthrough.json"
                or c.source == "exec/required/raw_child_skips.json"
            ):
                out.append(c.copy())
    if req == "COB-130":
        for c in all:
            if c.source == "exec/validators/arbitrary.json":
                out.append(c.copy())
    if req == "COB-131":
        for c in all:
            if (
                c.source == "exec/validators/legacy_child_accepts.json"
                or c.source == "exec/validators/legacy_parent_accepts.json"
                or c.source == "exec/validators/root_unknown.json"
                or c.source == "exec/empty-use/unknown.json"
                or c.source == "exec/help-topics/root_args_no_run.json"
                or c.source == "exec/minimal/args.json"
                or c.source == "exec/nested/child_arg_accepted.json"
                or c.source == "exec/nested/parent_unknown_word.json"
                or c.source == "exec/nested/unknown_root_word.json"
            ):
                out.append(c.copy())
    if req == "COB-132":
        for c in all:
            if (
                c.source == "exec/validators/noargs_err.json"
                or c.source == "exec/validators/noargs_ok.json"
                or c.source == "exec/validators/noargs_valid_err.json"
                or c.source == "exec/simple/man_extra_arg.json"
            ):
                out.append(c.copy())
    if req == "COB-133":
        for c in all:
            if (
                c.source == "exec/onlyvalid-suggest/first_invalid.json"
                or c.source == "exec/validators/onlyvalid_desc_value_err.json"
                or c.source == "exec/validators/onlyvalid_empty_valid.json"
                or c.source == "exec/validators/onlyvalid_err.json"
                or c.source == "exec/validators/onlyvalid_ok.json"
                or c.source == "exec/valid-args/alias_invalid.json"
                or c.source == "exec/valid-args/valid.json"
            ):
                out.append(c.copy())
    if req == "COB-134":
        for c in all:
            if (
                c.source == "exec/validators/nodup_err.json"
                or c.source == "exec/validators/nodup_ok.json"
            ):
                out.append(c.copy())
    if req == "COB-135":
        for c in all:
            if (
                c.source == "exec/validators/min1_err0.json"
                or c.source == "exec/validators/min2_err0.json"
                or c.source == "exec/validators/min2_err1.json"
                or c.source == "exec/validators/min2_ok.json"
            ):
                out.append(c.copy())
    if req == "COB-136":
        for c in all:
            if (
                c.source == "exec/validators/max2_err.json"
                or c.source == "exec/validators/max2_ok.json"
            ):
                out.append(c.copy())
    if req == "COB-137":
        for c in all:
            if (
                c.source == "exec/validators/exact1_err.json"
                or c.source == "exec/validators/exact2_err.json"
                or c.source == "exec/validators/exact2_ok.json"
                or c.source == "exec/hooks/args_error_no_hooks.json"
            ):
                out.append(c.copy())
    if req == "COB-138":
        for c in all:
            if (
                c.source == "exec/validators/range_err0.json"
                or c.source == "exec/validators/range_err3.json"
            ):
                out.append(c.copy())
    if req == "COB-139":
        for c in all:
            if (
                c.source == "exec/validators/exactvalid_count_err.json"
                or c.source == "exec/validators/exactvalid_invalid_err.json"
                or c.source == "exec/validators/exactvalid_ok.json"
                or c.source == "exec/validators/matchall_count.json"
                or c.source == "exec/validators/matchall_dup.json"
                or c.source == "exec/validators/matchall_invalid.json"
                or c.source == "exec/validators/matchall_ok.json"
            ):
                out.append(c.copy())
    if req == "COB-150":
        for c in all:
            if (
                c.source == "exec/disable-flag-parsing/root_missing_required.json"
                or c.source == "exec/required/all_set.json"
                or c.source == "exec/required/child_missing_persistent.json"
                or c.source == "exec/required/missing_all.json"
                or c.source == "exec/required/missing_some.json"
            ):
                out.append(c.copy())
    if req == "COB-152":
        for c in all:
            if (
                c.source == "exec/flaggroups-all-set-ok/exec.json"
                or c.source == "exec/flaggroups-conflicting-groups-unused/exec.json"
                or c.source == "exec/flaggroups-exclusive-not-satisfied/exec.json"
                or c.source == "exec/flaggroups-exclusive-sorted-order/exec.json"
                or c.source
                == "exec/flaggroups-multiple-exclusive-first-error/exec.json"
                or c.source
                == "exec/flaggroups-multiple-one-required-first-error/exec.json"
                or c.source == "exec/flaggroups-multiple-required-first-error/exec.json"
                or c.source == "exec/flaggroups-no-flags/exec.json"
                or c.source == "exec/flaggroups-one-required-not-satisfied/exec.json"
                or c.source == "exec/flaggroups-one-required-sorted-order/exec.json"
                or c.source == "exec/flaggroups-persistent-exclusive-fail/exec.json"
                or c.source
                == "exec/flaggroups-persistent-one-required-exclusive-fail/exec.json"
                or c.source == "exec/flaggroups-persistent-one-required-fail/exec.json"
                or c.source == "exec/flaggroups-persistent-required-fail/exec.json"
                or c.source == "exec/flaggroups-required-not-satisfied/exec.json"
                or c.source == "exec/flaggroups-required-sorted-order/exec.json"
                or c.source
                == "exec/flaggroups-subcmd-group-ignored-when-flag-missing/exec.json"
                or c.source == "exec/flaggroups-subcmd-inherited-one-required/exec.json"
                or c.source == "exec/flaggroups-subcmd-inherited-required/exec.json"
                or c.source == "exec/flaggroups-subcmd-own-exclusive/exec.json"
                or c.source == "exec/flaggroups-subcmd-own-group/exec.json"
            ):
                out.append(c.copy())
    if req == "COB-153":
        for c in all:
            if (
                c.source == "exec/flaggroups-all-set-ok/exec.json"
                or c.source == "exec/flaggroups-conflicting-groups-unused/exec.json"
                or c.source == "exec/flaggroups-exclusive-not-satisfied/exec.json"
                or c.source == "exec/flaggroups-exclusive-sorted-order/exec.json"
                or c.source
                == "exec/flaggroups-multiple-exclusive-first-error/exec.json"
                or c.source
                == "exec/flaggroups-multiple-one-required-first-error/exec.json"
                or c.source == "exec/flaggroups-multiple-required-first-error/exec.json"
                or c.source == "exec/flaggroups-no-flags/exec.json"
                or c.source == "exec/flaggroups-one-required-not-satisfied/exec.json"
                or c.source == "exec/flaggroups-one-required-sorted-order/exec.json"
                or c.source == "exec/flaggroups-persistent-exclusive-fail/exec.json"
                or c.source
                == "exec/flaggroups-persistent-one-required-exclusive-fail/exec.json"
                or c.source == "exec/flaggroups-persistent-one-required-fail/exec.json"
                or c.source == "exec/flaggroups-persistent-required-fail/exec.json"
                or c.source == "exec/flaggroups-required-not-satisfied/exec.json"
                or c.source == "exec/flaggroups-required-sorted-order/exec.json"
                or c.source
                == "exec/flaggroups-subcmd-group-ignored-when-flag-missing/exec.json"
                or c.source == "exec/flaggroups-subcmd-inherited-one-required/exec.json"
                or c.source == "exec/flaggroups-subcmd-inherited-required/exec.json"
                or c.source == "exec/flaggroups-subcmd-own-exclusive/exec.json"
                or c.source == "exec/flaggroups-subcmd-own-group/exec.json"
            ):
                out.append(c.copy())
    if req == "COB-154":
        for c in all:
            if (
                c.source == "exec/flaggroups-all-set-ok/exec.json"
                or c.source == "exec/flaggroups-conflicting-groups-unused/exec.json"
                or c.source == "exec/flaggroups-exclusive-not-satisfied/exec.json"
                or c.source == "exec/flaggroups-exclusive-sorted-order/exec.json"
                or c.source
                == "exec/flaggroups-multiple-exclusive-first-error/exec.json"
                or c.source
                == "exec/flaggroups-multiple-one-required-first-error/exec.json"
                or c.source == "exec/flaggroups-multiple-required-first-error/exec.json"
                or c.source == "exec/flaggroups-no-flags/exec.json"
                or c.source == "exec/flaggroups-one-required-not-satisfied/exec.json"
                or c.source == "exec/flaggroups-one-required-sorted-order/exec.json"
                or c.source == "exec/flaggroups-persistent-exclusive-fail/exec.json"
                or c.source
                == "exec/flaggroups-persistent-one-required-exclusive-fail/exec.json"
                or c.source == "exec/flaggroups-persistent-one-required-fail/exec.json"
                or c.source == "exec/flaggroups-persistent-required-fail/exec.json"
                or c.source == "exec/flaggroups-required-not-satisfied/exec.json"
                or c.source == "exec/flaggroups-required-sorted-order/exec.json"
                or c.source
                == "exec/flaggroups-subcmd-group-ignored-when-flag-missing/exec.json"
                or c.source == "exec/flaggroups-subcmd-inherited-one-required/exec.json"
                or c.source == "exec/flaggroups-subcmd-inherited-required/exec.json"
                or c.source == "exec/flaggroups-subcmd-own-exclusive/exec.json"
                or c.source == "exec/flaggroups-subcmd-own-group/exec.json"
            ):
                out.append(c.copy())
    if req == "COB-155":
        for c in all:
            if (
                c.source == "exec/flaggroups-all-set-ok/exec.json"
                or c.source == "exec/flaggroups-conflicting-groups-unused/exec.json"
                or c.source == "exec/flaggroups-exclusive-not-satisfied/exec.json"
                or c.source == "exec/flaggroups-exclusive-sorted-order/exec.json"
                or c.source
                == "exec/flaggroups-multiple-exclusive-first-error/exec.json"
                or c.source
                == "exec/flaggroups-multiple-one-required-first-error/exec.json"
                or c.source == "exec/flaggroups-multiple-required-first-error/exec.json"
                or c.source == "exec/flaggroups-no-flags/exec.json"
                or c.source == "exec/flaggroups-one-required-not-satisfied/exec.json"
                or c.source == "exec/flaggroups-one-required-sorted-order/exec.json"
                or c.source == "exec/flaggroups-persistent-exclusive-fail/exec.json"
                or c.source
                == "exec/flaggroups-persistent-one-required-exclusive-fail/exec.json"
                or c.source == "exec/flaggroups-persistent-one-required-fail/exec.json"
                or c.source == "exec/flaggroups-persistent-required-fail/exec.json"
                or c.source == "exec/flaggroups-required-not-satisfied/exec.json"
                or c.source == "exec/flaggroups-required-sorted-order/exec.json"
                or c.source
                == "exec/flaggroups-subcmd-group-ignored-when-flag-missing/exec.json"
                or c.source == "exec/flaggroups-subcmd-inherited-one-required/exec.json"
                or c.source == "exec/flaggroups-subcmd-inherited-required/exec.json"
                or c.source == "exec/flaggroups-subcmd-own-exclusive/exec.json"
                or c.source == "exec/flaggroups-subcmd-own-group/exec.json"
            ):
                out.append(c.copy())
    if req == "COB-156":
        for c in all:
            if (
                c.source == "exec/flaggroups-all-set-ok/exec.json"
                or c.source == "exec/flaggroups-conflicting-groups-unused/exec.json"
                or c.source == "exec/flaggroups-exclusive-not-satisfied/exec.json"
                or c.source == "exec/flaggroups-exclusive-sorted-order/exec.json"
                or c.source
                == "exec/flaggroups-multiple-exclusive-first-error/exec.json"
                or c.source
                == "exec/flaggroups-multiple-one-required-first-error/exec.json"
                or c.source == "exec/flaggroups-multiple-required-first-error/exec.json"
                or c.source == "exec/flaggroups-no-flags/exec.json"
                or c.source == "exec/flaggroups-one-required-not-satisfied/exec.json"
                or c.source == "exec/flaggroups-one-required-sorted-order/exec.json"
                or c.source == "exec/flaggroups-persistent-exclusive-fail/exec.json"
                or c.source
                == "exec/flaggroups-persistent-one-required-exclusive-fail/exec.json"
                or c.source == "exec/flaggroups-persistent-one-required-fail/exec.json"
                or c.source == "exec/flaggroups-persistent-required-fail/exec.json"
                or c.source == "exec/flaggroups-required-not-satisfied/exec.json"
                or c.source == "exec/flaggroups-required-sorted-order/exec.json"
                or c.source
                == "exec/flaggroups-subcmd-group-ignored-when-flag-missing/exec.json"
                or c.source == "exec/flaggroups-subcmd-inherited-one-required/exec.json"
                or c.source == "exec/flaggroups-subcmd-inherited-required/exec.json"
                or c.source == "exec/flaggroups-subcmd-own-exclusive/exec.json"
                or c.source == "exec/flaggroups-subcmd-own-group/exec.json"
            ):
                out.append(c.copy())
    if req == "COB-157":
        for c in all:
            if (
                c.source == "exec/flaggroups-all-set-ok/exec.json"
                or c.source == "exec/flaggroups-conflicting-groups-unused/exec.json"
                or c.source == "exec/flaggroups-exclusive-not-satisfied/exec.json"
                or c.source == "exec/flaggroups-exclusive-sorted-order/exec.json"
                or c.source
                == "exec/flaggroups-multiple-exclusive-first-error/exec.json"
                or c.source
                == "exec/flaggroups-multiple-one-required-first-error/exec.json"
                or c.source == "exec/flaggroups-multiple-required-first-error/exec.json"
                or c.source == "exec/flaggroups-no-flags/exec.json"
                or c.source == "exec/flaggroups-one-required-not-satisfied/exec.json"
                or c.source == "exec/flaggroups-one-required-sorted-order/exec.json"
                or c.source == "exec/flaggroups-persistent-exclusive-fail/exec.json"
                or c.source
                == "exec/flaggroups-persistent-one-required-exclusive-fail/exec.json"
                or c.source == "exec/flaggroups-persistent-one-required-fail/exec.json"
                or c.source == "exec/flaggroups-persistent-required-fail/exec.json"
                or c.source == "exec/flaggroups-required-not-satisfied/exec.json"
                or c.source == "exec/flaggroups-required-sorted-order/exec.json"
                or c.source
                == "exec/flaggroups-subcmd-group-ignored-when-flag-missing/exec.json"
                or c.source == "exec/flaggroups-subcmd-inherited-one-required/exec.json"
                or c.source == "exec/flaggroups-subcmd-inherited-required/exec.json"
                or c.source == "exec/flaggroups-subcmd-own-exclusive/exec.json"
                or c.source == "exec/flaggroups-subcmd-own-group/exec.json"
            ):
                out.append(c.copy())
    if req == "COB-158":
        for c in all:
            pass
    if req == "COB-173":
        for c in all:
            if (
                c.source == "exec/simple/help_flag.json"
                or c.source == "exec/help-topics/help_topic.json"
            ):
                out.append(c.copy())
    if req == "COB-174":
        for c in all:
            if c.source == "exec/simple/help_flag.json":
                out.append(c.copy())
    if req == "COB-176":
        for c in all:
            if (
                c.source == "exec/help-topics/help.json"
                or c.source == "exec/help-topics/root_no_run.json"
            ):
                out.append(c.copy())
    if req == "COB-177":
        for c in all:
            if c.source == "exec/nested/help_child_flag.json":
                out.append(c.copy())
    if req == "COB-181":
        for c in all:
            if c.source == "exec/plugin/version.json":
                out.append(c.copy())
    if req == "COB-184":
        for c in all:
            if (
                c.source == "exec/version-template/long.json"
                or c.source == "exec/version-template/short.json"
                or c.source == "exec/templates/child_help_inherits.json"
                or c.source == "exec/templates/help.json"
                or c.source == "exec/templates/usage_on_error.json"
            ):
                out.append(c.copy())
    if req == "COB-186":
        for c in all:
            if (
                c.source == "exec/version-template/long.json"
                or c.source == "exec/version-template/short.json"
                or c.source == "exec/templates/help.json"
                or c.source == "exec/templates/usage_on_error.json"
            ):
                out.append(c.copy())
    if req == "COB-188":
        for c in all:
            if (
                c.source == "exec/version/help.json"
                or c.source == "exec/version/help_cmd.json"
            ):
                out.append(c.copy())
    if req == "COB-189":
        for c in all:
            if c.source == "exec/silence-usage/loud.json":
                out.append(c.copy())
    if req == "COB-190":
        for c in all:
            if c.source == "exec/version/long.json":
                out.append(c.copy())
    if req == "COB-204":
        for c in all:
            if (
                c.source == "exec/errprefix/plain.json"
                or c.source == "exec/errprefix/root.json"
                or c.source == "exec/errprefix/sub.json"
                or c.source == "exec/errprefix/unknown_cmd.json"
            ):
                out.append(c.copy())
    if req == "COB-206":
        for c in all:
            if (
                c.source == "exec/simple/bad_bool.json"
                or c.source == "exec/simple/bad_int.json"
                or c.source == "exec/simple/missing_value.json"
                or c.source == "exec/simple/unknown_flag.json"
                or c.source == "exec/simple/unknown_shorthand.json"
            ):
                out.append(c.copy())
    if req == "COB-220":
        for c in all:
            if (
                c.source == "exec/suggest/typo_TIMES.json"
                or c.source == "exec/suggest/typo_counts.json"
                or c.source == "exec/suggest/typo_foo.json"
                or c.source == "exec/suggest/typo_ri.json"
                or c.source == "exec/suggest/typo_rimes.json"
                or c.source == "exec/suggest/typo_t.json"
                or c.source == "exec/suggest/typo_ti.json"
                or c.source == "exec/suggest/typo_tiems.json"
                or c.source == "exec/suggest/typo_time.json"
                or c.source == "exec/suggest/typo_timeS.json"
                or c.source == "exec/suggest/typo_timely.json"
                or c.source == "exec/suggest/typo_timezone.json"
                or c.source == "exec/suggest/typo_tims.json"
            ):
                out.append(c.copy())
    if req == "COB-221":
        for c in all:
            if (
                c.source == "exec/suggest-distance/topic_suggested.json"
                or c.source == "exec/suggest-distance/typo_s.json"
                or c.source == "exec/suggest-distance/typo_xxxxx.json"
                or c.source == "exec/suggest/typo_TIMES.json"
                or c.source == "exec/suggest/typo_counts.json"
                or c.source == "exec/suggest/typo_foo.json"
                or c.source == "exec/suggest/typo_ri.json"
                or c.source == "exec/suggest/typo_rimes.json"
                or c.source == "exec/suggest/typo_t.json"
                or c.source == "exec/suggest/typo_ti.json"
                or c.source == "exec/suggest/typo_tiems.json"
                or c.source == "exec/suggest/typo_time.json"
                or c.source == "exec/suggest/typo_timeS.json"
                or c.source == "exec/suggest/typo_timely.json"
                or c.source == "exec/suggest/typo_timezone.json"
                or c.source == "exec/suggest/typo_tims.json"
            ):
                out.append(c.copy())
    if req == "COB-222":
        for c in all:
            if (
                c.source == "exec/suggest-disabled/typo_time.json"
                or c.source == "exec/suggest-distance/typo_xxxxx.json"
                or c.source == "exec/suggest/typo_TIMES.json"
                or c.source == "exec/suggest/typo_counts.json"
                or c.source == "exec/suggest/typo_foo.json"
                or c.source == "exec/suggest/typo_ri.json"
                or c.source == "exec/suggest/typo_rimes.json"
                or c.source == "exec/suggest/typo_t.json"
                or c.source == "exec/suggest/typo_ti.json"
                or c.source == "exec/suggest/typo_tiems.json"
                or c.source == "exec/suggest/typo_time.json"
                or c.source == "exec/suggest/typo_timeS.json"
                or c.source == "exec/suggest/typo_timely.json"
                or c.source == "exec/suggest/typo_timezone.json"
                or c.source == "exec/suggest/typo_tims.json"
            ):
                out.append(c.copy())
    if req == "COB-223":
        for c in all:
            if (
                c.source == "exec/suggest/typo_TIMES.json"
                or c.source == "exec/suggest/typo_counts.json"
                or c.source == "exec/suggest/typo_foo.json"
                or c.source == "exec/suggest/typo_ri.json"
                or c.source == "exec/suggest/typo_rimes.json"
                or c.source == "exec/suggest/typo_t.json"
                or c.source == "exec/suggest/typo_ti.json"
                or c.source == "exec/suggest/typo_tiems.json"
                or c.source == "exec/suggest/typo_time.json"
                or c.source == "exec/suggest/typo_timeS.json"
                or c.source == "exec/suggest/typo_timely.json"
                or c.source == "exec/suggest/typo_timezone.json"
                or c.source == "exec/suggest/typo_tims.json"
            ):
                out.append(c.copy())
    if req == "COB-224":
        for c in all:
            if (
                c.source == "exec/onlyvalid-suggest/first_invalid.json"
                or c.source == "exec/suggest-distance/deprecated_not_suggested.json"
                or c.source == "exec/suggest-distance/help_not_suggested.json"
                or c.source == "exec/suggest-distance/hidden_not_suggested.json"
            ):
                out.append(c.copy())
    if req == "COB-245":
        for c in all:
            if (
                c.source == "exec/minimal/help.json"
                or c.source == "exec/minimal/help_word_is_arg.json"
            ):
                out.append(c.copy())
    if req == "COB-246":
        for c in all:
            if c.source == "exec/plugin/help_help.json":
                out.append(c.copy())
    if req == "COB-247":
        for c in all:
            if (
                c.source == "exec/simple/help_cmd.json"
                or c.source == "exec/simple/help_unknown_topic.json"
                or c.source == "exec/simple/help_unknown_topic_backquote.json"
                or c.source == "exec/nested/help_child.json"
            ):
                out.append(c.copy())
    if req == "COB-248":
        for c in all:
            if c.source == "exec/nested/help_nested_unknown.json":
                out.append(c.copy())
    if req == "COB-250":
        for c in all:
            pass
    if req == "COB-251":
        for c in all:
            if c.source == "exec/nested/help_child.json":
                out.append(c.copy())
    if req == "COB-252":
        for c in all:
            if c.source == "exec/simple/help_cmd.json":
                out.append(c.copy())
    if req == "COB-260":
        for c in all:
            pass
    if req == "COB-261":
        for c in all:
            if (
                c.source == "exec/minimal/completion_bash_explicit.json"
                or c.source == "exec/minimal/completion_word_is_arg.json"
            ):
                out.append(c.copy())
    if req == "COB-262":
        for c in all:
            if (
                c.source == "exec/simple/completion_extra_arg.json"
                or c.source == "exec/simple/completion_help.json"
                or c.source == "exec/simple/completion_noargs.json"
            ):
                out.append(c.copy())
    if req == "COB-263":
        for c in all:
            if (
                c.source == "exec/simple/completion_bash_help.json"
                or c.source == "exec/simple/completion_fish_help.json"
                or c.source == "exec/simple/completion_help.json"
                or c.source == "exec/simple/completion_powershell_help.json"
                or c.source == "exec/simple/completion_zsh_help.json"
            ):
                out.append(c.copy())
    if req == "COB-264":
        for c in all:
            pass
    if req == "COB-267":
        for c in all:
            pass
    if req == "COB-280":
        for c in all:
            pass
    if req == "COB-281":
        for c in all:
            pass
    if req == "COB-283":
        for c in all:
            pass
    if req == "COB-284":
        for c in all:
            pass
    if req == "COB-285":
        for c in all:
            pass
    if req == "COB-286":
        for c in all:
            pass
    if req == "COB-287":
        for c in all:
            pass
    if req == "COB-288":
        for c in all:
            pass
    if req == "COB-289":
        for c in all:
            pass
    if req == "COB-290":
        for c in all:
            pass
    if req == "COB-291":
        for c in all:
            pass
    if req == "COB-292":
        for c in all:
            pass
    if req == "COB-294":
        for c in all:
            pass
    if req == "COB-295":
        for c in all:
            pass
    if req == "COB-298":
        for c in all:
            pass
    if req == "COB-320":
        for c in all:
            pass
    if req == "COB-321":
        for c in all:
            pass
    if req == "COB-322":
        for c in all:
            pass
    return out^


def w512_find_cases_for(req: String) -> List[FindCase]:
    """Find cases whose MANIFEST row names `req`."""
    var all = w512_find_cases()
    var out = List[FindCase]()
    # (req, exact case source paths), generated:
    if req == "COB-060":
        for c in all:
            if (
                c.source == "find/nested/find_02.json"
                or c.source == "find/nested/find_03.json"
                or c.source == "find/nested/find_04.json"
                or c.source == "find/nested/find_05.json"
                or c.source == "find/nested/find_10.json"
                or c.source == "find/noopt/find_03.json"
                or c.source == "find/noopt/find_04.json"
                or c.source == "find/stripflags/find_01.json"
                or c.source == "find/stripflags/find_02.json"
                or c.source == "find/stripflags/find_03.json"
                or c.source == "find/stripflags/find_04.json"
                or c.source == "find/stripflags/find_05.json"
                or c.source == "find/stripflags/find_06.json"
                or c.source == "find/stripflags/find_07.json"
                or c.source == "find/stripflags/find_08.json"
                or c.source == "find/stripflags/find_09.json"
                or c.source == "find/stripflags/find_10.json"
                or c.source == "find/stripflags/find_11.json"
                or c.source == "find/stripflags/find_12.json"
                or c.source == "find/stripflags/find_13.json"
                or c.source == "find/stripflags/find_14.json"
                or c.source == "find/stripflags/find_15.json"
                or c.source == "find/stripflags/find_16.json"
            ):
                out.append(c.copy())
    if req == "COB-061":
        for c in all:
            if (
                c.source == "find/stripflags/find_01.json"
                or c.source == "find/stripflags/find_02.json"
                or c.source == "find/stripflags/find_03.json"
                or c.source == "find/stripflags/find_04.json"
                or c.source == "find/stripflags/find_05.json"
                or c.source == "find/stripflags/find_06.json"
                or c.source == "find/stripflags/find_07.json"
                or c.source == "find/stripflags/find_08.json"
                or c.source == "find/stripflags/find_09.json"
                or c.source == "find/stripflags/find_10.json"
                or c.source == "find/stripflags/find_11.json"
                or c.source == "find/stripflags/find_12.json"
                or c.source == "find/stripflags/find_13.json"
                or c.source == "find/stripflags/find_14.json"
                or c.source == "find/stripflags/find_15.json"
                or c.source == "find/stripflags/find_16.json"
            ):
                out.append(c.copy())
    if req == "COB-062":
        for c in all:
            if (
                c.source == "find/find/find_01.json"
                or c.source == "find/find/find_02.json"
                or c.source == "find/find/find_03.json"
                or c.source == "find/find/find_04.json"
                or c.source == "find/find/find_05.json"
                or c.source == "find/find/find_06.json"
                or c.source == "find/find/find_07.json"
                or c.source == "find/find/find_08.json"
                or c.source == "find/find/find_09.json"
                or c.source == "find/find/find_10.json"
                or c.source == "find/find/find_11.json"
                or c.source == "find/find/find_12.json"
                or c.source == "find/find/find_13.json"
                or c.source == "find/nested/find_01.json"
                or c.source == "find/nested/find_02.json"
                or c.source == "find/nested/find_03.json"
                or c.source == "find/nested/find_04.json"
                or c.source == "find/nested/find_05.json"
                or c.source == "find/nested/find_06.json"
                or c.source == "find/nested/find_07.json"
                or c.source == "find/stripflags/find_01.json"
                or c.source == "find/stripflags/find_02.json"
                or c.source == "find/stripflags/find_03.json"
                or c.source == "find/stripflags/find_04.json"
                or c.source == "find/stripflags/find_05.json"
                or c.source == "find/stripflags/find_06.json"
                or c.source == "find/stripflags/find_07.json"
                or c.source == "find/stripflags/find_08.json"
                or c.source == "find/stripflags/find_09.json"
                or c.source == "find/stripflags/find_10.json"
                or c.source == "find/stripflags/find_11.json"
                or c.source == "find/stripflags/find_12.json"
                or c.source == "find/stripflags/find_13.json"
                or c.source == "find/stripflags/find_14.json"
                or c.source == "find/stripflags/find_15.json"
                or c.source == "find/stripflags/find_16.json"
            ):
                out.append(c.copy())
    if req == "COB-063":
        for c in all:
            if c.source == "find/nested/find_06.json":
                out.append(c.copy())
    if req == "COB-064":
        for c in all:
            if c.source == "find/nested/find_08.json":
                out.append(c.copy())
    if req == "COB-068":
        for c in all:
            if c.source == "find/nested/find_09.json":
                out.append(c.copy())
    if req == "COB-069":
        for c in all:
            if (
                c.source == "find/nested/traverse_11.json"
                or c.source == "find/nested/traverse_12.json"
                or c.source == "find/nested/traverse_13.json"
                or c.source == "find/nested/traverse_14.json"
                or c.source == "find/nested/traverse_16.json"
                or c.source == "find/noopt/traverse_05.json"
                or c.source == "find/noopt/traverse_06.json"
            ):
                out.append(c.copy())
    if req == "COB-070":
        for c in all:
            if (
                c.source == "find/nested/traverse_13.json"
                or c.source == "find/nested/traverse_15.json"
            ):
                out.append(c.copy())
    if req == "COB-075":
        for c in all:
            if c.source == "find/nested/find_10.json":
                out.append(c.copy())
    if req == "COB-131":
        for c in all:
            if (
                c.source == "find/nested/find_06.json"
                or c.source == "find/nested/find_07.json"
            ):
                out.append(c.copy())
    return out^
