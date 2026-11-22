"""The W3.3 shared demo app: a counter driven through the headless harness.

Imported by tests/test_w33_headless_harness.mojo (the RT-160/RT-161/RT-162
assertions) and by tools/goldens/w33_dump.mojo (which regenerates
tests/goldens/tea/harness/counter_frames.golden), so the golden and the
tests can never drift apart.

POD model and POD app message on purpose: the harness only moves POD
payloads across module instantiation boundaries (W0.2 spike finding; see
src/tea/harness.mojo and docs/decisions/w3-3-headless-harness.md).
"""

from std.utils import Variant

from tui.tea.messages import Msg, WindowSizeMsg
from tui.tea.cmd import Cmd
from tui.tea.harness import (
    HeadlessOptions,
    MemoryInput,
    TestProgram,
    run,
)


# Key codes the demo reacts to (ASCII code points; see
# tui.tea.harness.text_key_codes for the mapping).
comptime DEMO_KEY_PLUS = 43  # '+': count up
comptime DEMO_KEY_MINUS = 45  # '-': count down
comptime DEMO_KEY_PING = 112  # 'p': emit a PingMsg through a data command
comptime DEMO_KEY_TICK = 116  # 't': schedule one tick
comptime DEMO_KEY_QUIT = 113  # 'q': graceful quit


@fieldwise_init
struct PingMsg(Copyable, Movable):
    """App message: round-trips through an EmitCmd (D2)."""

    var n: Int


comptime HarnessDemoMsg = Variant[PingMsg]


@fieldwise_init
struct HarnessDemoModel(Copyable, Movable):
    """POD counter model: everything the W3.3 assertions read."""

    var count: Int
    var keys_seen: Int
    var pings_seen: Int
    var ticks_seen: Int
    var window_w: Int
    var window_h: Int
    var quitting: Bool


def new_demo_model() -> HarnessDemoModel:
    return HarnessDemoModel(
        count=0,
        keys_seen=0,
        pings_seen=0,
        ticks_seen=0,
        window_w=0,
        window_h=0,
        quitting=False,
    )


def harness_demo_update(
    mut model: HarnessDemoModel, var msg: Msg[HarnessDemoMsg]
) raises -> Cmd[HarnessDemoMsg]:
    if msg.is_key():
        var k = msg^.take_key()
        model.keys_seen += 1
        if k.key_code == DEMO_KEY_PLUS:
            model.count += 1
        elif k.key_code == DEMO_KEY_MINUS:
            model.count -= 1
        elif k.key_code == DEMO_KEY_PING:
            return Cmd[HarnessDemoMsg].emit(
                Msg[HarnessDemoMsg].app(HarnessDemoMsg(PingMsg(n=model.count)))
            )
        elif k.key_code == DEMO_KEY_TICK:
            return Cmd[HarnessDemoMsg].tick(0.25)
        elif k.key_code == DEMO_KEY_QUIT:
            model.quitting = True
            return Cmd[HarnessDemoMsg].quit()
        return Cmd[HarnessDemoMsg].none()
    if msg.is_window():
        # WindowSizeMsg reaches update (RT-006): record the injected size
        var sys = msg^.take_system()
        if sys.isa[WindowSizeMsg]():
            var w = sys.unsafe_get[WindowSizeMsg]().copy()
            model.window_w = w.width
            model.window_h = w.height
        return Cmd[HarnessDemoMsg].none()
    if msg.is_tick():
        _ = msg^.take_tick()
        model.ticks_seen += 1
        return Cmd[HarnessDemoMsg].none()
    if msg.is_app():
        var a = msg^.take_app()
        if a.isa[PingMsg]():
            _ = a^.unwrap[PingMsg]()
            model.pings_seen += 1
        return Cmd[HarnessDemoMsg].none()
    return Cmd[HarnessDemoMsg].none()


def harness_demo_view(model: HarnessDemoModel) raises -> String:
    return (
        "count: "
        + String(model.count)
        + " keys: "
        + String(model.keys_seen)
        + " pings: "
        + String(model.pings_seen)
        + " ticks: "
        + String(model.ticks_seen)
        + " size: "
        + String(model.window_w)
        + "x"
        + String(model.window_h)
    )


def run_counter_frames_scenario() raises -> String:
    """The golden scenario (RT-161): 10x5, TERM=xterm-256color, scripted
    input '+-+p+tq' — initial render, startup WindowSizeMsg, six keys
    (with one emit round-trip and one tick), graceful quit, final render.
    Returns the captured output bytes."""
    var program = TestProgram[HarnessDemoModel, HarnessDemoMsg](
        options=HeadlessOptions.with_window_size(10, 5),
        input=MemoryInput.from_string("+-+p+tq"),
    )
    var model = new_demo_model()
    run(model, program, harness_demo_update, harness_demo_view)
    return program.output.buffer()
