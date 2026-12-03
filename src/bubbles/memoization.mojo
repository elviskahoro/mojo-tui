"""tui.bubbles.memoization: LRU memo cache (spec 03 CMP-MEMO).

Upstream: charm.land/bubbles/v2 internal/memoization, read for behaviour only.
Keys are the strings themselves rather than SHA-256 digests (CMP-MEMO-004
permits this: keying on the full content cannot collide). Values are
Strings; callers that cache richer data serialise it. Entries are kept
most-recently-used first. Not thread-safe: the owning model is only touched
from the message-loop thread (D4).
"""

from std.collections import List, Optional


struct _Entry(Copyable, Movable):
    var key: String
    var value: String

    def __init__(out self, key: String, value: String):
        self.key = key
        self.value = value


struct MemoCache(Copyable, Movable):
    var _capacity: Int
    var _entries: List[_Entry]

    def __init__(out self, capacity: Int):
        self._capacity = capacity
        self._entries = List[_Entry]()

    def capacity(self) -> Int:
        return self._capacity

    def size(self) -> Int:
        return len(self._entries)

    def _find(self, key: String) -> Int:
        for i in range(len(self._entries)):
            if self._entries[i].key == key:
                return i
        return -1

    def _move_to_front(mut self, i: Int):
        var e = self._entries.pop(i)
        self._entries.insert(0, e^)

    def get(mut self, key: String) -> Optional[String]:
        """A hit moves the entry to most-recently-used (CMP-MEMO-002)."""
        var i = self._find(key)
        if i < 0:
            return None
        var v = self._entries[i].value
        self._move_to_front(i)
        return v

    def set(mut self, key: String, value: String):
        """Update-and-promote, or evict LRU at capacity then insert (CMP-MEMO-003/006).
        """
        var i = self._find(key)
        if i >= 0:
            self._entries[i].value = value
            self._move_to_front(i)
            return
        if len(self._entries) >= self._capacity and len(self._entries) > 0:
            _ = self._entries.pop()
        self._entries.insert(0, _Entry(key, value))
