"""W0.2 tests — README D1: the closed message union (02-runtime §3.1,
03-components §3.1).

Covers: Msg holds either a system event or the app-defined type; borrowing
is_* checks; consuming take_* accessors; a component-style union nested as
the app message; counter and countdown update behaviour on the union.
"""

from std.testing import TestSuite, assert_true, assert_equal
from std.utils import Variant

from tui.tea.messages import Msg, KEY_UP, KEY_DOWN, KEY_QUIT


@fieldwise_init
struct ResetMsg(Copyable, Movable):
    var marker: Int


@fieldwise_init
struct SpinnerTickMsg(Copyable, Movable):
    var id: Int


# 03-components §3.1: the app message embeds a component-style union.
comptime BubblesMsg = Variant[SpinnerTickMsg]
comptime AppMsg = Variant[BubblesMsg, ResetMsg]


@fieldwise_init
struct CounterModel(Copyable, Movable):
    var count: Int
    var quitting: Bool


def counter_update(mut model: CounterModel, var msg: Msg[AppMsg]) raises -> Bool:
    """Returns True when the message was a key the model recognises."""
    if msg.is_key():
        var k = msg^.take_key()
        if k.key_code == KEY_UP:
            model.count += 1
        elif k.key_code == KEY_DOWN:
            model.count -= 1
        elif k.key_code == KEY_QUIT:
            model.quitting = True
        return True
    return False


def test_w02_d1_readme_d1_msg_holds_system_event() raises:
    # W0.2 / README D1 / 02 §3.1: a message can be a terminal event.
    var m = Msg[AppMsg].key(KEY_UP)
    assert_true(m.is_system())
    assert_true(not m.is_app())
    assert_true(m.is_key())
    assert_true(not m.is_tick())


def test_w02_d1_readme_d1_msg_holds_app_message() raises:
    # W0.2 / README D1 / 02 §3.1: a message can be the app-defined type.
    var m = Msg[AppMsg].app(AppMsg(ResetMsg(marker=3)))
    assert_true(m.is_app())
    assert_true(not m.is_system())
    assert_true(not m.is_key())


def test_w02_d1_03s1_component_union_nests_inside_app_message() raises:
    # W0.2 / README D1 / 03 §3.1: component messages live inside the app's
    # closed union; the app routes them without type erasure.
    var m = Msg[AppMsg].app(AppMsg(BubblesMsg(SpinnerTickMsg(id=9))))
    assert_true(m.is_app())
    var a = m^.take_app()
    assert_true(a.isa[BubblesMsg]())
    var b = a^.unwrap[BubblesMsg]()
    var s = b^.unwrap[SpinnerTickMsg]()
    assert_equal(s.id, 9)


def test_w02_d1_02s1_counter_updates_on_key_messages() raises:
    # W0.2 / README D1 / 02 §3.2: the counter model consumes key messages.
    var model = CounterModel(count=0, quitting=False)
    assert_true(counter_update(model, Msg[AppMsg].key(KEY_UP)^))
    assert_true(counter_update(model, Msg[AppMsg].key(KEY_UP)^))
    assert_true(counter_update(model, Msg[AppMsg].key(KEY_DOWN)^))
    assert_equal(model.count, 1)
    assert_true(not model.quitting)


def test_w02_d1_02s1_counter_quit_on_quit_key() raises:
    var model = CounterModel(count=0, quitting=False)
    assert_true(counter_update(model, Msg[AppMsg].key(KEY_QUIT)^))
    assert_true(model.quitting)


def test_w02_d1_02s1_tick_messages_carry_fire_time() raises:
    # W0.2 / README D1 / 02 §3.1: timer fires are system messages.
    var m = Msg[AppMsg].tick(123456)
    assert_true(m.is_tick())
    var t = m^.take_tick()
    assert_equal(t.at_ns, 123456)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
