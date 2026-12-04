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
                        ),
                    ],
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
                        ),
                    ],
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
                        ),
                    ],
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
                        )
                    ],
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
                        ),
                    ],
                    ["required_together|a b"],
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
                        )
                    ],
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
                        ),
                    ],
                    ["required_together|a b", "mutually_exclusive|a b"],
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
                        )
                    ],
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
                        ),
                    ],
                    ["mutually_exclusive|a b c"],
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
                        )
                    ],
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
                        ),
                    ],
                    [
                        "mutually_exclusive|a d",
                        "mutually_exclusive|a b",
                        "mutually_exclusive|a c",
                    ],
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
                        )
                    ],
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
                        ),
                    ],
                    ["mutually_exclusive|a b c", "mutually_exclusive|a d"],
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
                        )
                    ],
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
                        ),
                    ],
                    ["one_required|a b", "one_required|d e"],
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
                        )
                    ],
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
                        ),
                    ],
                    ["required_together|a b c", "required_together|a d"],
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
                        )
                    ],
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
                        ),
                    ],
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
                        )
                    ],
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
                        ),
                    ],
                    ["one_required|a b"],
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
                        )
                    ],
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
                        ),
                    ],
                    ["one_required|d e", "one_required|a b", "one_required|f g"],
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
                        )
                    ],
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
                        ),
                    ],
                    [
                        "required_together|a e",
                        "required_together|e f",
                        "mutually_exclusive|f g",
                    ],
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
                        )
                    ],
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
                        ),
                    ],
                    ["one_required|a b", "one_required|e f", "mutually_exclusive|e f"],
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
                        )
                    ],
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
                        ),
                    ],
                    ["one_required|a b", "one_required|e f", "mutually_exclusive|e f"],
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
                        )
                    ],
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
                        ),
                    ],
                    [
                        "required_together|a e",
                        "required_together|e f",
                        "mutually_exclusive|f g",
                    ],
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
                        )
                    ],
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
                        ),
                    ],
                    ["required_together|a b c"],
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
                        )
                    ],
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
                        ),
                    ],
                    [
                        "required_together|a d",
                        "required_together|a b",
                        "required_together|a c",
                    ],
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
                        )
                    ],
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
                        ),
                    ],
                    ["required_together|a b"],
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
                        )
                    ],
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
                        ),
                    ],
                    ["one_required|e f"],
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
                        )
                    ],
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
                        ),
                    ],
                    ["required_together|e f"],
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
                        )
                    ],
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
                        ),
                    ],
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
                        )
                    ],
                    ["mutually_exclusive|e subonly"],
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
                        ),
                    ],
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
                        )
                    ],
                    ["required_together|e subonly"],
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
                        ),
                    ],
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
                        ),
                    ],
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
                        ),
                    ],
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
                        ),
                    ],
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
                        ),
                    ],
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
                        ),
                    ],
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
                        ),
                    ],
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
                        ),
                    ],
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
                        )
                    ],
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
                        )
                    ],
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
                        )
                    ],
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
                        ),
                    ],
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
                        )
                    ],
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
                        )
                    ],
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
            65,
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
        )
    )
    out.append(
        ExecCase(
            "exec/version-template/short.json",
            65,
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
        )
    )
    out.append(
        ExecCase(
            "exec/templates/child_help_inherits.json",
            55,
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
        )
    )
    out.append(
        ExecCase(
            "exec/templates/help.json",
            55,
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
        )
    )
    out.append(
        ExecCase(
            "exec/templates/usage_on_error.json",
            55,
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
        )
    )
    out.append(
        ExecCase(
            "exec/onlyvalid-suggest/first_invalid.json",
            40,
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
        )
    )
    out.append(
        ExecCase(
            "exec/validators/arbitrary.json",
            60,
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
        )
    )
    out.append(
        ExecCase(
            "exec/validators/child_help_ignores_args.json",
            60,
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
        )
    )
    out.append(
        ExecCase(
            "exec/validators/exact1_err.json",
            60,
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
        )
    )
    out.append(
        ExecCase(
            "exec/validators/exact2_err.json",
            60,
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
        )
    )
    out.append(
        ExecCase(
            "exec/validators/exact2_ok.json",
            60,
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
        )
    )
    out.append(
        ExecCase(
            "exec/validators/exactvalid_count_err.json",
            60,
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
        )
    )
    out.append(
        ExecCase(
            "exec/validators/exactvalid_invalid_err.json",
            60,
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
        )
    )
    out.append(
        ExecCase(
            "exec/validators/exactvalid_ok.json",
            60,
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
        )
    )
    out.append(
        ExecCase(
            "exec/validators/legacy_child_accepts.json",
            60,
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
        )
    )
    out.append(
        ExecCase(
            "exec/validators/legacy_parent_accepts.json",
            60,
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
        )
    )
    out.append(
        ExecCase(
            "exec/validators/matchall_count.json",
            60,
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
        )
    )
    out.append(
        ExecCase(
            "exec/validators/matchall_dup.json",
            60,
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
        )
    )
    out.append(
        ExecCase(
            "exec/validators/matchall_invalid.json",
            60,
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
        )
    )
    out.append(
        ExecCase(
            "exec/validators/matchall_ok.json",
            60,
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
        )
    )
    out.append(
        ExecCase(
            "exec/validators/max2_err.json",
            60,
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
        )
    )
    out.append(
        ExecCase(
            "exec/validators/max2_ok.json",
            60,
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
        )
    )
    out.append(
        ExecCase(
            "exec/validators/min1_err0.json",
            60,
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
        )
    )
    out.append(
        ExecCase(
            "exec/validators/min2_err0.json",
            60,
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
        )
    )
    out.append(
        ExecCase(
            "exec/validators/min2_err1.json",
            60,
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
        )
    )
    out.append(
        ExecCase(
            "exec/validators/min2_ok.json",
            60,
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
        )
    )
    out.append(
        ExecCase(
            "exec/validators/noargs_err.json",
            60,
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
        )
    )
    out.append(
        ExecCase(
            "exec/validators/noargs_ok.json",
            60,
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
        )
    )
    out.append(
        ExecCase(
            "exec/validators/noargs_valid_err.json",
            60,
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
        )
    )
    out.append(
        ExecCase(
            "exec/validators/nodup_err.json",
            60,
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
        )
    )
    out.append(
        ExecCase(
            "exec/validators/nodup_ok.json",
            60,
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
        )
    )
    out.append(
        ExecCase(
            "exec/validators/onlyvalid_desc_value_err.json",
            60,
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
        )
    )
    out.append(
        ExecCase(
            "exec/validators/onlyvalid_empty_valid.json",
            60,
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
        )
    )
    out.append(
        ExecCase(
            "exec/validators/onlyvalid_err.json",
            60,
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
        )
    )
    out.append(
        ExecCase(
            "exec/validators/onlyvalid_ok.json",
            60,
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
        )
    )
    out.append(
        ExecCase(
            "exec/validators/range_err0.json",
            60,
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
        )
    )
    out.append(
        ExecCase(
            "exec/validators/range_err3.json",
            60,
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
        )
    )
    out.append(
        ExecCase(
            "exec/validators/root_unknown.json",
            60,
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
        )
    )
    out.append(
        ExecCase(
            "exec/flaggroups-all-set-ok/exec.json",
            9,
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
        )
    )
    out.append(
        ExecCase(
            "exec/flaggroups-conflicting-groups-unused/exec.json",
            10,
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
        )
    )
    out.append(
        ExecCase(
            "exec/flaggroups-exclusive-not-satisfied/exec.json",
            11,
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
        )
    )
    out.append(
        ExecCase(
            "exec/flaggroups-exclusive-sorted-order/exec.json",
            12,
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
        )
    )
    out.append(
        ExecCase(
            "exec/flaggroups-multiple-exclusive-first-error/exec.json",
            13,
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
        )
    )
    out.append(
        ExecCase(
            "exec/flaggroups-multiple-one-required-first-error/exec.json",
            14,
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
        )
    )
    out.append(
        ExecCase(
            "exec/flaggroups-multiple-required-first-error/exec.json",
            15,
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
        )
    )
    out.append(
        ExecCase(
            "exec/flaggroups-no-flags/exec.json",
            16,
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
        )
    )
    out.append(
        ExecCase(
            "exec/flaggroups-one-required-not-satisfied/exec.json",
            17,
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
        )
    )
    out.append(
        ExecCase(
            "exec/flaggroups-one-required-sorted-order/exec.json",
            18,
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
        )
    )
    out.append(
        ExecCase(
            "exec/flaggroups-persistent-exclusive-fail/exec.json",
            19,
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
        )
    )
    out.append(
        ExecCase(
            "exec/flaggroups-persistent-one-required-exclusive-fail/exec.json",
            20,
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
        )
    )
    out.append(
        ExecCase(
            "exec/flaggroups-persistent-one-required-fail/exec.json",
            21,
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
        )
    )
    out.append(
        ExecCase(
            "exec/flaggroups-persistent-required-fail/exec.json",
            22,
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
        )
    )
    out.append(
        ExecCase(
            "exec/flaggroups-required-not-satisfied/exec.json",
            23,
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
        )
    )
    out.append(
        ExecCase(
            "exec/flaggroups-required-sorted-order/exec.json",
            24,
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
        )
    )
    out.append(
        ExecCase(
            "exec/flaggroups-subcmd-group-ignored-when-flag-missing/exec.json",
            25,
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
        )
    )
    out.append(
        ExecCase(
            "exec/flaggroups-subcmd-inherited-one-required/exec.json",
            26,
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
        )
    )
    out.append(
        ExecCase(
            "exec/flaggroups-subcmd-inherited-required/exec.json",
            27,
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
        )
    )
    out.append(
        ExecCase(
            "exec/flaggroups-subcmd-own-exclusive/exec.json",
            28,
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
        )
    )
    out.append(
        ExecCase(
            "exec/flaggroups-subcmd-own-group/exec.json",
            29,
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
        )
    )
    out.append(
        ExecCase(
            "exec/simple/bad_bool.json",
            47,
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
        )
    )
    out.append(
        ExecCase(
            "exec/simple/bad_int.json",
            47,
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
        )
    )
    out.append(
        ExecCase(
            "exec/simple/completion_bash_help.json",
            47,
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
        )
    )
    out.append(
        ExecCase(
            "exec/simple/completion_extra_arg.json",
            47,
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
        )
    )
    out.append(
        ExecCase(
            "exec/simple/completion_fish_help.json",
            47,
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
        )
    )
    out.append(
        ExecCase(
            "exec/simple/completion_help.json",
            47,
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
        )
    )
    out.append(
        ExecCase(
            "exec/simple/completion_noargs.json",
            47,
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
        )
    )
    out.append(
        ExecCase(
            "exec/simple/completion_powershell_help.json",
            47,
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
        )
    )
    out.append(
        ExecCase(
            "exec/simple/completion_zsh_help.json",
            47,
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
        )
    )
    out.append(
        ExecCase(
            "exec/simple/double_dash.json",
            47,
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
        )
    )
    out.append(
        ExecCase(
            "exec/simple/empty_arg.json",
            47,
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
        )
    )
    out.append(
        ExecCase(
            "exec/simple/flags_all.json",
            47,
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
        )
    )
    out.append(
        ExecCase(
            "exec/simple/help_cmd.json",
            47,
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
        )
    )
    out.append(
        ExecCase(
            "exec/simple/help_flag.json",
            47,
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
        )
    )
    out.append(
        ExecCase(
            "exec/simple/help_short.json",
            47,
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
        )
    )
    out.append(
        ExecCase(
            "exec/simple/help_unknown_topic.json",
            47,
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
        )
    )
    out.append(
        ExecCase(
            "exec/simple/help_unknown_topic_backquote.json",
            47,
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
        )
    )
    out.append(
        ExecCase(
            "exec/simple/man_extra_arg.json",
            47,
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
        )
    )
    out.append(
        ExecCase(
            "exec/simple/man_hidden_runs.json",
            47,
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
        )
    )
    out.append(
        ExecCase(
            "exec/simple/missing_value.json",
            47,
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
        )
    )
    out.append(
        ExecCase(
            "exec/simple/no_args.json",
            47,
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
        )
    )
    out.append(
        ExecCase(
            "exec/simple/noopt_color_alone.json",
            47,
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
        )
    )
    out.append(
        ExecCase(
            "exec/simple/noopt_color_space.json",
            47,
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
        )
    )
    out.append(
        ExecCase(
            "exec/simple/noopt_color_value.json",
            47,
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
        )
    )
    out.append(
        ExecCase(
            "exec/simple/repeat_help.json",
            47,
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
        )
    )
    out.append(
        ExecCase(
            "exec/simple/unknown_flag.json",
            47,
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
        )
    )
    out.append(
        ExecCase(
            "exec/simple/unknown_shorthand.json",
            47,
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
        )
    )
    out.append(
        ExecCase(
            "exec/simple/version_no_version.json",
            47,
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
        )
    )
    out.append(
        ExecCase(
            "exec/deprecated/deprecated_cmd.json",
            3,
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
        )
    )
    out.append(
        ExecCase(
            "exec/deprecated/deprecated_flag.json",
            3,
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
        )
    )
    out.append(
        ExecCase(
            "exec/deprecated/deprecated_shorthand.json",
            3,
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
        )
    )
    out.append(
        ExecCase(
            "exec/deprecated/help.json",
            3,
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
        )
    )
    out.append(
        ExecCase(
            "exec/disable-flag-parsing/raw_help_passthrough.json",
            4,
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
        )
    )
    out.append(
        ExecCase(
            "exec/disable-flag-parsing/raw_passthrough.json",
            4,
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
        )
    )
    out.append(
        ExecCase(
            "exec/disable-flag-parsing/root_missing_required.json",
            4,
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
        )
    )
    out.append(
        ExecCase(
            "exec/empty-use/help.json",
            5,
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
        )
    )
    out.append(
        ExecCase(
            "exec/empty-use/sub_help.json",
            5,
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
        )
    )
    out.append(
        ExecCase(
            "exec/empty-use/unknown.json",
            5,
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
        )
    )
    out.append(
        ExecCase(
            "exec/errprefix/plain.json",
            6,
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
        )
    )
    out.append(
        ExecCase(
            "exec/errprefix/root.json",
            6,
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
        )
    )
    out.append(
        ExecCase(
            "exec/errprefix/sub.json",
            6,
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
        )
    )
    out.append(
        ExecCase(
            "exec/errprefix/unknown_cmd.json",
            6,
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
        )
    )
    out.append(
        ExecCase(
            "exec/flagerror/long_help.json",
            8,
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
        )
    )
    out.append(
        ExecCase(
            "exec/flagerror/short_help_undefined.json",
            8,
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
        )
    )
    out.append(
        ExecCase(
            "exec/flagerror/unknown.json",
            8,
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
        )
    )
    out.append(
        ExecCase(
            "exec/groups-wrong/exec.json",
            30,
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
        )
    )
    out.append(
        ExecCase(
            "exec/groups-wrong-completion/exec.json",
            31,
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
        )
    )
    out.append(
        ExecCase(
            "exec/groups-wrong-help/exec.json",
            32,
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
        )
    )
    out.append(
        ExecCase(
            "exec/groups-wrong-nested/exec.json",
            33,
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
        )
    )
    out.append(
        ExecCase(
            "exec/help-topics/group.json",
            34,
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
        )
    )
    out.append(
        ExecCase(
            "exec/help-topics/group_args.json",
            34,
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
        )
    )
    out.append(
        ExecCase(
            "exec/help-topics/help.json",
            34,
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
        )
    )
    out.append(
        ExecCase(
            "exec/help-topics/help_topic.json",
            34,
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
        )
    )
    out.append(
        ExecCase(
            "exec/help-topics/root_args_no_run.json",
            34,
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
        )
    )
    out.append(
        ExecCase(
            "exec/help-topics/root_no_run.json",
            34,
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
        )
    )
    out.append(
        ExecCase(
            "exec/help-topics/topic.json",
            34,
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
        )
    )
    out.append(
        ExecCase(
            "exec/hooks-traverse/child.json",
            36,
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
        )
    )
    out.append(
        ExecCase(
            "exec/hooks-traverse/grandchild.json",
            36,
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
        )
    )
    out.append(
        ExecCase(
            "exec/hooks/args_error_no_hooks.json",
            35,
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
        )
    )
    out.append(
        ExecCase(
            "exec/hooks/child.json",
            35,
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
        )
    )
    out.append(
        ExecCase(
            "exec/hooks/grandchild_inherits.json",
            35,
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
        )
    )
    out.append(
        ExecCase(
            "exec/hooks/pre_run_error.json",
            35,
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
        )
    )
    out.append(
        ExecCase(
            "exec/hooks/root.json",
            35,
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
        )
    )
    out.append(
        ExecCase(
            "exec/hooks/run_error.json",
            35,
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
        )
    )
    out.append(
        ExecCase(
            "exec/minimal/args.json",
            37,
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
        )
    )
    out.append(
        ExecCase(
            "exec/minimal/help.json",
            37,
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
        )
    )
    out.append(
        ExecCase(
            "exec/minimal/help_word_is_arg.json",
            37,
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
        )
    )
    out.append(
        ExecCase(
            "exec/nested/alias.json",
            38,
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
        )
    )
    out.append(
        ExecCase(
            "exec/nested/alias_short.json",
            38,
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
        )
    )
    out.append(
        ExecCase(
            "exec/nested/child_arg_accepted.json",
            38,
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
        )
    )
    out.append(
        ExecCase(
            "exec/nested/child_flags.json",
            38,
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
        )
    )
    out.append(
        ExecCase(
            "exec/nested/double_dash.json",
            38,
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
        )
    )
    out.append(
        ExecCase(
            "exec/nested/flags_before_command.json",
            38,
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
        )
    )
    out.append(
        ExecCase(
            "exec/nested/help_child.json",
            38,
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
        )
    )
    out.append(
        ExecCase(
            "exec/nested/help_child_flag.json",
            38,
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
        )
    )
    out.append(
        ExecCase(
            "exec/nested/help_nested_unknown.json",
            38,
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
        )
    )
    out.append(
        ExecCase(
            "exec/nested/parent_local_unknown_to_child.json",
            38,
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
        )
    )
    out.append(
        ExecCase(
            "exec/nested/parent_unknown_word.json",
            38,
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
        )
    )
    out.append(
        ExecCase(
            "exec/nested/persistent_after_positional.json",
            38,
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
        )
    )
    out.append(
        ExecCase(
            "exec/nested/root_local_unknown_to_child.json",
            38,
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
        )
    )
    out.append(
        ExecCase(
            "exec/nested/shadowed_config.json",
            38,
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
        )
    )
    out.append(
        ExecCase(
            "exec/nested/unknown_root_word.json",
            38,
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
        )
    )
    out.append(
        ExecCase(
            "exec/noopt/long_noopt_then_word.json",
            39,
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
        )
    )
    out.append(
        ExecCase(
            "exec/noopt/short_bool_then_word.json",
            39,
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
        )
    )
    out.append(
        ExecCase(
            "exec/noopt/short_noopt_equals.json",
            39,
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
        )
    )
    out.append(
        ExecCase(
            "exec/noopt/short_noopt_last.json",
            39,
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
        )
    )
    out.append(
        ExecCase(
            "exec/plugin-empty-display/help.json",
            42,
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
        )
    )
    out.append(
        ExecCase(
            "exec/plugin/help.json",
            41,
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
        )
    )
    out.append(
        ExecCase(
            "exec/plugin/help_help.json",
            41,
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
        )
    )
    out.append(
        ExecCase(
            "exec/plugin/sub_help.json",
            41,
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
        )
    )
    out.append(
        ExecCase(
            "exec/plugin/unknown.json",
            41,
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
        )
    )
    out.append(
        ExecCase(
            "exec/plugin/version.json",
            41,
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
        )
    )
    out.append(
        ExecCase(
            "exec/prefix/alias_prefix.json",
            43,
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
        )
    )
    out.append(
        ExecCase(
            "exec/prefix/ambiguous.json",
            43,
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
        )
    )
    out.append(
        ExecCase(
            "exec/prefix/case_sensitive_prefix.json",
            43,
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
        )
    )
    out.append(
        ExecCase(
            "exec/prefix/prefix_a.json",
            43,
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
        )
    )
    out.append(
        ExecCase(
            "exec/prefix/unique_sta_r.json",
            43,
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
        )
    )
    out.append(
        ExecCase(
            "exec/required/all_set.json",
            44,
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
        )
    )
    out.append(
        ExecCase(
            "exec/required/child_missing_persistent.json",
            44,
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
        )
    )
    out.append(
        ExecCase(
            "exec/required/help_skips_required.json",
            44,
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
        )
    )
    out.append(
        ExecCase(
            "exec/required/missing_all.json",
            44,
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
        )
    )
    out.append(
        ExecCase(
            "exec/required/missing_some.json",
            44,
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
        )
    )
    out.append(
        ExecCase(
            "exec/required/raw_child_skips.json",
            44,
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
        )
    )
    out.append(
        ExecCase(
            "exec/silence-usage/loud.json",
            46,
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
        )
    )
    out.append(
        ExecCase(
            "exec/silence-usage/quiet.json",
            46,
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
        )
    )
    out.append(
        ExecCase(
            "exec/silence-usage/sub.json",
            46,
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
        )
    )
    out.append(
        ExecCase(
            "exec/silence/run_error.json",
            45,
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
        )
    )
    out.append(
        ExecCase(
            "exec/silence/unknown.json",
            45,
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
        )
    )
    out.append(
        ExecCase(
            "exec/sorting-disabled/help.json",
            49,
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
        )
    )
    out.append(
        ExecCase(
            "exec/sorting/help.json",
            48,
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
        )
    )
    out.append(
        ExecCase(
            "exec/suggest-disabled/typo_time.json",
            52,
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
        )
    )
    out.append(
        ExecCase(
            "exec/suggest-distance/deprecated_not_suggested.json",
            53,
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
        )
    )
    out.append(
        ExecCase(
            "exec/suggest-distance/help_not_suggested.json",
            53,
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
        )
    )
    out.append(
        ExecCase(
            "exec/suggest-distance/hidden_not_suggested.json",
            53,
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
        )
    )
    out.append(
        ExecCase(
            "exec/suggest-distance/topic_suggested.json",
            53,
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
        )
    )
    out.append(
        ExecCase(
            "exec/suggest-distance/typo_s.json",
            53,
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
        )
    )
    out.append(
        ExecCase(
            "exec/suggest-distance/typo_xxxxx.json",
            53,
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
        )
    )
    out.append(
        ExecCase(
            "exec/suggest/typo_TIMES.json",
            51,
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
        )
    )
    out.append(
        ExecCase(
            "exec/suggest/typo_counts.json",
            51,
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
        )
    )
    out.append(
        ExecCase(
            "exec/suggest/typo_foo.json",
            51,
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
        )
    )
    out.append(
        ExecCase(
            "exec/suggest/typo_ri.json",
            51,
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
        )
    )
    out.append(
        ExecCase(
            "exec/suggest/typo_rimes.json",
            51,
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
        )
    )
    out.append(
        ExecCase(
            "exec/suggest/typo_t.json",
            51,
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
        )
    )
    out.append(
        ExecCase(
            "exec/suggest/typo_ti.json",
            51,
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
        )
    )
    out.append(
        ExecCase(
            "exec/suggest/typo_tiems.json",
            51,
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
        )
    )
    out.append(
        ExecCase(
            "exec/suggest/typo_time.json",
            51,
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
        )
    )
    out.append(
        ExecCase(
            "exec/suggest/typo_timeS.json",
            51,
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
        )
    )
    out.append(
        ExecCase(
            "exec/suggest/typo_timely.json",
            51,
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
        )
    )
    out.append(
        ExecCase(
            "exec/suggest/typo_timezone.json",
            51,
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
        )
    )
    out.append(
        ExecCase(
            "exec/suggest/typo_tims.json",
            51,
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
        )
    )
    out.append(
        ExecCase(
            "exec/traverse/bad_child_flag.json",
            56,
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
        )
    )
    out.append(
        ExecCase(
            "exec/traverse/bad_parent_flag.json",
            56,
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
        )
    )
    out.append(
        ExecCase(
            "exec/traverse/no_parent_flags.json",
            56,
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
        )
    )
    out.append(
        ExecCase(
            "exec/traverse/parent_flags.json",
            56,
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
        )
    )
    out.append(
        ExecCase(
            "exec/traverse/two_subcommands.json",
            56,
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
        )
    )
    out.append(
        ExecCase(
            "exec/unknownflag/case01.json",
            58,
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
        )
    )
    out.append(
        ExecCase(
            "exec/unknownflag/case02.json",
            58,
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
        )
    )
    out.append(
        ExecCase(
            "exec/unknownflag/case03.json",
            58,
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
        )
    )
    out.append(
        ExecCase(
            "exec/unknownflag/case04.json",
            58,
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
        )
    )
    out.append(
        ExecCase(
            "exec/unknownflag/case05.json",
            58,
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
        )
    )
    out.append(
        ExecCase(
            "exec/unknownflag/case06.json",
            58,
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
        )
    )
    out.append(
        ExecCase(
            "exec/unknownflag/case07.json",
            58,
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
        )
    )
    out.append(
        ExecCase(
            "exec/unknownflag/case08.json",
            58,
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
        )
    )
    out.append(
        ExecCase(
            "exec/unknownflag/case09.json",
            58,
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
        )
    )
    out.append(
        ExecCase(
            "exec/unknownflag/case10.json",
            58,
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
        )
    )
    out.append(
        ExecCase(
            "exec/unknownflag/case11.json",
            58,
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
        )
    )
    out.append(
        ExecCase(
            "exec/unknownflag/version_before_sub_no_version.json",
            58,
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
        )
    )
    out.append(
        ExecCase(
            "exec/valid-args/alias_invalid.json",
            59,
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
        )
    )
    out.append(
        ExecCase(
            "exec/valid-args/valid.json",
            59,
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
        )
    )
    out.append(
        ExecCase(
            "exec/version-empty-name/help.json",
            62,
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
        )
    )
    out.append(
        ExecCase(
            "exec/version-nonbool/help.json",
            63,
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
        )
    )
    out.append(
        ExecCase(
            "exec/version-nonbool/run.json",
            63,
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
        )
    )
    out.append(
        ExecCase(
            "exec/version-nonbool/version.json",
            63,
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
        )
    )
    out.append(
        ExecCase(
            "exec/version-short-taken/help.json",
            64,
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
        )
    )
    out.append(
        ExecCase(
            "exec/version-short-taken/long.json",
            64,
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
        )
    )
    out.append(
        ExecCase(
            "exec/version-short-taken/short_is_verbose.json",
            64,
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
        )
    )
    out.append(
        ExecCase(
            "exec/version-user-flag/help.json",
            66,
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
        )
    )
    out.append(
        ExecCase(
            "exec/version-user-flag/long.json",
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
            ["COB-084"],
        )
    )
    out.append(
        ExecCase(
            "exec/version-user-flag/short.json",
            66,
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
        )
    )
    out.append(
        ExecCase(
            "exec/version/help.json",
            61,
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
        )
    )
    out.append(
        ExecCase(
            "exec/version/help_cmd.json",
            61,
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
        )
    )
    out.append(
        ExecCase(
            "exec/version/long.json",
            61,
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
        )
    )
    out.append(
        ExecCase(
            "exec/version/short.json",
            61,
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
        )
    )
    out.append(
        ExecCase(
            "exec/version/short_version_before_sub.json",
            61,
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
        )
    )
    out.append(
        ExecCase(
            "exec/version/sub_short_version_unknown.json",
            61,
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
        )
    )
    out.append(
        ExecCase(
            "exec/version/sub_version_unknown.json",
            61,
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
        )
    )
    out.append(
        ExecCase(
            "exec/version/vsub_help.json",
            61,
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
        )
    )
    out.append(
        ExecCase(
            "exec/version/vsub_version.json",
            61,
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
        )
    )
    out.append(
        ExecCase(
            "exec/version/with_arg.json",
            61,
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
        )
    )
    return out^


def w512_find_cases() -> List[FindCase]:
    var out = List[FindCase]()
    out.append(
        FindCase(
            "find/find/find_01.json",
            7,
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
            7,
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
            7,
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
            7,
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
            7,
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
            7,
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
            7,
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
            7,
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
            7,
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
            7,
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
            7,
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
            7,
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
            7,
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
            38,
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
            38,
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
            38,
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
            38,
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
            38,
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
            38,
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
            38,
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
            38,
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
            38,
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
            38,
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
            38,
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
            38,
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
            38,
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
            38,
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
            38,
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
            38,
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
            39,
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
            39,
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
            39,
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
            39,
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
            50,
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
            50,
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
            50,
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
            50,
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
            50,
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
            50,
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
            50,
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
            50,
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
            50,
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
            50,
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
            50,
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
            50,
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
            50,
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
            50,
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
            50,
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
            50,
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
    if req == "COB-251":
        for c in all:
            if c.source == "exec/nested/help_child.json":
                out.append(c.copy())
    if req == "COB-252":
        for c in all:
            if c.source == "exec/simple/help_cmd.json":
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
