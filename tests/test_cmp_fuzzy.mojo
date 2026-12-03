"""CMP-LST-017: the sahilm/fuzzy v0.1.3 port (`find`, `find_no_sort`) against
the ranks pinned in tests/goldens/bubbles/list/fuzzy_filter_ranks.json."""

from std.testing import TestSuite, assert_equal

from tui.bubbles.fuzzy import find, find_no_sort, Match

from tests.bubbles_fuzzy_data import fuzzy_cases, fuzzy_targets


def encode(ms: List[Match]) -> String:
    var parts = List[String]()
    for m in ms:
        var idx = List[String]()
        for i in m.matched_indexes:
            idx.append(String(i))
        parts.append(String(m.index) + ":" + ",".join(idx))
    return ";".join(parts)


def test_cmp_lst_017_fuzzy_ranks() raises:
    """CMP-LST-017: default (stable, by score) and unsorted filters."""
    var targets = fuzzy_targets()
    var cases = fuzzy_cases()
    for i in range(0, len(cases), 3):
        var term = cases[i]
        assert_equal(encode(find(term, targets)), cases[i + 1], term + " default")
        assert_equal(
            encode(find_no_sort(term, targets)), cases[i + 2], term + " unsorted"
        )


def test_cmp_lst_017_empty_pattern() raises:
    assert_equal(len(find("", fuzzy_targets())), 0)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
