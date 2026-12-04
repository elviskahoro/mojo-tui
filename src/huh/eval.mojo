"""tui.huh.eval: dynamic-property evaluation state (FORM-059..065, 079).

The property function itself lives with the caller (no stored function
values); `Eval` tracks the hash gate, the per-hash cache and the loading
flag. The caller computes the value when `begin_update` returns True and
feeds it back through `apply`.
"""


def hash_bindings(parts: List[String]) -> Int:
    """Content hash of the bindings (FORM-079). Never 0, so the empty
    binding set still triggers one evaluation (FORM-061)."""
    var h: UInt64 = 1469598103934665603
    for p in parts:
        for b in p.as_bytes():
            h = (h ^ UInt64(b)) * 1099511628211
        h = (h ^ 0xFF) * 1099511628211
    if h == 0:
        h = 1
    return Int(h & 0x7FFFFFFFFFFFFFFF) | 1


struct Eval(Copyable, Movable):
    var id: Int
    var val: String
    var has_fn: Bool
    var bindings_hash: Int
    var cache: Dict[Int, String]
    var loading: Bool

    def __init__(out self, id: Int = 0):
        self.id = id
        self.val = String()
        self.has_fn = False
        self.bindings_hash = 0
        self.cache = Dict[Int, String]()
        self.loading = False

    def set_static(mut self, v: String):
        """Title(s): sets the value and clears any fn (FORM-067)."""
        self.val = v
        self.has_fn = False

    def set_fn(mut self):
        self.has_fn = True

    def should_update(self, new_hash: Int) -> Bool:
        """FORM-059/060."""
        return self.has_fn and new_hash != self.bindings_hash

    def begin_update(mut self, new_hash: Int) -> Bool:
        """FORM-060/062/063. True: the caller must compute and `apply`."""
        self.bindings_hash = new_hash
        if new_hash in self.cache:
            self.val = self.cache.get(new_hash, String())
            self.loading = False
            return False
        self.loading = True
        return True

    def apply(mut self, msg_id: Int, hash: Int, value: String) -> Bool:
        """FORM-064/065: stale or foreign results are dropped."""
        if msg_id != self.id or hash != self.bindings_hash:
            return False
        self.val = value
        self.cache[hash] = value
        self.loading = False
        return True
