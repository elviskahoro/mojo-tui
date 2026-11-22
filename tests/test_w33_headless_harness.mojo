"""W3.3 tests — headless test harness, in-memory input/output
(02-runtime §4.15).

Requirement IDs covered here (each appears in the test names below and
in the comment above its test):

- RT-160 (02 §4.15): a program with in-memory input and output
  (non-tty) runs end-to-end — no raw mode, size from the configured
  window size (WithWindowSize equivalent), output captured in the
  writer.
- RT-161 (02 §4.15): output for a given view sequence with fixed env
  (TERM=xterm-256color) and size is byte-deterministic, enabling
  golden tests (byte-compared against tests/w33_golden_data.mojo).
- RT-162 (02 §4.15): the teatest-equivalent harness — TestProgram-style
  session with `send`, `type_text`, `wait_for(predicate, timeout)`,
  `final_model`, `final_output`, `quit`, initial term size.

App models here are POD on purpose (W0.2 finding #2: non-POD payloads
are corrupted across cross-module generic instantiations until the
upstream compiler fix lands); the harness module docstring records the
constraint.
"""

from std.collections import List
from std.testing import TestSuite, assert_equal, assert_true
from std.utils import Variant

from tui.tea.cmd import Cmd, EmitCmd, NoCmd, QuitCmd, TickCmd
from tui.tea.messages import Msg
from tui.tea.teatest import (
    HeadlessOptions,
    HeadlessSession,
    TestWriter,
    clip_columns,
    run_headless,
    step,
    wait_for,
    write_frame,
)

from tests.w33_golden_data import w33_golden_frames, w33_golden_frame_count


# ---- app 1: the panel (keys, window size, emit round-trip, quit) ----------


@fieldwise_init
struct ResetMsg(Copyable, Movable):
    """App message: reset the counter; the handler also quits (code 0)."""

    var marker: Int


comptime PanelMsg = Variant[ResetMsg]


@fieldwise_init
struct PanelModel(Copyable, Movable):
    var count: Int
    var last_w: Int
    var last_h: Int
    var resets: Int
    var keys_seen: Int
    var window_first: Bool


def panel_update(mut m: PanelModel, var msg: Msg[PanelMsg]) raises -> Cmd[PanelMsg]:
    if msg.is_window():
        var w = msg^.take_window()
        m.last_w = w.width
        m.last_h = w.height
        # the window size must be the first message the program sees
        m.window_first = m.keys_seen == 0
        return Cmd[PanelMsg].none()
    if msg.is_key():
        var k = msg^.take_key()
        m.keys_seen += 1
        if k.key_code == 43:  # '+'
            m.count += 1
        elif k.key_code == 45:  # '-'
            m.count -= 1
        elif k.key_code == 114:  # 'r': reset round-trips through a data command
            return Cmd[PanelMsg].emit(Msg[PanelMsg].app(PanelMsg(ResetMsg(marker=0))))
        elif k.key_code == 113:  # 'q'
            return Cmd[PanelMsg].quit(7)
        return Cmd[PanelMsg].none()
    if msg.is_quit():
        var q = msg^.take_quit()
        return Cmd[PanelMsg].quit(q.code)
    if msg.is_app():
        var a = msg^.take_app()
        if a.isa[ResetMsg]():
            _ = a^.unwrap[ResetMsg]()
            m.count = 0
            m.resets += 1
            return Cmd[PanelMsg].quit(0)
        return Cmd[PanelMsg].none()
    return Cmd[PanelMsg].none()


def panel_view(m: PanelModel) raises -> String:
    var count = m.count
    var w = m.last_w
    var h = m.last_h
    return "count: " + String(count) + "\nsize: " + String(w) + "x" + String(h)


def new_panel() -> PanelModel:
    return PanelModel(
        count=0, last_w=0, last_h=0, resets=0, keys_seen=0, window_first=False
    )


def panel_script() -> List[Msg[PanelMsg]]:
    """The golden scenario script: up, up, down, reset(emit -> quit)."""
    var script = List[Msg[PanelMsg]]()
    script.append(Msg[PanelMsg].key(43))
    script.append(Msg[PanelMsg].key(43))
    script.append(Msg[PanelMsg].key(45))
    script.append(Msg[PanelMsg].key(114))
    return script^


def golden_opts() -> HeadlessOptions:
    """The golden scenario config: TERM=xterm-256color, 8x3 (the size
    clipping shows: 'size: 8x3' is 9 columns, clipped to 'size: 8x')."""
    return HeadlessOptions(width=8, height=3)


def _bytes_of(s: String) -> List[UInt8]:
    var buf = List[UInt8](capacity=s.byte_length())
    for b in s.bytes():
        buf.append(b)
    return buf^


def _assert_bytes_equal(a: String, b: String) raises:
    var ba = _bytes_of(a)
    var bb = _bytes_of(b)
    if len(ba) != len(bb):
        raise Error(
            "byte length mismatch: " + String(len(ba)) + " vs " + String(len(bb))
        )
    for i in range(len(ba)):
        if ba[i] != bb[i]:
            raise Error(
                "byte mismatch at "
                + String(i)
                + ": "
                + String(Int(ba[i]))
                + " vs "
                + String(Int(bb[i]))
            )


# ---- app 2: the countdown (virtual-clock ticks, emit, quit) ---------------


@fieldwise_init
struct LiftoffMsg(Copyable, Movable):
    var marker: Int


comptime CountdownMsg = Variant[LiftoffMsg]


@fieldwise_init
struct CountdownModel(Copyable, Movable):
    var n: Int
    var ticks_seen: Int
    var last_at_ns: Int
    var liftoffs: Int


def countdown_update(
    mut m: CountdownModel, var msg: Msg[CountdownMsg]
) raises -> Cmd[CountdownMsg]:
    if msg.is_window():
        # start the timer: one tick every 50 ms of virtual time
        return Cmd[CountdownMsg].tick(0.05)
    if msg.is_tick():
        var t = msg^.take_tick()
        m.ticks_seen += 1
        m.last_at_ns = t.at_ns
        if m.n > 0:
            m.n -= 1
        if m.n == 0:
            return Cmd[CountdownMsg].emit(
                Msg[CountdownMsg].app(CountdownMsg(LiftoffMsg(marker=0)))
            )
        return Cmd[CountdownMsg].tick(0.05)
    if msg.is_app():
        var a = msg^.take_app()
        if a.isa[LiftoffMsg]():
            _ = a^.unwrap[LiftoffMsg]()
            m.liftoffs += 1
            return Cmd[CountdownMsg].quit(0)
        return Cmd[CountdownMsg].none()
    return Cmd[CountdownMsg].none()


def countdown_view(m: CountdownModel) raises -> String:
    var n = m.n
    return "T-minus " + String(n)


# ---- app 3: batch leaves (emit + tick in one batch command) ---------------


@fieldwise_init
struct PingMsg(Copyable, Movable):
    var marker: Int


@fieldwise_init
struct PongMsg(Copyable, Movable):
    var marker: Int


comptime BatchMsg = Variant[PingMsg, PongMsg]


@fieldwise_init
struct BatchModel(Copyable, Movable):
    var pings: Int
    var pongs: Int
    var ticks: Int
    var last_at_ns: Int


def batch_update(mut m: BatchModel, var msg: Msg[BatchMsg]) raises -> Cmd[BatchMsg]:
    if msg.is_window():
        # one batch command: emit Ping now, schedule a tick 250 ms of
        # virtual time later (D2 leaf commands only — no nested batches)
        var leaves = List[Variant[NoCmd, EmitCmd[BatchMsg], TickCmd, QuitCmd]]()
        leaves.append(
            Variant[NoCmd, EmitCmd[BatchMsg], TickCmd, QuitCmd](
                EmitCmd[BatchMsg](msg=Msg[BatchMsg].app(BatchMsg(PingMsg(marker=0))))
            )
        )
        leaves.append(
            Variant[NoCmd, EmitCmd[BatchMsg], TickCmd, QuitCmd](TickCmd(delay_s=0.25))
        )
        return Cmd[BatchMsg].batch(leaves^)
    if msg.is_tick():
        var t = msg^.take_tick()
        m.ticks += 1
        m.last_at_ns = t.at_ns
        return Cmd[BatchMsg].none()
    if msg.is_app():
        var a = msg^.take_app()
        if a.isa[PingMsg]():
            _ = a^.unwrap[PingMsg]()
            m.pings += 1
            return Cmd[BatchMsg].emit(Msg[BatchMsg].app(BatchMsg(PongMsg(marker=0))))
        if a.isa[PongMsg]():
            _ = a^.unwrap[PongMsg]()
            m.pongs += 1
        return Cmd[BatchMsg].none()
    return Cmd[BatchMsg].none()


def batch_view(m: BatchModel) raises -> String:
    return "batch"


# ---- tests -----------------------------------------------------------------


def test_w33_rt160_end_to_end_in_memory_run() raises:
    # RT-160 (02 §4.15): the whole program runs end-to-end on in-memory
    # input/output: scripted keys, the reset emit round-trip, quit from
    # the reset handler, every frame captured in the writer — and no
    # terminal was ever touched: the output contains no ESC byte, i.e.
    # no raw-mode/alt-screen/mouse/query sequence was emitted (there is
    # no tty to drive at all).
    var session = run_headless(
        new_panel(),
        panel_script(),
        golden_opts(),
        panel_update,
        panel_view,
    )
    var final = session.final_model()
    assert_equal(final.count, 0)  # +, +, -, then reset to 0
    assert_equal(final.resets, 1)  # the emit round-trip applied
    assert_equal(session.quit_code, 0)
    assert_equal(session.steps, 6)  # window, +, +, -, r, ResetMsg
    var out = session.final_output()
    assert_true(out.byte_length() > 0)
    var buf = _bytes_of(out)
    for i in range(len(buf)):
        if buf[i] == 0x1B:
            raise Error("raw-mode/escape byte in headless output at " + String(i))
    assert_equal(out.count("count: 2"), 1)  # the peak frame is in there
    assert_equal(out.count("count: 0"), 2)  # first and final frames


def test_w33_rt160_size_comes_from_window_size_option() raises:
    # RT-160 (02 §4.15): the program size comes from the configured
    # window size (WithWindowSize equivalent) — no terminal query
    # happens — and the WindowSizeMsg is the first message the program
    # sees. Different options give different sizes.
    for size in [(33, 11), (80, 24)]:
        var opts = HeadlessOptions(width=size[0], height=size[1])
        var session = run_headless(
            new_panel(),
            panel_script(),
            opts,
            panel_update,
            panel_view,
        )
        var final = session.final_model()
        assert_equal(final.last_w, size[0])
        assert_equal(final.last_h, size[1])
        assert_true(final.window_first)  # size delivered before any key
        assert_equal(session.term(), "xterm-256color")  # pinned env


def test_w33_rt160_virtual_clock_ticks_are_deterministic() raises:
    # RT-160 (02 §4.15): a timed program runs end-to-end without any
    # wall clock: Cmd.tick schedules on the harness virtual clock, the
    # countdown finishes, the liftoff emit round-trips and quits — in
    # microseconds, deterministically (same numbers every run).
    var model = CountdownModel(n=3, ticks_seen=0, last_at_ns=-1, liftoffs=0)
    var empty = List[Msg[CountdownMsg]]()
    var session = run_headless(
        model^,
        empty^,
        HeadlessOptions(),
        countdown_update,
        countdown_view,
    )
    var final = session.final_model()
    assert_equal(final.n, 0)
    assert_equal(final.ticks_seen, 3)
    assert_equal(final.liftoffs, 1)
    assert_equal(final.last_at_ns, 150_000_000)  # ticks at 50/100/150 ms
    assert_equal(session.steps, 5)  # window, 3 ticks, LiftoffMsg
    assert_equal(session.quit_code, 0)


def test_w33_rt160_batch_command_leaves_execute_in_order() raises:
    # RT-160 (02 §4.15): a batch command's leaves all execute — emits
    # re-enter the queue, ticks schedule on the virtual clock — and the
    # program still finishes end-to-end.
    var model = BatchModel(pings=0, pongs=0, ticks=0, last_at_ns=-1)
    var empty = List[Msg[BatchMsg]]()
    var session = run_headless(
        model^,
        empty^,
        HeadlessOptions(),
        batch_update,
        batch_view,
    )
    var final = session.final_model()
    assert_equal(final.pings, 1)
    assert_equal(final.pongs, 1)
    assert_equal(final.ticks, 1)
    assert_equal(final.last_at_ns, 250_000_000)  # 0 + 250 ms virtual
    assert_equal(session.steps, 4)  # window, Ping, Pong, Tick


def test_w33_rt161_same_inputs_give_byte_identical_output() raises:
    # RT-161 (02 §4.15): fixed env (TERM=xterm-256color), fixed size
    # (8x3) and the same view sequence produce byte-identical output
    # across runs — three independent runs agree exactly, including the
    # writer's write-call count.
    var run1 = run_headless(
        new_panel(),
        panel_script(),
        golden_opts(),
        panel_update,
        panel_view,
    )
    var run2 = run_headless(
        new_panel(),
        panel_script(),
        golden_opts(),
        panel_update,
        panel_view,
    )
    var run3 = run_headless(
        new_panel(),
        panel_script(),
        golden_opts(),
        panel_update,
        panel_view,
    )
    var out1 = run1.final_output()
    var out2 = run2.final_output()
    var out3 = run3.final_output()
    _assert_bytes_equal(out1, out2)
    _assert_bytes_equal(out2, out3)
    assert_equal(run1.out.writes(), run2.out.writes())


def test_w33_rt161_frame_encoding_is_pure_in_views_and_size() raises:
    # RT-161 (02 §4.15): the frame encoder is a pure function of (view,
    # width, height): lines clip to width display columns (wide chars
    # count 2 via string_width) and height lines are kept, CRLF per line.
    var w = TestWriter()
    write_frame(w, "0123456789ABCDEF\nsecond\nthird\nfourth", 10, 2)
    assert_equal(w.output(), "0123456789\r\nsecond\r\n")
    assert_equal(clip_columns("日本語ABC", 4), "日本")  # 2+2 columns
    assert_equal(clip_columns("abc", 10), "abc")  # under width: verbatim
    assert_equal(clip_columns("abcdef", 0), "")


def test_w33_rt161_output_matches_committed_golden_bytes() raises:
    # RT-161 (02 §4.15): the golden scenario's output byte-matches the
    # committed golden (tests/w33_golden_data.mojo) — the harness's own
    # regression golden, generated from this exact scenario
    # (TERM=xterm-256color, 8x3, the panel script). The upstream
    # bubbletea program/* goldens additionally need the W3.1 renderer
    # wiring and are listed as remaining work, not faked here.
    var session = run_headless(
        new_panel(),
        panel_script(),
        golden_opts(),
        panel_update,
        panel_view,
    )
    var out = session.final_output()
    _assert_bytes_equal(out, w33_golden_frames)
    assert_equal(session.steps, w33_golden_frame_count)


def test_w33_rt162_send_wait_for_final_model_final_output() raises:
    # RT-162 (02 §4.15): the teatest-equivalent session: send keys,
    # wait_for(predicate, timeout) steps until the captured output
    # matches, final_model/final_output read the end state, and the
    # initial term size is the configured one (20x10).
    var session = HeadlessSession[PanelMsg, PanelModel](
        new_panel(), HeadlessOptions(width=20, height=10)
    )
    assert_equal(session.width(), 20)  # initial term size
    assert_equal(session.height(), 10)
    session.send(Msg[PanelMsg].key(43))
    session.send(Msg[PanelMsg].key(43))
    session.send(Msg[PanelMsg].key(43))
    var matched = wait_for(
        session,
        panel_update,
        panel_view,
        lambda (s: String) -> Bool: s.count("count: 3") > 0,
        5.0,
    )
    assert_true(matched)
    assert_equal(session.final_model().count, 3)
    var out = session.final_output()
    assert_equal(out.count("count: 3"), 1)
    # size from the options reached the model
    assert_equal(session.final_model().last_w, 20)
    assert_equal(session.final_model().last_h, 10)


def test_w33_rt162_type_text_maps_runes_to_key_messages() raises:
    # RT-162 (02 §4.15): type_text queues one KeyMsg per rune, carrying
    # the rune's code point; driving a session with typed text updates
    # the model exactly like the equivalent key script.
    var session = HeadlessSession[PanelMsg, PanelModel](new_panel(), HeadlessOptions())
    session.type_text("+-+")
    # pending[0] is the WindowSizeMsg; pending[1] is the first typed
    # rune '+' (code point 43) as a KeyMsg.
    var probe = session.pending[1].copy()
    assert_true(probe.is_key())
    var k = probe^.take_key()
    assert_equal(k.key_code, 43)
    var matched = wait_for(
        session,
        panel_update,
        panel_view,
        lambda (s: String) -> Bool: s.count("count: 1") > 0,
        5.0,
    )
    assert_true(matched)
    assert_equal(session.final_model().count, 1)


def test_w33_rt162_wait_for_returns_false_when_never_matches() raises:
    # RT-162 (02 §4.15): wait_for(predicate, timeout) returns False when
    # the predicate never matches — bounded by the drained input (the
    # single-threaded adaptation of the teatest timeout: once the input
    # is exhausted the output is final), never a hang.
    var session = HeadlessSession[PanelMsg, PanelModel](new_panel(), HeadlessOptions())
    session.send(Msg[PanelMsg].key(43))
    var matched = wait_for(
        session,
        panel_update,
        panel_view,
        lambda (s: String) -> Bool: s.count("never-rendered") > 0,
        5.0,
    )
    assert_true(not matched)
    assert_equal(session.final_model().count, 1)  # still stepped fully
    assert_equal(session.steps, 2)  # window + the one key


def test_w33_rt162_quit_helper_ends_program_with_final_frame() raises:
    # RT-162 (02 §4.15): the quit helper queues a QuitMsg; the app
    # answers it with Cmd.quit(code) and the final frame is still
    # rendered — then stepping reports the program as done.
    var session = HeadlessSession[PanelMsg, PanelModel](new_panel(), HeadlessOptions())
    session.quit(3)
    var more = True
    while more:
        more = step(session, panel_update, panel_view)
    assert_true(session.quit_requested)
    assert_equal(session.quit_code, 3)
    assert_equal(session.steps, 2)  # window + QuitMsg
    var out = session.final_output()
    assert_true(out.byte_length() > 0)  # frames were rendered
    assert_equal(out.count("count: 0"), 2)  # both frames rendered the view
    assert_true(not step(session, panel_update, panel_view))  # done


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
