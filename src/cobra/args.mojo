"""Positional-argument rules for tui.cobra (09-cobra.md §3.4, §4.7).

W5.12 implements the rule *data* for every kind plus the validators the
core execution path needs: `arbitrary` (COB-130, the unset-rule default),
the legacy rule used by `find` (COB-131), and the count rules the W5.12
goldens pin (`no_args`, `exact`, `minimum_n`, `maximum_n`, `range`,
`no_duplicates`, `only_valid`). The full args_test.go port — `match_all`,
`exact_valid_args`, custom fn rules (COB-139..141) and the
suggestion-quirk deviations — lands with W5.13 (09 §4.7).

A rule is pure data; a custom rule's callable becomes a data tag
dispatched through the tree's generic callback parameter (W0.2).
"""

from std.collections import List


@fieldwise_init
struct LeafRule(Copyable, ImplicitlyCopyable, Movable):
    """A non-recursive argument rule (the match_all members). W0.2: a
    struct cannot hold `List[ItsOwnType]` (Deinitable is unprovable), so
    `ArgsRule.match_all` holds leaf rules only; nested match_all rules
    are not representable (none of the pinned fixtures need them)."""

    var kind: Int
    var a: Int
    var b: Int


struct ArgsRule(Copyable, Movable):
    """A positional-args validator (spec §3.4). `kind` is one of the
    comptime tags below; `a`/`b` carry n/min/max and `all` the
    match_all leaf members in order."""

    var kind: Int
    var a: Int
    var b: Int
    var all: List[LeafRule]
    var tag: String  # CUSTOM: handed to the tree's hook with SLOT_ARGS

    def __init__(out self, kind: Int):
        self.kind = kind
        self.tag = String()
        self.a = 0
        self.b = 0
        self.all = List[LeafRule]()

    comptime NO_ARGS = 0
    comptime ARBITRARY = 1
    comptime ONLY_VALID = 2
    comptime MINIMUM_N = 3
    comptime MAXIMUM_N = 4
    comptime EXACT = 5
    comptime RANGE = 6
    comptime MATCH_ALL = 7
    comptime NO_DUPLICATES = 8
    comptime EXACT_VALID = 9
    comptime CUSTOM = 10

    @staticmethod
    def custom(tag: String) -> ArgsRule:
        """COB-141: a user rule; the hook is called with SLOT_ARGS and may
        raise to reject (the message is kept, kind USER)."""
        var r = ArgsRule(ArgsRule.CUSTOM)
        r.tag = tag
        return r^

    @staticmethod
    def no_args() -> ArgsRule:
        return ArgsRule(ArgsRule.NO_ARGS)

    @staticmethod
    def arbitrary() -> ArgsRule:
        return ArgsRule(ArgsRule.ARBITRARY)

    @staticmethod
    def only_valid() -> ArgsRule:
        return ArgsRule(ArgsRule.ONLY_VALID)

    @staticmethod
    def no_duplicates() -> ArgsRule:
        return ArgsRule(ArgsRule.NO_DUPLICATES)

    @staticmethod
    def minimum_n(n: Int) -> ArgsRule:
        var r = ArgsRule(ArgsRule.MINIMUM_N)
        r.a = n
        return r^

    @staticmethod
    def maximum_n(n: Int) -> ArgsRule:
        var r = ArgsRule(ArgsRule.MAXIMUM_N)
        r.a = n
        return r^

    @staticmethod
    def exact(n: Int) -> ArgsRule:
        var r = ArgsRule(ArgsRule.EXACT)
        r.a = n
        return r^

    @staticmethod
    def range(min: Int, max: Int) -> ArgsRule:
        var r = ArgsRule(ArgsRule.RANGE)
        r.a = min
        r.b = max
        return r^

    @staticmethod
    def leaf(kind: Int, a: Int = 0, b: Int = 0) -> LeafRule:
        return LeafRule(kind, a, b)

    @staticmethod
    def match_all(rules: List[LeafRule]) -> ArgsRule:
        var r = ArgsRule(ArgsRule.MATCH_ALL)
        r.all = rules.copy()
        return r^


def valid_arg_value(entry: String) -> String:
    """COB-003: the value part of a valid-args entry (text before the
    first tab); descriptions after the tab are stripped by validators."""
    var n = entry.byte_length()
    var p = entry.unsafe_ptr()
    var i: Int = 0
    while i < n:
        if p[unsafe_offset=i] == UInt8(ord("\t")):
            return String(entry[byte=0:i])
        i += 1
    return entry.copy()
