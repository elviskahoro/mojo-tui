"""Key bindings: user-rebindable keyboard shortcuts."""

from std.collections import List


struct Binding(Copyable, Movable):
    """A single key binding with optional help text."""
    var key: String          # The key combination (e.g., "ctrl+c")
    var help: String         # Help text
    var enabled: Bool        # Whether this binding is active

    def __init__(out self, key: String, help: String = "", enabled: Bool = True):
        self.key = key
        self.help = help
        self.enabled = enabled


struct KeyMap:
    """A collection of key bindings for a component."""
    var bindings: List[Binding]
    
    def __init__(out self):
        self.bindings = List[Binding]()
    
    def add(mut self, key: String, help: String = ""):
        """Add a key binding."""
        self.bindings.append(Binding(key, help))
