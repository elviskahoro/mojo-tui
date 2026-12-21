"""Assert the Python counter matches examples/counter.mojo's expectations.

Run with the built extension on the path:
    PYTHONPATH=python/out python3 examples/python/test_counter.py
Exits nonzero on any mismatch (wired into scripts/test.sh extras).
"""

import tui_ext

from counter import Counter, scripted_messages


def main():
    model = Counter()
    result = tui_ext.run_app(model, scripted_messages())
    assert result["quit"] is True, result
    # 12 scripted msgs + 1 emit-inserted reset msg = 13 frames.
    assert len(result["frames"]) == 13, result["frames"]
    assert model.count == 1, model.count
    assert model.resets_seen == 1, model.resets_seen
    assert model.ticks_seen == 6, model.ticks_seen
    assert result["frames"][-1] == "count: 1  ticks: 6  resets: 1", result["frames"][-1]

    # Unsupported cmd must raise, not be silently dropped.
    class Bad:
        def update(self, msg):
            return "batch:evil"

        def view(self):
            return "bad"

    try:
        tui_ext.run_app(Bad(), [{"kind": "tick", "at_ns": 0}])
    except Exception:
        pass
    else:
        raise AssertionError("unsupported cmd did not raise")

    # Exhausting messages without quit reports quit=False.
    m2 = Counter()
    r2 = tui_ext.run_app(m2, [{"kind": "key", "key": "up"}])
    assert r2["quit"] is False and m2.count == 1, r2

    # Coarse helpers.
    table = tui_ext.render_table([["a", "b"], ["1", "2"]])
    assert "a" in table and "1" in table, table
    assert tui_ext.color_rgba16("#FF0000") == [65535, 0, 0, 65535]
    assert tui_ext.text_width("héllo") == 5
    styled = tui_ext.style_render("hi", "#FF0000", True)
    assert "hi" in styled and "\x1b[" in styled, repr(styled)
    assert tui_ext.strip_ansi(styled) == "hi"

    print("python counter checks passed")


if __name__ == "__main__":
    main()
