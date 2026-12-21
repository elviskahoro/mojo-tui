"""Python counter (#84) -- the W3.9 counter.mojo example, model in Python.

The Mojo loop (tui_ext.run_app) owns dispatch and command execution;
this class only holds state and answers update/view, exactly like
CounterModel + counter_update/counter_view in examples/counter.mojo.

cmd contract (docs/python-api-design.md): update returns "" (none),
"quit", or "emit:<app-name>". The 'r' key mirrors counter.mojo D2:
return "emit:reset" and the loop re-enters update with
{"kind": "app", "name": "reset"} next.

Run (after python/build.sh):
    PYTHONPATH=python/out python3 examples/python/counter.py
"""

KEY_UP, KEY_DOWN, KEY_RESET, KEY_QUIT = "up", "down", "r", "q"


class Counter:
    def __init__(self):
        self.count = 0
        self.ticks_seen = 0
        self.resets_seen = 0
        self.quitting = False

    def update(self, msg):
        kind = msg["kind"]
        if kind == "key":
            k = msg.get("key", "")
            code = msg.get("code")
            if k == KEY_UP or code == 1:
                self.count += 1
            elif k == KEY_DOWN or code == 2:
                self.count -= 1
            elif k == KEY_RESET or code == 3:
                return "emit:reset"
            elif k == KEY_QUIT or code == 4:
                self.quitting = True
                return "quit"
        elif kind == "tick":
            self.ticks_seen += 1
        elif kind == "app" and msg.get("name") == "reset":
            self.count = 0
            self.resets_seen += 1
        return ""

    def view(self):
        return (
            f"count: {self.count}  "
            f"ticks: {self.ticks_seen}  "
            f"resets: {self.resets_seen}"
        )


def scripted_messages():
    """counter.mojo's script: a tick before each key up,up,down,r,up,q."""
    msgs = []
    for key in ("up", "up", "down", "r", "up", "q"):
        msgs.append({"kind": "tick", "at_ns": 0})
        msgs.append({"kind": "key", "key": key})
    return msgs


def main():
    import tui_ext

    model = Counter()
    result = tui_ext.run_app(model, scripted_messages())
    for frame in result["frames"]:
        print(frame)
    print(f"final count: {model.count} (expected 1)")
    print(f"resets applied: {model.resets_seen} (expected 1)")
    print(f"ticks seen: {model.ticks_seen} (expected 6)")
    print(f"final view: {model.view()}")
    print(f"quit: {result['quit']}")
    print("python counter done")


if __name__ == "__main__":
    main()
