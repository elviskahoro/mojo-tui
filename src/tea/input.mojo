"""tui.tea.input: the program's input reader thread (02-runtime §4.2;
README D4).

The W3.1 input source is event-level and scripted (byte decoding is W3.6's
input translation): a `ScriptedInput` is a list of POD `InputEvent`s plus
optional pre-declared read-error texts. The delivery thread runs a genuine
poll(2)-based read loop over a data/cancel pipe pair (the W1.2 cancelable
-reader shape), so the shutdown behaviour the spec pins is real: cancelling
wakes the reader (RT-031), a reader that never wakes is abandoned after
500 ms (RT-032), and a read error terminates the program (RT-033).

Toolchain constraints (probes for this task; see
docs/decisions/w3-1-program-lifecycle.md):

- **Foreign threads misread Mojo struct fields intermittently** (a `List`
  length read back as 2305843009213693952 in one layout). The thread
  therefore touches only raw memory: a heap word array (fds, mode, event
  count, the events themselves, preallocated pollfd storage) plus a
  pointer-slot array, both owned by `Program` and filled on the main
  thread.
- **`stack_allocation` crashes on a foreign pthread** (no Mojo frame): the
  pollfd buffer is a slice of the heap word array instead.
- **`Pointer + n` is element-offset**, and `struct pollfd` is
  `{int fd; short events; short revents;}` — the pollfd lives at words
  [4..6) and is passed as `words + 4`.
- The thread is push-only into the concrete `MsgQueue[InputEvent]` (the
  W0.2-proven producer shape); the main loop drains and translates.
"""

from std.collections import List
from std.ffi import external_call, c_int, c_uint
from std.memory import Pointer, stack_allocation, Allocation, alloc, dealloc, Layout
from std.sys import size_of

from tui.tea.ffi import RawMutex
from tui.tea.queue import MsgQueue
from tui.term.tty import pipe_fds, close_fd, write_fd, POLLIN


comptime I64 = Scalar[DType.int64]
comptime I32 = Scalar[DType.int32]
comptime I16 = Scalar[DType.int16]

# Event kinds (POD; the main loop translates these to Msg members).
comptime INPUT_KEY = 1
comptime INPUT_WINDOW = 2
comptime INPUT_ERROR = 3
comptime INPUT_MODE_REPORT = 4  # a = mode, b = value (private namespace)

comptime INPUT_FOCUS = 5  # a = 1 focused / 0 blurred
# a = x, b = y | button << 16 | action << 24 (MOUSE_* in tea.messages)
comptime INPUT_MOUSE = 6
comptime INPUT_CURSOR_POSITION = 7  # a = x, b = y
comptime INPUT_KEYBOARD_ENHANCEMENTS = 8  # a = flags
# String-carrying events: `a` indexes `ProgramOptions.input_texts`.
comptime INPUT_PASTE = 9  # a = text
comptime INPUT_CLIPBOARD = 10  # a = text, b = selection byte ('c' / 'p')
comptime INPUT_BACKGROUND_COLOR = 11  # a = 0xRRGGBB
comptime INPUT_FOREGROUND_COLOR = 12  # a = 0xRRGGBB
comptime INPUT_CURSOR_COLOR = 13  # a = 0xRRGGBB
comptime INPUT_CAPABILITY = 14  # a = text
comptime INPUT_TERMINAL_VERSION = 15  # a = text
comptime INPUT_PROGRAM_STATUS_SUPPORT = 16  # a = 1 supported / 0 not
# Reader-side pause (not delivered): a = milliseconds. Lets scripted runs
# span real frame ticks (RT-116 parking tests).
comptime INPUT_DELAY = 17

# Reader modes.
comptime INPUT_MODE_SCRIPT = 0  # deliver events, then block until cancel
comptime INPUT_MODE_STUCK = 1  # never wake on cancel (RT-032's timeout case)


@fieldwise_init
struct InputEvent(Copyable, Movable):
    """One pre-decoded input event. INPUT_ERROR carries the index into the
    source's `error_texts` (declared on the main thread; foreign threads
    must not allocate)."""

    var kind: Int
    var a: Int
    var b: Int


comptime WordsPtr = Pointer[mut=True, I64, MutUntrackedOrigin]
comptime SlotsPtr = Pointer[mut=True, WordsPtr, MutUntrackedOrigin]

# Word layout of the raw ctx:
#   0: data fd, 1: cancel fd, 2: mode, 3: n_events
#   4..6: preallocated struct pollfd (fd at byte 32, events byte 36,
#         revents byte 38)
#   6: reader done cell (0 running, 1 clean, 2 error), 7: delivered count
#   8..: events, 3 words each (kind, a, b)
# The done/delivered cells live here (not in a struct) because foreign
# threads must not read Mojo struct fields and main's polling loop must
# not get its load cached: raw-word loads through pointers refresh
# (probe-verified, same as the control block), struct-field loads were
# observed cached across loop iterations.
comptime INPUT_CTX_HEADER_WORDS = 8
comptime INPUT_CTX_MAX_EVENTS = 128
comptime INPUT_W_DONE = 6
comptime INPUT_W_DELIVERED = 7


def fill_input_words(
    words: WordsPtr,
    data_fd: Int,
    cancel_fd: Int,
    mode: Int,
    var events: List[InputEvent],
) raises:
    """Main-thread fill of the raw word array."""

    var n = len(events)
    if INPUT_CTX_HEADER_WORDS + 3 * n > INPUT_CTX_MAX_EVENTS:
        raise Error("scripted input exceeds the ctx word budget")
    words[unsafe_offset=0] = Int64(data_fd)
    words[unsafe_offset=1] = Int64(cancel_fd)
    words[unsafe_offset=2] = Int64(mode)
    words[unsafe_offset=3] = Int64(n)
    words[unsafe_offset=4] = 0
    words[unsafe_offset=5] = 0
    words[unsafe_offset=INPUT_W_DONE] = 0
    words[unsafe_offset=INPUT_W_DELIVERED] = 0
    for i in range(n):
        words[unsafe_offset=INPUT_CTX_HEADER_WORDS + 3 * i] = Int64(events[i].kind)
        words[unsafe_offset=INPUT_CTX_HEADER_WORDS + 3 * i + 1] = Int64(events[i].a)
        words[unsafe_offset=INPUT_CTX_HEADER_WORDS + 3 * i + 2] = Int64(events[i].b)


def _input_poll(slots: SlotsPtr, fd: Int, timeout_ms: Int) -> Int:
    """poll(2) one fd into the ctx's preallocated pollfd words (words 4/5;
    the pollfd starts at byte 32 = word 4)."""

    var words = slots[unsafe_offset=1]
    var i32v = words.unsafe_bitcast[I32]()
    i32v[unsafe_offset=8] = I32(fd)  # .fd at byte 32
    var i16v = words.unsafe_bitcast[I16]()
    i16v[unsafe_offset=18] = I16(POLLIN)  # .events at byte 36
    i16v[unsafe_offset=19] = I16(0)  # .revents at byte 38
    var rc = external_call["poll", c_int](words.unsafe_offset(4), c_int(1), c_int(timeout_ms))
    return Int(rc)


def _input_wload(slots: SlotsPtr, word_idx: Int) -> Int:
    var words = slots[unsafe_offset=1]
    return Int(words[unsafe_offset=word_idx])


def tea_input_entry(arg: SlotsPtr) -> SlotsPtr:
    """The input read loop (directly named, non-generic, spawned from this
    module — the pthread entry rules from the W0.2 spike).

    C-level only: raw word loads, plain stores into the shared cells, queue
    pushes, poll(2). No Mojo struct field reads, no stack_allocation, no
    allocation.
    """

    var q = arg[unsafe_offset=0].unsafe_bitcast[MsgQueue[InputEvent]]()
    var words = arg[unsafe_offset=1]
    var n = Int(words[unsafe_offset=3])
    var delivered = 0
    var errored = False
    for i in range(n):
        var kind = Int(words[unsafe_offset=INPUT_CTX_HEADER_WORDS + 3 * i])
        var a = Int(words[unsafe_offset=INPUT_CTX_HEADER_WORDS + 3 * i + 1])
        var b = Int(words[unsafe_offset=INPUT_CTX_HEADER_WORDS + 3 * i + 2])
        if kind == INPUT_DELAY:
            var left = a
            while left > 0:
                var chunk = min(left, 100)
                _ = external_call["usleep", c_int](c_uint(chunk * 1000))
                left -= chunk
            continue
        var ev = InputEvent(kind=kind, a=a, b=b)
        _ = q[].push(ev^)
        delivered += 1
        if kind == INPUT_ERROR:
            # A read error stops the read loop (RT-033): the main side
            # translates the event and terminates the program.
            errored = True
            break
    words[unsafe_offset=INPUT_W_DELIVERED] = Int64(delivered)
    if errored:
        words[unsafe_offset=INPUT_W_DONE] = 2
        return arg
    var mode = _input_wload(arg, 2)
    if mode == INPUT_MODE_STUCK:
        # RT-032's unresponsive reader: poll the data fd forever,
        # ignoring the cancel pipe; shutdown abandons it after 500 ms.
        var data_fd = _input_wload(arg, 0)
        while True:
            var rc = _input_poll(arg, data_fd, 100)
            if rc > 0:
                pass
    else:
        # The cancelable reader: block until the cancel pipe is written.
        var cancel_fd = _input_wload(arg, 1)
        while True:
            var rc = _input_poll(arg, cancel_fd, 100)
            if rc > 0:
                break
    words[unsafe_offset=INPUT_W_DONE] = 1
    return arg


def spawn_input_thread(arg: SlotsPtr) raises -> Int:
    """pthread_create with the directly named entry (same module)."""

    var tid_slot = stack_allocation[1, I64]()
    var rc = external_call["pthread_create", c_int](
        tid_slot,
        Optional[Pointer[mut=True, I64, MutUntrackedOrigin]](None),
        tea_input_entry,
        arg.unsafe_bitcast[I64](),
    )
    if rc != 0:
        raise Error("pthread_create(input) failed with code " + String(rc))
    return Int(tid_slot[])


def join_input_thread(tid: Int) raises:
    from tui.tea.ffi import join_thread

    join_thread(Int64(tid))
