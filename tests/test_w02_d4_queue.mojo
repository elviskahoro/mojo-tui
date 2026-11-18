"""W0.2 tests — README D4: the thread-safe message queue (02-runtime §3.4).

Single-threaded semantics of the bounded ring-buffer queue: FIFO order,
try_pop/pop_wait behaviour, timeout, close semantics, and the bounded drop
policy. (Cross-thread behaviour is covered by test_w02_d4_threads.mojo.)
"""

from std.testing import TestSuite, assert_true, assert_equal

from tui.tea.queue import MsgQueue


def test_w02_d4_02s4_queue_is_fifo() raises:
    # W0.2 / README D4 / 02 §3.4: messages are delivered in order.
    var q = MsgQueue[Int](capacity=8)
    for i in range(4):
        _ = q.push(i)
    assert_equal(q.size(), 4)
    var a = q.try_pop()
    var b = q.try_pop()
    assert_equal(a.value(), 0)
    assert_equal(b.value(), 1)
    assert_equal(q.size(), 2)


def test_w02_d4_02s4_try_pop_empty_returns_none() raises:
    var q = MsgQueue[Int](capacity=8)
    var maybe = q.try_pop()
    assert_true(maybe is None)


def test_w02_d4_02s4_pop_wait_times_out_when_empty() raises:
    # W0.2 / README D4 / 02 §3.4: pop_wait blocks up to its timeout, then
    # returns None on an empty (open) queue.
    var q = MsgQueue[Int](capacity=8)
    var maybe = q.pop_wait(0.02)
    assert_true(maybe is None)


def test_w02_d4_02s4_close_makes_drained_queue_report_none() raises:
    # W0.2 / README D4: close() wakes consumers; a closed, empty queue
    # returns None immediately instead of blocking.
    var q = MsgQueue[Int](capacity=8)
    q.close()
    assert_true(q.is_closed())
    var maybe = q.pop_wait(0.05)
    assert_true(maybe is None)


def test_w02_d4_02s4_close_does_not_drop_pending_messages() raises:
    # W0.2 / README D4: closing is a graceful drain — queued messages are
    # still delivered after close.
    var q = MsgQueue[Int](capacity=8)
    _ = q.push(7)
    q.close()
    var maybe = q.pop_wait(0.05)
    assert_true(maybe is not None)
    assert_equal(maybe.value(), 7)
    var after = q.pop_wait(0.05)
    assert_true(after is None)


def test_w02_d4_02s4_bounded_queue_drops_when_full() raises:
    # W0.2 / README D4 / 02 §3.4: the queue is bounded; pushes beyond
    # capacity return False and are counted as dropped.
    var q = MsgQueue[Int](capacity=2)
    assert_true(q.push(1))
    assert_true(q.push(2))
    assert_true(not q.push(3))
    assert_equal(q.dropped(), 1)
    assert_equal(q.size(), 2)


def test_w02_d4_02s4_ring_wraparound_preserves_order() raises:
    # W0.2 / README D4: the ring buffer wraps correctly.
    var q = MsgQueue[Int](capacity=3)
    for round in range(3):
        for i in range(3):
            _ = q.push(round * 3 + i)
            var maybe = q.try_pop()
            assert_equal(maybe.value(), round * 3 + i)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
