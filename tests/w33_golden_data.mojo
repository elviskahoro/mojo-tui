"""GENERATED FILE — do not edit by hand.

Golden for the W3.3 headless-harness tests (task W3.3, 02-runtime
§4.15, RT-161): the exact captured output of the harness golden
scenario — the panel app driven by run_headless with
HeadlessOptions(width=8, height=3, term="xterm-256color") and the
script up, up, down, reset (the reset emit round-trips and quits).

Six frames (window size delivery, three key frames, the 'r' frame, the
reset/quit final frame), each frame = the two view lines clipped to
8 columns and CRLF-terminated ('size: 8x3' is 9 columns, so it clips
to 'size: 8x'). This is the tui harness's own regression golden, not
an upstream copy: the upstream bubbletea program/* goldens additionally
need the W3.1 program/renderer wiring and stay future work.

Regenerate by re-running the scenario and re-capturing (the dumper used
at commit time mirrors tests/test_w33_headless_harness.mojo's
panel app): if the frame format intentionally changes, regenerate this
file in the same commit and say so there.
"""

from std.collections import List


comptime w33_golden_frames = (
    "count: 0\r\nsize: 8x\r\n"
    "count: 1\r\nsize: 8x\r\n"
    "count: 2\r\nsize: 8x\r\n"
    "count: 1\r\nsize: 8x\r\n"
    "count: 1\r\nsize: 8x\r\n"
    "count: 0\r\nsize: 8x\r\n"
)

comptime w33_golden_frame_count = 6
