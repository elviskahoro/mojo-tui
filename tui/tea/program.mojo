"""tui.tea.program: W0.2 spike — the model contract and thread context.

Intended to hold the generic runtime loop (`run_loop`) and the worker
bodies (input feeder, ticker, command worker). It does not, and cannot,
in Mojo 1.2.0: **values of generic types are corrupted when they move
between a generic function instantiated in one module and the same types
instantiated in another module** (messages lose payload data; SIGBUS or
silent wrong results). Every generic function that touches `Msg[A]` /
`Cmd[A]` / `MsgQueue[Msg[A]]` must therefore be instantiated in the *same
module* as the application that uses it. The examples
(`examples/counter.mojo`, `examples/countdown.mojo`) contain the canonical
loop and worker implementations to copy per application until the compiler
is fixed; the decision doc records the details.

What is safe to keep here (no cross-module value flow):
- the `Model` trait: the contract documentation. Trait dispatch *calls*
  across modules also crash today, so applications pass behavior as
  callable parameters instead (see the examples).
- `ThreadCtx[A]`: the plain-data context the worker threads read.
"""

from std.collections import Deque
from std.memory import Pointer

from tui.tea.messages import Msg
from tui.tea.cmd import Cmd
from tui.tea.queue import MsgQueue


trait Model:
    """The application contract (02-runtime §3.2), Mojo 1.2 shape.

    Traits cannot take parameters in Mojo 1.2, but `comptime` members give
    the associated-type pattern the sketch wanted from
    `trait Model(Movable)`; bodiless trait requirements no longer parse, so
    every method carries a default body. Cross-module trait dispatch
    through a generic function crashes at runtime (spike finding), so the
    examples pass `update`/`view`/`should_quit` as callable parameters
    instead; this trait documents the same contract for when that is fixed.
    """

    comptime Message: Copyable & Deinitable

    def update(mut self, var msg: Msg[Self.Message]) raises -> Cmd[Self.Message]:
        return Cmd[Self.Message].none()

    def view(self) -> String:
        return ""

    def should_quit(self) -> Bool:
        return False


@fieldwise_init
struct ThreadCtx[A: Copyable & Deinitable](Copyable, Movable):
    """Everything the worker threads need, in one pinned struct.

    The app creates the queues and this context on its main frame, hands
    `Pointer(to=ctx)` (bitcast to `VoidPtr`) to each thread, and joins the
    threads before returning — so the pointers stay valid throughout.
    """

    var msg_queue: Pointer[mut=True, MsgQueue[Msg[Self.A]], MutUntrackedOrigin]
    var cmd_queue: Pointer[mut=True, MsgQueue[Cmd[Self.A]], MutUntrackedOrigin]
    var input_keys: Deque[Int]
    var input_delay_s: Float64
    var n_ticks: Int
    var tick_interval_s: Float64
