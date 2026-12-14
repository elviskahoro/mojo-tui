# Q1: component message type (2026-12-14, owner decision, option C)

Components keep per-kind update methods that return data (`update_key`,
`update_tick`, `update_blink`, returning e.g. `BlinkCmd` or `NextTick`).
There is no central `BubblesMsg` variant.

- CMP-CORE-001 (amended): per-kind update methods, plus an optional
  `update(msg)` adapter where a component takes several message kinds
  (`ListModel.update(ListMsg)`).
- CMP-CORE-005 (amended): no central `BubblesMsg`; the app-level message
  union is the app's own.

Why: components stay independent of the program runtime (D1/D2) and Mojo
cannot store function values (docs/decisions/w0-3-stored-callbacks.md).
Tests: tests/test_cmp_core.mojo.
