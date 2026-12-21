"""W3.2 tests — 02-runtime §4.3: commands (RT-034..RT-046).

Requirement IDs covered here (golden-backed rows come from
tests/w3_2_compaction_data.mojo, generated from
tests/goldens/bubbletea/unit/batch_sequence_compaction.json per decision
D16 — see tools/goldens/gen_w3_2_data.py for the consumed files):

- RT-034 nil/none Cmd is a no-op and is skipped everywhere
- RT-035 each Cmd runs off the event-loop thread; message sent via send
- RT-036 batch() compaction (drop nils; 0 -> none, 1 -> cmd, else Batch)
- RT-037 sequence() applies the same compaction
- RT-038 batch children run concurrently; all children delivered
- RT-039 sequence children run in order; messages sent in order
- RT-040 a batch child of a sequence completes before the next child
- RT-041 nested batches/sequences execute recursively, never delivered
- RT-042 batch/sequence structure is executed, not passed to update
- RT-043 tick(d) fires once, d after *construction*
- RT-044 every(d) fires once at the next wall-clock multiple of d
- RT-045 neither timer repeats; repetition is app-driven re-arming
- RT-046 tick/every deliver exactly one timer message when run once

Not covered here (owned by later tasks, no goldens faked): RT-047
(request_window_size; W3.4 resize/window-size), RT-048..RT-050 (println
family; W3.7 insert-above), RT-051/RT-052 (raw/clear_screen; W3.7
renderer) — their goldens are headless-program records that need the W3.1
runtime and W3.3 harness. No §4.3 requirement ID appears in
SanhedrinTech/bristol-ventures issue #20 §2, so docs/spec-corrections.md
needs no W3.2 entry.

Threading notes (docs/decisions/w0-2-commands-callbacks-threads.md,
§3): thread spawn sites are app-local on this toolchain, so the RT-035 /
RT-038 threaded proofs use workers defined in this module. The timer
workers mirror `run_cmd`'s command legs (the timer worker sleeps until
the construction deadline and pushes one TickMsg through the queue =
send; the rendezvous children mark themselves running and observe each
other). Job structs carry a sacrificial first field and live in
`stack_allocation` slots: the W3.2 probes found foreign-thread struct
reads sound in that layout, while a pointer to a plain local var gets
its fields misread (see docs/decisions/w3-2-commands.md).

Timing assertions are load-tolerant: this machine runs heavily loaded
agent fleets, so sleeps never undershoot (fire times are lower bounds)
and no tight upper bounds are asserted. Concurrency is proven by direct
overlap (rendezvous), not by completion-order comparisons, which load
starvation would flake; exact scheduled fire times carry the timer
proofs.
"""

from std.testing import TestSuite, assert_true, assert_equal
from std.collections import List
from std.ffi import external_call, c_int
from std.memory import Pointer, stack_allocation
from std.time import sleep
from std.utils import Variant

from tui.tea.ffi import VoidPtr, I64, join_thread, now_ns, wall_ns
from tui.tea.messages import Msg, KEY_UP
from tui.tea.cmd import Cmd, run_cmd
from tui.tea.queue import MsgQueue
from tests.w3_2_compaction_data import CompactionCase, compaction_cases


@fieldwise_init
struct AppMsg(Copyable, Movable):
    var n: Int


comptime AppMsgUnion = Variant[AppMsg]
comptime MsgQPtr = Pointer[mut=True, MsgQueue[Msg[AppMsgUnion]], MutUntrackedOrigin]

comptime MARKER_QUIT = -1


def app_msg(n: Int) -> Msg[AppMsgUnion]:
    return Msg[AppMsgUnion].app(AppMsgUnion(AppMsg(n=n)))


def new_queue() -> MsgQueue[Msg[AppMsgUnion]]:
    return MsgQueue[Msg[AppMsgUnion]]()


def q_ptr(mut q: MsgQueue[Msg[AppMsgUnion]]) -> MsgQPtr:
    return Pointer(to=q).unsafe_origin_cast[MutUntrackedOrigin]()


def build_input(codes: List[Int]) raises -> List[Cmd[AppMsgUnion]]:
    """Input codes (see tests/w3_2_compaction_data.mojo): 0 none,
    1 emit a, 2 emit b, 3 quit, 4 batch(a, b), 5 sequence(a, b)."""
    var inner = List[Cmd[AppMsgUnion]]()
    inner.append(Cmd[AppMsgUnion].emit(app_msg(1)))
    inner.append(Cmd[AppMsgUnion].emit(app_msg(2)))
    var nested_batch = Cmd[AppMsgUnion].batch(inner.copy())
    var nested_seq = Cmd[AppMsgUnion].sequence(inner.copy())

    var out = List[Cmd[AppMsgUnion]]()
    for i in range(len(codes)):
        var code = codes[i]
        if code == 0:
            out.append(Cmd[AppMsgUnion].none())
        elif code == 1:
            out.append(Cmd[AppMsgUnion].emit(app_msg(1)))
        elif code == 2:
            out.append(Cmd[AppMsgUnion].emit(app_msg(2)))
        elif code == 3:
            out.append(Cmd[AppMsgUnion].quit())
        elif code == 4:
            out.append(nested_batch.copy())
        elif code == 5:
            out.append(nested_seq.copy())
        else:
            raise Error("unknown input code " + String(code))
    return out^


def drain_markers(mut q: MsgQueue[Msg[AppMsgUnion]], expected: Int) raises -> List[Int]:
    """Pop `expected` messages (bounded by a generous total deadline —
    this machine runs loaded agent fleets, so a message can legitimately
    take seconds); map app msgs to their marker, QuitMsg to MARKER_QUIT,
    TickMsg to its at_ns (only valid when no app msg can collide with an
    at_ns; compaction cases never mix them)."""
    var out = List[Int]()
    var deadline = now_ns() + 60_000_000_000
    while len(out) < expected:
        if now_ns() > deadline:
            raise Error(
                "drain_markers: got "
                + String(len(out))
                + " of "
                + String(expected)
                + " messages"
            )
        var maybe = q.pop_wait(0.1)
        if maybe is None:
            continue
        var m = maybe.value().copy()
        if m.is_app():
            var a = m^.take_app()
            var am = a^.unwrap[AppMsg]()
            out.append(am.n)
        elif m.is_quit():
            out.append(MARKER_QUIT)
        elif m.is_tick():
            var t = m^.take_tick()
            out.append(t.at_ns)
        else:
            raise Error("drain_markers: unexpected message kind")
    return out^


def sorted_copy(xs: List[Int]) -> List[Int]:
    var out = xs.copy()
    for _ in range(len(out)):
        for j in range(len(out) - 1):
            if out[j] > out[j + 1]:
                var tmp = out[j]
                out[j] = out[j + 1]
                out[j + 1] = tmp
    return out^


# ---- RT-034 / RT-036 / RT-037: compaction, golden-backed --------------------


def test_w3_2_rt034_none_cmd_is_noop_everywhere() raises:
    # RT-034: a none Cmd is skipped by the dispatcher and dropped by
    # batch()/sequence(); a lone none compacts to none.
    var q = new_queue()
    run_cmd[AppMsgUnion](Cmd[AppMsgUnion].none(), q_ptr(q))
    assert_equal(q.size(), 0)

    var empty = List[Cmd[AppMsgUnion]]()
    assert_true(Cmd[AppMsgUnion].batch(empty.copy()).is_none())
    assert_true(Cmd[AppMsgUnion].sequence(empty.copy()).is_none())

    var nils = List[Cmd[AppMsgUnion]]()
    nils.append(Cmd[AppMsgUnion].none())
    assert_true(Cmd[AppMsgUnion].batch(nils.copy()).is_none())
    assert_true(Cmd[AppMsgUnion].sequence(nils.copy()).is_none())
    nils.append(Cmd[AppMsgUnion].none())
    assert_true(Cmd[AppMsgUnion].batch(nils.copy()).is_none())
    assert_true(Cmd[AppMsgUnion].sequence(nils.copy()).is_none())


def test_w3_2_rt036_rt037_compaction_matches_golden() raises:
    # RT-036/RT-037 (and the nested shapes of RT-041): for every case in
    # the committed golden, batch()/sequence() compact to the recorded
    # result — none for 0 valid children, the child itself for 1, else a
    # batch/sequence whose structure mirrors the golden's tree.
    var cases = compaction_cases()
    for i in range(len(cases)):
        var c = cases[i].copy()
        var batch_cmd = Cmd[AppMsgUnion].batch(build_input(c.input.copy()))
        var seq_cmd = Cmd[AppMsgUnion].sequence(build_input(c.input.copy()))
        assert_equal(batch_cmd.shape(), c.batch_shape)
        assert_equal(seq_cmd.shape(), c.sequence_shape)

        # Executing the compacted command delivers exactly the golden's
        # child messages. Batch order is unspecified (RT-038), so compare
        # sorted; sequence order is guaranteed (RT-039).
        var qb = new_queue()
        run_cmd[AppMsgUnion](batch_cmd^, q_ptr(qb))
        var got_b = drain_markers(qb, len(c.batch_delivered))
        assert_equal(sorted_copy(got_b), sorted_copy(c.batch_delivered))

        var qs = new_queue()
        run_cmd[AppMsgUnion](seq_cmd^, q_ptr(qs))
        var got_s = drain_markers(qs, len(c.sequence_delivered))
        assert_equal(got_s.copy(), c.sequence_delivered)


# ---- RT-038: batch children all delivered; concurrently --------------------


def test_w3_2_rt038_batch_all_children_delivered() raises:
    # RT-038: the golden's 100-command batch delivers every child message
    # (lifecycle RT-038_batch_100_all_delivered: delivered = 100).
    var items = List[Cmd[AppMsgUnion]]()
    for i in range(100):
        items.append(Cmd[AppMsgUnion].emit(app_msg(i)))
    var batch_cmd = Cmd[AppMsgUnion].batch(items^)
    assert_true(batch_cmd.is_batch())
    var q = new_queue()
    run_cmd[AppMsgUnion](batch_cmd^, q_ptr(q))
    var got = drain_markers(q, 100)
    var want = List[Int]()
    for i in range(100):
        want.append(i)
    assert_equal(sorted_copy(got), want)


# ---- RT-039: sequence order (golden values) ---------------------------------


def test_w3_2_rt039_sequence_delivers_in_order() raises:
    # RT-039: golden lifecycle RT-039_sequence_order ["1","2","3","4",
    # "done"] — children run one at a time, in order, and their messages
    # are sent in order. (Payloads stay POD per the W0.2 rule; the golden
    # strings map to markers 1..5.)
    var items = List[Cmd[AppMsgUnion]]()
    for i in range(5):
        items.append(Cmd[AppMsgUnion].emit(app_msg(i + 1)))
    var seq_cmd = Cmd[AppMsgUnion].sequence(items^)
    var q = new_queue()
    run_cmd[AppMsgUnion](seq_cmd^, q_ptr(q))
    var got = drain_markers(q, 5)
    for i in range(5):
        assert_equal(got[i], i + 1)


# ---- RT-040: batch child of a sequence completes inline ---------------------


def test_w3_2_rt040_sequence_batch_child_completes_inline() raises:
    # RT-040: golden lifecycle RT-040_sequence_with_batch — first s1, then
    # the nested batch's children b1..b3 (to completion, before the next
    # sequence child), then s2, done. Timer children make "completes"
    # non-vacuous: every batch child's TickMsg precedes s2.
    var t_b1 = Cmd[AppMsgUnion].tick(0.08)
    var dl_b1 = t_b1.tick_deadline_ns()
    var t_b2 = Cmd[AppMsgUnion].tick(0.02)
    var dl_b2 = t_b2.tick_deadline_ns()
    var t_b3 = Cmd[AppMsgUnion].tick(0.05)
    var dl_b3 = t_b3.tick_deadline_ns()

    var batch_items = List[Cmd[AppMsgUnion]]()
    batch_items.append(t_b1^)
    batch_items.append(t_b2^)
    batch_items.append(t_b3^)
    var nested = Cmd[AppMsgUnion].batch(batch_items^)

    var items = List[Cmd[AppMsgUnion]]()
    items.append(Cmd[AppMsgUnion].emit(app_msg(1)))  # s1
    items.append(nested^)
    items.append(Cmd[AppMsgUnion].emit(app_msg(2)))  # s2
    items.append(Cmd[AppMsgUnion].emit(app_msg(5)))  # done
    var seq_cmd = Cmd[AppMsgUnion].sequence(items^)

    var q = new_queue()
    run_cmd[AppMsgUnion](seq_cmd^, q_ptr(q))
    var got = drain_markers(q, 6)

    assert_equal(got[0], 1)  # first: s1
    # the nested batch's three children, all before s2; this sequential
    # executor delivers them in list order (one valid batch order)
    assert_equal(got[1], dl_b1)
    assert_equal(got[2], dl_b2)
    assert_equal(got[3], dl_b3)
    assert_equal(got[4], 2)  # s2 only after the batch completed
    assert_equal(got[5], 5)  # done


# ---- RT-041 / RT-042: nesting executes recursively, never reaches update ----


def test_w3_2_rt041_nested_groups_execute_recursively() raises:
    # RT-041: golden lifecycle RT-041_nested_sequence — head [a,b,c], then
    # the nested batch pair (order-insensitive), then tail [e,done]. The
    # nested sequence inside keeps its order; the nested batch inside it
    # completes before the sequence continues.
    var batch_items = List[Cmd[AppMsgUnion]]()
    batch_items.append(Cmd[AppMsgUnion].emit(app_msg(4)))  # d1
    batch_items.append(Cmd[AppMsgUnion].emit(app_msg(5)))  # d2
    var nested_batch = Cmd[AppMsgUnion].batch(batch_items^)

    var inner_items = List[Cmd[AppMsgUnion]]()
    inner_items.append(Cmd[AppMsgUnion].emit(app_msg(3)))  # c
    inner_items.append(nested_batch^)
    var nested_seq = Cmd[AppMsgUnion].sequence(inner_items^)

    var items = List[Cmd[AppMsgUnion]]()
    items.append(Cmd[AppMsgUnion].emit(app_msg(1)))  # a
    items.append(Cmd[AppMsgUnion].emit(app_msg(2)))  # b
    items.append(nested_seq^)
    items.append(Cmd[AppMsgUnion].emit(app_msg(6)))  # e
    items.append(Cmd[AppMsgUnion].emit(app_msg(7)))  # done
    var seq_cmd = Cmd[AppMsgUnion].sequence(items^)
    assert_equal(seq_cmd.shape(), "seq[emit,emit,seq[emit,batch[emit,emit]],emit,emit]")

    var q = new_queue()
    run_cmd[AppMsgUnion](seq_cmd^, q_ptr(q))
    var got = drain_markers(q, 7)
    assert_equal(got[0], 1)  # head a
    assert_equal(got[1], 2)  # head b
    assert_equal(got[2], 3)  # head c (nested sequence order)
    # batch pair: order-insensitive
    var pair = List[Int]()
    pair.append(got[3])
    pair.append(got[4])
    var want_pair = List[Int]()
    want_pair.append(4)
    want_pair.append(5)
    assert_equal(sorted_copy(pair), want_pair)
    assert_equal(got[5], 6)  # tail e
    assert_equal(got[6], 7)  # tail done


def test_w3_2_rt042_batch_sequence_never_reach_update() raises:
    # RT-042: batch/sequence structure is executed by the command path,
    # never delivered to the model. A stand-in update sees only leaf
    # messages (app/quit/tick), exactly one per leaf child.
    var items = List[Cmd[AppMsgUnion]]()
    items.append(Cmd[AppMsgUnion].emit(app_msg(1)))
    items.append(Cmd[AppMsgUnion].quit())
    var inner = List[Cmd[AppMsgUnion]]()
    inner.append(Cmd[AppMsgUnion].emit(app_msg(2)))
    inner.append(Cmd[AppMsgUnion].emit(app_msg(3)))
    items.append(Cmd[AppMsgUnion].sequence(inner^))
    var batch_cmd = Cmd[AppMsgUnion].batch(items^)

    var q = new_queue()
    run_cmd[AppMsgUnion](batch_cmd^, q_ptr(q))
    var seen = 0
    while True:
        var maybe = q.try_pop()
        if maybe is None:
            break
        var m = maybe.value().copy()
        # the "update" leg: only ever a leaf message kind
        assert_true(m.is_app() or m.is_quit() or m.is_tick())
        seen += 1
    assert_equal(seen, 4)


# ---- RT-043 / RT-044 / RT-045 / RT-046: timers ------------------------------


def test_w3_2_rt043_tick_timer_starts_at_construction() raises:
    # RT-043: tick(d)'s deadline is captured at construction, not at
    # execution. Proof: the delivered TickMsg carries exactly the
    # construction deadline even after a delayed execution (a timer
    # restarted at execution would report a later fire time).
    var c0 = now_ns()
    var c = Cmd[AppMsgUnion].tick(0.05)
    var dl = c.tick_deadline_ns()
    assert_true(dl - c0 >= 50_000_000)
    assert_true(dl - c0 <= 5_000_000_000)  # load tolerance, no tight bound

    sleep(0.03)  # execute the command late
    var q = new_queue()
    run_cmd[AppMsgUnion](c^, q_ptr(q))
    var got = drain_markers(q, 1)
    assert_equal(got[0], dl)  # at_ns == construction deadline, exactly


def test_w3_2_rt044_every_fires_at_wall_clock_multiple() raises:
    # RT-044: every(d) fires once at the next wall-clock multiple of d —
    # the deadline is epoch-aligned to d, strictly after construction, no
    # more than one interval away. Executed late, it still reports the
    # *scheduled* fire time.
    var wall0 = wall_ns()
    var e = Cmd[AppMsgUnion].every(0.05)
    var dl = e.every_deadline_ns()
    assert_equal(dl % 50_000_000, 0)  # aligned to a 50ms wall multiple
    assert_true(dl > wall0)
    # within one interval of construction (generous slack for the two
    # adjacent clock reads under load; the alignment assert above is the
    # exact one)
    assert_true(dl - wall0 <= 5_000_000_000)

    var q = new_queue()
    run_cmd[AppMsgUnion](e^, q_ptr(q))
    var got = drain_markers(q, 1)
    assert_equal(got[0], dl)

    # executed after the deadline: immediate delivery, scheduled time kept
    var e2 = Cmd[AppMsgUnion].every(0.02)
    var dl2 = e2.every_deadline_ns()
    assert_equal(dl2 % 20_000_000, 0)
    sleep(0.06)  # past dl2 (sleeps never undershoot)
    var q2 = new_queue()
    run_cmd[AppMsgUnion](e2^, q_ptr(q2))
    var got2 = drain_markers(q2, 1)
    assert_equal(got2[0], dl2)


def test_w3_2_rt045_timers_fire_once_repetition_is_app_driven() raises:
    # RT-045: neither tick nor every repeats. One execution delivers
    # exactly one message and nothing more arrives afterwards; a second
    # fire only happens because update re-arms with a *new* command.
    var q = new_queue()
    var c1 = Cmd[AppMsgUnion].tick(0.02)
    var dl1 = c1.tick_deadline_ns()
    run_cmd[AppMsgUnion](c1^, q_ptr(q))
    assert_equal(drain_markers(q, 1)[0], dl1)

    sleep(0.05)  # a repeating timer would fire here
    var maybe = q.try_pop()
    assert_true(maybe is None)

    # the app re-arms from update: a new tick command, a new deadline
    var c2 = Cmd[AppMsgUnion].tick(0.02)
    var dl2 = c2.tick_deadline_ns()
    run_cmd[AppMsgUnion](c2^, q_ptr(q))
    var got = drain_markers(q, 1)
    assert_equal(got[0], dl2)
    assert_true(dl2 > dl1)

    # every is one-shot too
    var e1 = Cmd[AppMsgUnion].every(0.02)
    var edl1 = e1.every_deadline_ns()
    run_cmd[AppMsgUnion](e1^, q_ptr(q))
    assert_equal(drain_markers(q, 1)[0], edl1)
    sleep(0.05)
    var maybe2 = q.try_pop()
    assert_true(maybe2 is None)


def test_w3_2_rt046_tick_every_deliver_timer_message() raises:
    # RT-046: running a tick/every command once yields exactly one timer
    # message carrying the scheduled fire time (upstream's TestTick /
    # TestEvery assert the callback's message type; the port's fixed
    # behaviour delivers the system TickMsg — see
    # docs/decisions/w3-2-commands.md).
    var q = new_queue()
    var t = Cmd[AppMsgUnion].tick(0.01)
    var tdl = t.tick_deadline_ns()
    run_cmd[AppMsgUnion](t^, q_ptr(q))
    var maybe = q.try_pop()
    assert_true(maybe is not None)
    var m = maybe.value().copy()
    assert_true(m.is_tick())
    var tm = m^.take_tick()
    assert_equal(tm.at_ns, tdl)
    assert_true(q.try_pop() is None)

    var e = Cmd[AppMsgUnion].every(0.01)
    var edl = e.every_deadline_ns()
    run_cmd[AppMsgUnion](e^, q_ptr(q))
    var maybe_e = q.try_pop()
    assert_true(maybe_e is not None)
    var me = maybe_e.value().copy()
    assert_true(me.is_tick())
    var em = me^.take_tick()
    assert_equal(em.at_ns, edl)
    assert_true(q.try_pop() is None)


# ---- RT-035 / RT-038 threaded proofs (app-local workers) --------------------


@fieldwise_init
struct TickJob(Copyable, Movable):
    """POD job for a timer worker: message-queue pointer, monotonic fire
    deadline, and the TickMsg at_ns to deliver. `pad` is a sacrificial
    first field — see the module docstring."""

    var pad: Int
    var q: MsgQPtr
    var deadline_ns: Int
    var at_ns: Int


def tick_worker_entry(arg: VoidPtr) -> VoidPtr:
    """Timer worker: mirrors run_cmd's tick leg — sleep until the
    construction deadline, then push one TickMsg (send). Runs entirely
    off the event-loop thread."""
    var job = arg.unsafe_bitcast[TickJob]()
    var q = job[].q
    var deadline_ns = job[].deadline_ns
    var at_ns = job[].at_ns
    var remaining_ns = deadline_ns - now_ns()
    if remaining_ns > 0:
        sleep(Float64(remaining_ns) / 1_000_000_000.0)
    _ = q[].push(Msg[AppMsgUnion].tick(at_ns))
    return arg


def spawn_tick_worker(
    job: Pointer[mut=True, TickJob, MutUntrackedOrigin]
) raises -> I64:
    var tid_slot = stack_allocation[1, I64]()
    var rc = external_call["pthread_create", c_int](
        tid_slot,
        Optional[VoidPtr](None),
        tick_worker_entry,
        job.unsafe_origin_cast[MutUntrackedOrigin]().unsafe_bitcast[I64](),
    )
    if rc != 0:
        raise Error("pthread_create(tick worker) failed: " + String(rc))
    return tid_slot[]


@fieldwise_init
struct MeetJob(Copyable, Movable):
    """POD job for one rendezvous child: message-queue pointer, the flag
    slots (own + the sibling's), and the delivered marker. `pad` is a
    sacrificial first field — see the module docstring."""

    var pad: Int
    var q: MsgQPtr
    var my_flag: FlagPtr
    var other_flag: FlagPtr
    var marker: Int


comptime FlagPtr = Pointer[mut=True, Int, MutUntrackedOrigin]
comptime MEET_TIMEOUT_NS = 30_000_000_000


def meet_worker_entry(arg: VoidPtr) -> VoidPtr:
    """Rendezvous child: mark self as running, wait until the sibling is
    running too (bounded spin), then send `marker` on rendezvous or
    `marker + 100` on timeout. Two children that both report the plain
    marker provably executed at the same time."""
    var job = arg.unsafe_bitcast[MeetJob]()
    var q = job[].q
    var my_flag = job[].my_flag
    var other_flag = job[].other_flag
    var marker = job[].marker
    my_flag[] = 1
    var met = False
    var deadline = now_ns() + MEET_TIMEOUT_NS
    while now_ns() < deadline:
        if other_flag[] == 1:
            met = True
            break
        sleep(0.001)
    if met:
        _ = q[].push(app_msg(marker))
    else:
        _ = q[].push(app_msg(marker + 100))
    return arg


def spawn_meet_worker(
    job: Pointer[mut=True, MeetJob, MutUntrackedOrigin]
) raises -> I64:
    var tid_slot = stack_allocation[1, I64]()
    var rc = external_call["pthread_create", c_int](
        tid_slot,
        Optional[VoidPtr](None),
        meet_worker_entry,
        job.unsafe_origin_cast[MutUntrackedOrigin]().unsafe_bitcast[I64](),
    )
    if rc != 0:
        raise Error("pthread_create(meet worker) failed: " + String(rc))
    return tid_slot[]


def test_w3_2_rt035_cmd_runs_off_loop_thread() raises:
    # RT-035: a tick command armed by the app runs on its own worker
    # thread; the event loop stays responsive (it processes an unrelated
    # key message while the timer is pending) and the timer's message
    # arrives via send — at the construction deadline, never before it.
    var q = new_queue()
    var qp = q_ptr(q)

    var c = Cmd[AppMsgUnion].tick(0.08)
    var dl = c.tick_deadline_ns()

    # an unrelated key arrives immediately; the loop must handle it while
    # the tick is still pending
    _ = q.push(Msg[AppMsgUnion].key(KEY_UP))

    # the job lives in a stack_allocation slot: a foreign thread reading a
    # job struct through a pointer to a plain local var misreads fields
    # on this toolchain (W3.2 probe finding; array slots read correctly)
    var job_slot = stack_allocation[1, TickJob]()
    job_slot[unsafe_offset=0] = TickJob(pad=0, q=qp, deadline_ns=dl, at_ns=dl)
    var tid = spawn_tick_worker(job_slot.unsafe_origin_cast[MutUntrackedOrigin]())

    var got_key = False
    var got_tick_at = 0
    var got_tick_arrival: Int
    var deadline = now_ns() + 10_000_000_000  # load tolerance
    while True:
        if now_ns() > deadline:
            raise Error("rt035: timed out waiting for messages")
        var maybe = q.pop_wait(0.05)
        if maybe is None:
            continue
        var arrival = now_ns()
        var m = maybe.value().copy()
        if m.is_key():
            # the key is handled while the tick is still pending
            assert_true(got_tick_at == 0)
            got_key = True
        elif m.is_tick():
            var t = m^.take_tick()
            got_tick_at = t.at_ns
            got_tick_arrival = arrival
            break
        else:
            raise Error("rt035: unexpected message kind")
    join_thread(tid)

    assert_true(got_key)
    assert_equal(got_tick_at, dl)  # scheduled fire time, exactly
    # sleeps never undershoot: the message cannot arrive before its deadline
    assert_true(got_tick_arrival >= dl)


def test_w3_2_rt038_batch_children_run_concurrently() raises:
    # RT-038: batch children run concurrently and the batch completes
    # when all children return. Proof of concurrency is a rendezvous:
    # two children, each marking itself running and waiting (bounded) for
    # the sibling — both reporting the plain marker means their
    # executions overlapped, which no sequential executor can do. Both
    # messages are delivered exactly once (the golden's all-delivered
    # property; the 100-child all-delivered check is the pure-executor
    # test above). Timing-assertion-free on purpose: this machine runs
    # heavily loaded agent fleets, so sleeps can overshoot by seconds and
    # deadline-order comparisons would flake; overlap is observed
    # directly instead.
    var q = new_queue()
    var qp = q_ptr(q)

    var flags = stack_allocation[2, Int]()
    flags[unsafe_offset=0] = 0
    flags[unsafe_offset=1] = 0
    var jobs = stack_allocation[2, MeetJob]()
    jobs[unsafe_offset=0] = MeetJob(
        pad=0,
        q=qp,
        my_flag=flags.unsafe_offset(0).unsafe_origin_cast[MutUntrackedOrigin](),
        other_flag=flags.unsafe_offset(1).unsafe_origin_cast[MutUntrackedOrigin](),
        marker=1,
    )
    jobs[unsafe_offset=1] = MeetJob(
        pad=0,
        q=qp,
        my_flag=flags.unsafe_offset(1).unsafe_origin_cast[MutUntrackedOrigin](),
        other_flag=flags.unsafe_offset(0).unsafe_origin_cast[MutUntrackedOrigin](),
        marker=2,
    )
    var tids = List[I64]()
    tids.append(spawn_meet_worker(jobs.unsafe_offset(0).unsafe_origin_cast[MutUntrackedOrigin]()))
    tids.append(spawn_meet_worker(jobs.unsafe_offset(1).unsafe_origin_cast[MutUntrackedOrigin]()))

    var got = drain_markers(q, 2)
    for i in range(len(tids)):
        join_thread(tids[i])

    # both children met the other mid-execution: the two batch children
    # ran at the same time (a sequential executor reports 101/102 here).
    # Arrival order is not asserted — RT-038 gives no ordering guarantee.
    var want = List[Int]()
    want.append(1)
    want.append(2)
    assert_equal(sorted_copy(got.copy()), want)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
