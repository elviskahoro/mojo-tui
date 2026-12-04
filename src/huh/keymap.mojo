"""tui.huh.keymap: the default key map (FORM-179..185).

Bindings are stored as `Section.Name` -> `Binding`; sections mirror huh's
KeyMap struct (Form's `Quit` is `Form.Quit`).
"""

from tui.bubbles.key import Binding


struct KeyMap(Copyable, Movable):
    var names: List[String]
    var bindings: List[Binding]

    def __init__(out self):
        self.names = List[String]()
        self.bindings = List[Binding]()

    def add(
        mut self,
        section: String,
        name: String,
        keys: List[String],
        help_key: String = "",
        help_desc: String = "",
        disabled: Bool = False,
    ):
        self.names.append(section + "." + name)
        self.bindings.append(Binding(keys, help_key, help_desc, disabled))

    def index_of(self, section: String, name: String) -> Int:
        """-1 when absent."""
        var full = section + "." + name
        for i in range(len(self.names)):
            if self.names[i] == full:
                return i
        return -1

    def get(self, section: String, name: String) -> Binding:
        var i = self.index_of(section, name)
        if i < 0:
            return Binding()
        return self.bindings[i].copy()


def _k(a: String, b: String = "", c: String = "", d: String = "") -> List[String]:
    var o = List[String]()
    o.append(a)
    if b.byte_length() > 0:
        o.append(b)
    if c.byte_length() > 0:
        o.append(c)
    if d.byte_length() > 0:
        o.append(d)
    return o^


def new_default_keymap() -> KeyMap:
    var m = KeyMap()
    m.add("Form", "Quit", _k("ctrl+c"))

    m.add("Input", "AcceptSuggestion", _k("ctrl+e"), "ctrl+e", "complete")
    m.add("Input", "Prev", _k("shift+tab"), "shift+tab", "back")
    m.add("Input", "Next", _k("enter", "tab"), "enter", "next")
    m.add("Input", "Submit", _k("enter"), "enter", "submit")

    m.add("FilePicker", "GotoTop", _k("g"), "g", "first", True)
    m.add("FilePicker", "GotoBottom", _k("G"), "G", "last", True)
    m.add("FilePicker", "PageUp", _k("K", "pgup"), "pgup", "page up", True)
    m.add("FilePicker", "PageDown", _k("J", "pgdown"), "pgdown", "page down", True)
    m.add(
        "FilePicker",
        "Back",
        _k("h", "backspace", "left", "esc"),
        "h",
        "back",
        True,
    )
    m.add("FilePicker", "Select", _k("enter"), "enter", "select", True)
    m.add("FilePicker", "Up", _k("up", "k", "ctrl+k", "ctrl+p"), "↑", "up", True)
    m.add(
        "FilePicker",
        "Down",
        _k("down", "j", "ctrl+j", "ctrl+n"),
        "↓",
        "down",
        True,
    )
    m.add("FilePicker", "Open", _k("l", "right", "enter"), "enter", "open")
    m.add("FilePicker", "Close", _k("esc"), "esc", "close", True)
    m.add("FilePicker", "Prev", _k("shift+tab"), "shift+tab", "back")
    m.add("FilePicker", "Next", _k("tab"), "tab", "next")
    m.add("FilePicker", "Submit", _k("enter"), "enter", "submit")

    m.add("Text", "Prev", _k("shift+tab"), "shift+tab", "back")
    m.add("Text", "Next", _k("tab", "enter"), "enter", "next")
    m.add("Text", "Submit", _k("enter"), "enter", "submit")
    m.add(
        "Text",
        "NewLine",
        _k("alt+enter", "ctrl+j"),
        "alt+enter / ctrl+j",
        "new line",
    )
    m.add("Text", "Editor", _k("ctrl+e"), "ctrl+e", "open editor")

    m.add("Select", "Prev", _k("shift+tab"), "shift+tab", "back")
    m.add("Select", "Next", _k("enter", "tab"), "enter", "select")
    m.add("Select", "Submit", _k("enter"), "enter", "submit")
    m.add("Select", "Up", _k("up", "k", "ctrl+k", "ctrl+p"), "↑", "up")
    m.add("Select", "Down", _k("down", "j", "ctrl+j", "ctrl+n"), "↓", "down")
    m.add("Select", "Left", _k("h", "left"), "←", "left", True)
    m.add("Select", "Right", _k("l", "right"), "→", "right", True)
    m.add("Select", "Filter", _k("/"), "/", "filter")
    m.add("Select", "SetFilter", _k("esc"), "esc", "set filter", True)
    m.add("Select", "ClearFilter", _k("esc"), "esc", "clear filter", True)
    m.add("Select", "HalfPageUp", _k("ctrl+u"), "ctrl+u", "½ page up")
    m.add("Select", "HalfPageDown", _k("ctrl+d"), "ctrl+d", "½ page down")
    m.add("Select", "GotoTop", _k("home", "g"), "g/home", "go to start")
    m.add("Select", "GotoBottom", _k("end", "G"), "G/end", "go to end")

    m.add("MultiSelect", "Prev", _k("shift+tab"), "shift+tab", "back")
    m.add("MultiSelect", "Next", _k("enter", "tab"), "enter", "confirm")
    m.add("MultiSelect", "Submit", _k("enter"), "enter", "submit")
    m.add("MultiSelect", "Toggle", _k("space", "x"), "x", "toggle")
    m.add("MultiSelect", "Up", _k("up", "k", "ctrl+p"), "↑", "up")
    m.add("MultiSelect", "Down", _k("down", "j", "ctrl+n"), "↓", "down")
    m.add("MultiSelect", "Filter", _k("/"), "/", "filter")
    m.add("MultiSelect", "SetFilter", _k("enter", "esc"), "esc", "set filter", True)
    m.add("MultiSelect", "ClearFilter", _k("esc"), "esc", "clear filter", True)
    m.add("MultiSelect", "HalfPageUp", _k("ctrl+u"), "ctrl+u", "½ page up")
    m.add("MultiSelect", "HalfPageDown", _k("ctrl+d"), "ctrl+d", "½ page down")
    m.add("MultiSelect", "GotoTop", _k("home", "g"), "g/home", "go to start")
    m.add("MultiSelect", "GotoBottom", _k("end", "G"), "G/end", "go to end")
    m.add("MultiSelect", "SelectAll", _k("ctrl+a"), "ctrl+a", "select all")
    m.add(
        "MultiSelect",
        "SelectNone",
        _k("ctrl+a"),
        "ctrl+a",
        "select none",
        True,
    )

    m.add("Note", "Prev", _k("shift+tab"), "shift+tab", "back")
    m.add("Note", "Next", _k("enter", "tab"), "enter", "next")
    m.add("Note", "Submit", _k("enter"), "enter", "submit")

    m.add("Confirm", "Prev", _k("shift+tab"), "shift+tab", "back")
    m.add("Confirm", "Next", _k("enter", "tab"), "enter", "next")
    m.add("Confirm", "Submit", _k("enter"), "enter", "submit")
    m.add("Confirm", "Toggle", _k("h", "l", "right", "left"), "←/→", "toggle")
    m.add("Confirm", "Accept", _k("y", "Y"), "y", "Yes")
    m.add("Confirm", "Reject", _k("n", "N"), "n", "No")
    return m^
