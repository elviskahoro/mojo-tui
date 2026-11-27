"""Severity levels for Charm log."""

from tui.gocompat.quote import go_quote


@fieldwise_init
struct Level(Copyable, Movable, Stringable):
    var value: Int

    def __init__(out self):
        self.value = 0

    def __str__(self) -> String:
        if self.value == -4:
            return "debug"
        if self.value == 0:
            return "info"
        if self.value == 4:
            return "warn"
        if self.value == 8:
            return "error"
        if self.value == 12:
            return "fatal"
        return ""


def parse_level(text: String) raises -> Level:
    var name = text.lower()
    if name == "debug":
        return Level(-4)
    if name == "info":
        return Level(0)
    if name == "warn":
        return Level(4)
    if name == "error":
        return Level(8)
    if name == "fatal":
        return Level(12)
    raise Error("invalid level: " + go_quote(text))
