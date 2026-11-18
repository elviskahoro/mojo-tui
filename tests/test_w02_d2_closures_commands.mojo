"""W0.2 tests — README D2: commands, callbacks, closures
(02-runtime §3.2, 03-components §3.2, 09-cobra §3.1).

Covers the closure capability findings and the commands-as-data decision:
typed lambdas exist and capture by reference; capturing closures can be
stored in generic struct fields and called later (within the captured
values' lifetime); named defs work through generic callable parameters;
callable trait types are constraints, not storable fields; `Cmd` is pure
data and can be inspected without running it.
"""

from std.testing import TestSuite, assert_true, assert_equal
from std.collections import List
from std.utils import Variant

from tui.tea.messages import Msg, KEY_UP
from tui.tea.cmd import Cmd, NoCmd, EmitCmd, TickCmd, QuitCmd


@fieldwise_init
struct AppMsg(Copyable, Movable):
    var n: Int


comptime AppMsgUnion = Variant[AppMsg]


# A generic struct storing a capturing closure (the D2 storage probe).
struct ClosureBox[F: (def(Int) -> Int) & ImplicitlyCopyable]:
    def __init__(out self, f: Self.F):
        self.f = f

    var f: Self.F

    def call(self, v: Int) -> Int:
        return self.f(v)


def add_offset(base: Int) -> Int:
    return base + 100


def call_withSeven[F: (def(Int) -> Int)](f: F, v: Int) -> Int:
    return f(v)


def test_w02_d2_readme_d2_lambda_takes_typed_arguments() raises:
    # W0.2 / README D2: lambdas require parenthesised, typed arguments.
    var f = lambda (x: Int) -> Int: x + 1
    assert_equal(f(41), 42)


def test_w02_d2_readme_d2_captures_are_by_reference() raises:
    # W0.2 / README D2: closures capture by reference — the captured
    # variable's *current* value is read at each call. This is why closures
    # must not escape their defining scope, and why commands are data.
    var n = 100
    var f = lambda (x: Int) -> Int: x + n
    assert_equal(f(1), 101)
    n = 0
    assert_equal(f(1), 1)


def test_w02_d2_readme_d2_closure_stored_in_generic_struct_field() raises:
    # W0.2 / README D2 / 09 §3.1: a capturing closure can be stored in a
    # generic struct field and called later, within the capture lifetime.
    var n = 5
    var box = ClosureBox(lambda (x: Int) -> Int: x + n)
    assert_equal(box.call(37), 42)


def test_w02_d2_09s1_named_def_through_generic_callable_parameter() raises:
    # W0.2 / README D2 / 09 §3.1: non-capturing named defs pass through
    # generic callable parameters (the future cobra callback shape).
    assert_equal(call_withSeven(add_offset, 7), 107)


def test_w02_d2_02s2_cmd_is_inspectable_data() raises:
    # W0.2 / README D2 / 02 §3.2 / 03 §3.2: commands are data; tests can
    # assert their shape without running them.
    var none_cmd = Cmd[AppMsgUnion].none()
    assert_true(none_cmd.is_none())
    assert_equal(none_cmd.kind(), "none")

    var emit_cmd = Cmd[AppMsgUnion].emit(Msg[AppMsgUnion].key(KEY_UP))
    assert_true(emit_cmd.is_emit())
    assert_equal(emit_cmd.kind(), "emit")

    var tick_cmd = Cmd[AppMsgUnion].tick(0.25)
    assert_true(tick_cmd.is_tick())
    var t = tick_cmd^.take_tick()
    assert_equal(t.delay_s, 0.25)

    var quit_cmd = Cmd[AppMsgUnion].quit()
    assert_true(quit_cmd.is_quit())
    assert_equal(quit_cmd.kind(), "quit")


def test_w02_d2_03s2_cmd_batch_holds_leaf_commands() raises:
    # W0.2 / README D2 / 03 §3.2: batch is data too — a list of leaf
    # commands, inspectable without execution. (One level only: a Cmd
    # variant member holding List[Cmd[A]] is mutually recursive and the
    # compiler cannot prove Deinitable for the field — see the decision
    # doc.)
    comptime Leaf = Variant[NoCmd, EmitCmd[AppMsgUnion], TickCmd, QuitCmd]
    var leaves = List[Leaf]()
    var n = NoCmd()
    leaves.append(Leaf(n^))
    leaves.append(Leaf(TickCmd(delay_s=0.01)))
    var batch_cmd = Cmd[AppMsgUnion].batch(leaves^)
    assert_true(batch_cmd.is_batch())
    var b = batch_cmd^.take_batch()
    assert_equal(len(b.items), 2)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
