# tea/ goldens — tui's own headless-harness reference output

Unlike every other directory under `tests/goldens/` (upstream-derived,
see the parent README), `tea/` holds reference bytes generated **inside
this repo**: the deterministic frame stream that `tui.tea.harness`
(task W3.3, spec 02 §4.15) captures for a scripted program run. They pin
the harness's own behaviour so future changes cannot silently alter the
headless frame encoding.

Provenance and regeneration: `tools/goldens/w33_dump.mojo` prints the
captured bytes of the shared demo scenario (`tests/w33_demo_app.mojo`,
also used by `tests/test_w33_headless_harness.mojo`, so golden and tests
cannot drift apart); regenerate golden + data module together with:

    python3 tools/goldens/gen_w33_data.py

The upstream bubbletea goldens that pin RT-160/RT-161 against the real
renderer (`../bubbletea/program/inline_startup_quit.*`,
`../bubbletea/program/styled_content.*`,
`../bubbletea/upstream/testdata/TestViewModel/altscreen.golden`) need the
W3.7 view-to-terminal renderer; consuming them is deferred to that task
(see `docs/decisions/w3-3-headless-harness.md`).
