"""RT-097, RT-098 / #126: filters as closed data kinds."""

from std.testing import TestSuite, assert_equal, assert_true

from tui.tea.filters import (
    FILTER_DROP_KEYS,
    FILTER_DROP_TICKS,
    FILTER_VETO_QUIT,
    MsgFilter,
)
from tui.tea.options import ProgramOptions
from tui.tea.messages import KEY_QUIT, KEY_UP, Msg


def test_rt_098_veto_quit_n_times() raises:
    """RT-098: the first N quits are vetoed, the next passes."""
    var f = MsgFilter(FILTER_VETO_QUIT, 2)
    assert_true(f.apply(Msg[Int].quit()) == None)
    assert_true(f.apply(Msg[Int].quit()) == None)
    assert_true(f.apply(Msg[Int].quit()) != None)
    assert_true(f.apply(Msg[Int].tick(1)) != None)


def test_rt_097_drop_kinds() raises:
    """RT-097: a None return drops the message; others pass through."""
    var t = MsgFilter(FILTER_DROP_TICKS)
    assert_true(t.apply(Msg[Int].tick(5)) == None)
    assert_true(t.apply(Msg[Int].key(KEY_UP)) != None)
    var k = MsgFilter(FILTER_DROP_KEYS)
    k.key_codes.append(KEY_QUIT)
    assert_true(k.apply(Msg[Int].key(KEY_QUIT)) == None)
    assert_true(k.apply(Msg[Int].key(KEY_UP)) != None)
    assert_equal(Msg[Int].key(KEY_UP).key_code(), KEY_UP)


def test_rt_097_option_holds_filter() raises:
    """RT-097/RT-096: with_filter stores data; a later call overrides."""
    var o = ProgramOptions()
    assert_equal(o.filter.kind, 0)
    o.with_filter(MsgFilter(FILTER_VETO_QUIT, 1))
    o.with_filter(MsgFilter(FILTER_DROP_TICKS))
    assert_equal(o.filter.kind, FILTER_DROP_TICKS)
    assert_true(o.filter.apply(Msg[Int].tick(1)) == None)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
