"""Regenerate the W3.3 headless-harness golden (RT-161).

Prints the captured output bytes of the shared demo scenario (see
tests/w33_demo_app.mojo) between BEGIN/END sentinels; capture it with
tools/goldens/gen_w33_data.py, which extracts the bytes, writes
tests/goldens/tea/harness/counter_frames.golden and regenerates
tests/w33_golden_data.mojo in one step.

Run from the repo root: pixi run mojo run -I build -I . tools/goldens/w33_dump.mojo
"""

from tests.w33_demo_app import run_counter_frames_scenario


def main() raises:
    print("===W33-BEGIN===")
    print(run_counter_frames_scenario())
    print("===W33-END===")
