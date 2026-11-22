"""W3.5 tests — the message filter protocol (02-runtime §4.8).

Requirement IDs covered here (each also appears in the test names below):

- RT-097  the filter receives (current model, msg) before internal
  handling and update; its return replaces the message; None drops it
- RT-098  a filter can veto QuitMsg (TestTeaWithFilter: N quits vetoed,
  then accepted) — pinned by goldens/bubbletea/lifecycle.json
  RT-098_filter_vetoes_quit ("vetoed quit #1..#3", "accepted quit")
- RT-099  an implausible WindowSizeMsg is dropped before the filter runs
  (goldens lifecycle.json RT-072_plausible_window_size — the filter_saw
  list and the full plausibility table — and
  program/resize_implausible_dropped.json: 5000x1 and -1x5 dropped,
  15x5 delivered)

The filter is a local callable with the shape the filters module
docstring pins (Mojo 1.2 cannot store closures in struct fields, W0.2
spike): `def filter(mut model, var msg) -> Optional[Msg]`. The loop below
is the concrete W3.5 mini-loop; the real run loop (W3.1) calls its
filter at exactly the same point.
"""

from std.collections import List
from std.testing import TestSuite, assert_equal, assert_true
from std.utils import Variant

from tui.tea.messages import KEY_DOWN, KEY_UP, Msg
from tui.tea.filters import is_plausible_window_size


# ---------------------------------------------------------------------------
# The app: a tiny model + message union (all POD payloads, D1)


@fieldwise_init
struct PingMsg(Copyable, Movable):
    """App message: used to prove a filter may replace a system message
    with an app message (RT-097)."""

    var marker: Int


comptime FilterMsg = Variant[PingMsg]


@fieldwise_init
struct FilterModel(Movable):
    """Plain-data model: what the filter and update observe."""

    var count: Int  # KEY_UP +1 / KEY_DOWN -1, applied by update
    var updays_seen: Int
    var pings_seen: Int
    var quit_handled: Bool
    var vetoes_seen: Int  # the veto filter's counter
    var filter_saw_count: Int  # the count the filter observed (RT-097)
    var ticks_dropped: Int
    var events: List[String]  # the golden's event stream
    var filter_saw_dims: List[String]  # window sizes that reached the filter


def model_update(mut model: FilterModel, var msg: Msg[FilterMsg]) raises:
    """The update step (after the filter, after internal handling)."""
    if msg.is_key():
        var k = msg^.take_key()
        if k.key_code == KEY_UP:
            model.count += 1
            model.updays_seen += 1
        elif k.key_code == KEY_DOWN:
            model.count -= 1
            model.updays_seen += 1
    elif msg.is_app():
        var p = msg^.take_app()
        _ = p^.unwrap[PingMsg]()
        model.pings_seen += 1
    elif msg.is_quit():
        # Internal handling stops the loop before update in the real
        # runtime; the mini-loop records the accepted quit the same way
        # the golden's events do (RT-098).
        model.quit_handled = True
        model.events.append("accepted quit")


# ---------------------------------------------------------------------------
# The filters (local callables, the protocol's shape)


def veto_first_quits_filter(
    mut model: FilterModel, var msg: Msg[FilterMsg]
) raises -> Optional[Msg[FilterMsg]]:
    """RT-098 (TestTeaWithFilter): veto the first three QuitMsgs, accept
    the fourth. Non-quit messages pass through unchanged."""
    if msg.is_quit():
        if model.vetoes_seen < 3:
            model.vetoes_seen += 1
            model.events.append("vetoed quit #" + String(model.vetoes_seen))
            return Optional[Msg[FilterMsg]](None)  # the veto (nil return)
    return Optional[Msg[FilterMsg]](msg^)


def replace_up_with_ping_filter(
    mut model: FilterModel, var msg: Msg[FilterMsg]
) raises -> Optional[Msg[FilterMsg]]:
    """RT-097: the filter observes the CURRENT model (pre-update count)
    and its return replaces the message: KEY_UP becomes PingMsg."""
    if msg.is_key():
        var probe = msg.copy()  # explicit copy: take_key consumes
        var k = probe^.take_key()
        if k.key_code == KEY_UP:
            model.filter_saw_count = model.count  # pre-update model
            return Optional[Msg[FilterMsg]](
                Msg[FilterMsg].app(FilterMsg(PingMsg(marker=7)))
            )
    return Optional[Msg[FilterMsg]](msg^)


def drop_ticks_filter(
    mut model: FilterModel, var msg: Msg[FilterMsg]
) raises -> Optional[Msg[FilterMsg]]:
    """RT-097: None drops the message before update ever sees it."""
    if msg.is_tick():
        model.ticks_dropped += 1
        return Optional[Msg[FilterMsg]](None)
    return Optional[Msg[FilterMsg]](msg^)


# ---------------------------------------------------------------------------
# The concrete mini-loop: the head of upstream's message loop (tea.go
# ~L786): drop implausible window sizes, then the filter, then internal
# handling, then update.


def run_filtered(
    mut model: FilterModel, msgs: List[Msg[FilterMsg]], which: String
) raises:
    """Run `msgs` through the W3.5 loop head with the named filter.

    RT-099: implausible WindowSizeMsg is dropped BEFORE the filter; the
    filter_saw_dims list records every size that reached the filter,
    exactly like goldens/lifecycle.json RT-072_plausible_window_size.
    """
    for i in range(len(msgs)):
        var msg = msgs[i].copy()
        # 1. RT-099: drop implausible window sizes before anything else.
        # (take_window consumes; a plausible size is reconstituted
        # losslessly — WindowSizeMsg is pure data.)
        if msg.is_window():
            var w = msg^.take_window()
            if not is_plausible_window_size(w.width, w.height):
                continue
            var dims = String(w.width) + "x" + String(w.height)
            model.filter_saw_dims.append(dims)
            msg = Msg[FilterMsg].window(w.width, w.height)
        # 2. RT-097: the filter, on the current model.
        var filtered = Optional[Msg[FilterMsg]](None)
        if which == "veto":
            filtered = veto_first_quits_filter(model, msg^)
        elif which == "replace":
            filtered = replace_up_with_ping_filter(model, msg^)
        elif which == "drop":
            filtered = drop_ticks_filter(model, msg^)
        else:
            filtered = Optional[Msg[FilterMsg]](msg^)
        # 3. RT-097: None drops the message.
        if filtered is None:
            continue
        # 4. Internal handling, then update.
        var handled = filtered.value().copy()
        model_update(model, handled^)


def fresh_model() raises -> FilterModel:
    var events = List[String]()
    var dims = List[String]()
    return FilterModel(
        count=0,
        updays_seen=0,
        pings_seen=0,
        quit_handled=False,
        vetoes_seen=0,
        filter_saw_count=-1,
        ticks_dropped=0,
        events=events^,
        filter_saw_dims=dims^,
    )


def assert_str_list_equal(
    mut got: List[String], mut want: List[String], what: String
) raises:
    """assert_equal fallback for List[String] (element-wise, no copies)."""
    assert_equal(len(got), len(want), what + ": length")
    for i in range(len(want)):
        assert_true(got[i] == want[i], what + ": item " + String(i))


# ---------------------------------------------------------------------------
# RT-099 / RT-072: the golden plausibility table and drop-before-filter


def test_rt099_plausibility_table_matches_golden() raises:
    # Every row of goldens/lifecycle.json RT-072_plausible_window_size.
    var table = List[Tuple[Int, Int, Bool]]()
    for row in [
        (80, 24, True),
        (0, 0, True),
        (500, 200, True),
        (-1, 24, False),
        (80, -1, False),
        (5000, 1, False),
        (23000, 23000, False),
        (29000, 29000, False),
        (2000, 2000, False),
        (4096, 1, True),
        (4097, 1, False),
        (1, 4096, True),
        (1, 4097, False),
        (4096, 256, True),
        (4096, 257, False),
        (1024, 1024, True),
        (1025, 1024, False),
        (2, 3, True),
    ]:
        table.append(row)
    for row in table:
        var want = row[2]
        assert_equal(
            is_plausible_window_size(row[0], row[1]),
            want,
            "plausibility(" + String(row[0]) + "x" + String(row[1]) + ")",
        )


def test_rt099_implausible_window_dropped_before_filter() raises:
    # The same table, fed through the loop: the filter sees exactly the
    # golden's filter_saw list ["80x24","0x0","500x200","4096x1",
    # "1x4096","4096x256","1024x1024","2x3"] — implausible sizes never
    # reach the filter (RT-099).
    var msgs = List[Msg[FilterMsg]]()
    for row in [
        (80, 24),
        (0, 0),
        (500, 200),
        (-1, 24),
        (80, -1),
        (5000, 1),
        (23000, 23000),
        (29000, 29000),
        (2000, 2000),
        (4096, 1),
        (4097, 1),
        (1, 4096),
        (1, 4097),
        (4096, 256),
        (4096, 257),
        (1024, 1024),
        (1025, 1024),
        (2, 3),
    ]:
        msgs.append(Msg[FilterMsg].window(row[0], row[1]))
    var model = fresh_model()
    run_filtered(model, msgs, "veto")
    var want = List[String]()
    for s in [
        "80x24",
        "0x0",
        "500x200",
        "4096x1",
        "1x4096",
        "4096x256",
        "1024x1024",
        "2x3",
    ]:
        want.append(String(s))
    assert_str_list_equal(
        model.filter_saw_dims, want, "filter_saw must match the golden"
    )


def test_rt099_resize_implausible_dropped_golden() raises:
    # goldens program/resize_implausible_dropped.json: 5000x1 and -1x5
    # are dropped (no update, no redraw); 15x5 is delivered.
    var msgs = List[Msg[FilterMsg]]()
    msgs.append(Msg[FilterMsg].window(5000, 1))
    msgs.append(Msg[FilterMsg].window(-1, 5))
    msgs.append(Msg[FilterMsg].window(15, 5))
    var model = fresh_model()
    run_filtered(model, msgs, "veto")
    var want = List[String]()
    want.append(String("15x5"))
    assert_str_list_equal(
        model.filter_saw_dims, want, "only the plausible 15x5 survives"
    )


# ---------------------------------------------------------------------------
# RT-097: filter position and replacement


def test_rt097_filter_receives_current_model_before_update() raises:
    # The filter runs on the CURRENT model, before update: KEY_UP becomes
    # a ping (no count change), KEY_DOWN passes through (count 0 -> -1),
    # so the final KEY_UP's filter observes the pre-update count -1, not
    # the post-update 0 (RT-097's "current model" wording).
    var msgs = List[Msg[FilterMsg]]()
    msgs.append(Msg[FilterMsg].key(KEY_UP))  # replaced by ping; count stays 0
    msgs.append(Msg[FilterMsg].key(KEY_DOWN))  # passes; count 0 -> -1
    msgs.append(Msg[FilterMsg].key(KEY_UP))  # filter must observe -1
    var model = fresh_model()
    run_filtered(model, msgs, "replace")
    assert_equal(model.filter_saw_count, -1, "filter saw the pre-update model")
    assert_equal(model.count, -1)
    assert_equal(model.pings_seen, 2, "both KEY_UPs were replaced by pings")
    assert_equal(model.updays_seen, 1, "only the KEY_DOWN reached update as a key")


def test_rt097_filter_return_replaces_message() raises:
    # KEY_UP is replaced by PingMsg: update never sees the key, and the
    # ping's app branch runs instead (RT-097).
    var msgs = List[Msg[FilterMsg]]()
    msgs.append(Msg[FilterMsg].key(KEY_UP))
    var model = fresh_model()
    run_filtered(model, msgs, "replace")
    assert_equal(model.updays_seen, 0, "the key never reached update")
    assert_equal(model.pings_seen, 1, "the replacement did")


def test_rt097_filter_none_drops_message() raises:
    # A None return drops the message before update (RT-097).
    var msgs = List[Msg[FilterMsg]]()
    msgs.append(Msg[FilterMsg].tick(1))
    msgs.append(Msg[FilterMsg].tick(2))
    var model = fresh_model()
    run_filtered(model, msgs, "drop")
    assert_equal(model.ticks_dropped, 2)
    assert_equal(model.updays_seen, 0, "dropped messages never update")


# ---------------------------------------------------------------------------
# RT-098: the Quit veto


def test_rt098_filter_vetoes_quit_then_accepts() raises:
    # TestTeaWithFilter / lifecycle.json RT-098_filter_vetoes_quit: three
    # vetoes, then the fourth quit is accepted and ends the program.
    var msgs = List[Msg[FilterMsg]]()
    msgs.append(Msg[FilterMsg].quit(0))
    msgs.append(Msg[FilterMsg].quit(0))
    msgs.append(Msg[FilterMsg].quit(0))
    msgs.append(Msg[FilterMsg].quit(0))
    var model = fresh_model()
    run_filtered(model, msgs, "veto")
    var want = List[String]()
    for s in [
        "vetoed quit #1",
        "vetoed quit #2",
        "vetoed quit #3",
        "accepted quit",
    ]:
        want.append(String(s))
    assert_str_list_equal(model.events, want, "events must match the golden stream")
    assert_true(model.quit_handled, "the accepted quit ends the program")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
