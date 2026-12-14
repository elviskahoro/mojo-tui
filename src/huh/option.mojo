"""tui.huh.option: select options (FORM-237). The value set is closed to
strings (see FORM-239 deferral)."""


struct HuhOption(Copyable, Movable):
    var key: String
    var value: String
    var selected: Bool

    def __init__(out self, key: String, value: String):
        self.key = key
        self.value = value
        self.selected = False

    def with_selected(self, selected: Bool) -> HuhOption:
        """`.Selected(b)`: a copy with the flag set."""
        var o = HuhOption(self.key, self.value)
        o.selected = selected
        return o^

    def string(self) -> String:
        """`str(option) == key`."""
        return self.key


def new_option(key: String, value: String) -> HuhOption:
    return HuhOption(key, value)


def new_options(values: List[String]) -> List[HuhOption]:
    """Each value's string form is its key."""
    var out = List[HuhOption]()
    for v in values:
        out.append(HuhOption(v, v))
    return out^
