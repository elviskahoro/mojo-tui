"""tui.bubbles.key: user-definable key bindings (spec 03 CMP-KEY).

Upstream: charm.land/bubbles/v2 key/key.go, read for behaviour only.

Go's nil-vs-empty key slice (CMP-KEY-004, Q7) is modelled by an explicit
`unbound` flag: a zero Binding and an Unbind()-ed Binding are disabled; any
binding whose keys were set with at least one key is enabled unless
disabled. Mojo treats an empty key list as unbound (the option Q7 allows).
"""

from std.collections import List


struct Help(Copyable, ImplicitlyCopyable, Movable):
    """Help text for a binding (Go `key.Help`)."""

    var key: String
    var desc: String

    def __init__(out self, key: String = "", desc: String = ""):
        self.key = key
        self.desc = desc


struct Binding(Copyable, Movable):
    """A set of key strings plus optional help (Go `key.Binding`)."""

    var _keys: List[String]
    var _help: Help
    var _disabled: Bool

    def __init__(out self):
        self._keys = List[String]()
        self._help = Help()
        self._disabled = False

    def __init__(
        out self,
        keys: List[String],
        help_key: String = "",
        help_desc: String = "",
        disabled: Bool = False,
    ):
        """NewBinding(WithKeys, WithHelp, WithDisabled) in one call (CMP-KEY-001)."""
        self._keys = keys.copy()
        self._help = Help(help_key, help_desc)
        self._disabled = disabled

    def set_keys(mut self, keys: List[String]):
        self._keys = keys.copy()

    def keys(self) -> List[String]:
        return self._keys.copy()

    def set_help(mut self, key: String, desc: String):
        self._help = Help(key, desc)

    def help(self) -> Help:
        return self._help

    def enabled(self) -> Bool:
        """`!disabled && keys set` (CMP-KEY-003/004)."""
        return (not self._disabled) and len(self._keys) > 0

    def set_enabled(mut self, v: Bool):
        """Does not restore keys removed by unbind (CMP-KEY-005)."""
        self._disabled = not v

    def unbind(mut self):
        """Clears keys and help (CMP-KEY-006)."""
        self._keys = List[String]()
        self._help = Help()

    def matches(self, k: String) -> Bool:
        """Case-sensitive exact match against an enabled binding (CMP-KEY-007/008)."""
        if not self.enabled():
            return False
        for v in self._keys:
            if v == k:
                return True
        return False


def matches(k: String, bindings: List[Binding]) -> Bool:
    """True iff some enabled binding has a key equal to `k` (Go `key.Matches`)."""
    for b in bindings:
        if b.matches(k):
            return True
    return False
