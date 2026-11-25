---
change: seats-harness
---

## Testing

- Unit: streaming Shell.run (200 KB child completes under timeout; the old
  collect-then-read behaviour is exercised for compatibility).
- Real path (TOB-9): the HerdrHarness test drives a real `hc` session in an
  isolated workspace and asserts typed outcomes, including a turn-less launch
  (`.no_turn`) and a send/wait cycle.
- CLI: `tob hc read --lines 200` against a large transcript completes (AC1);
  seat resolution refusal messages exit non-zero (AC4).
- Full gate: `fledge run build`, `fledge run test` (or `swift test`), and the
  repo's native check before any human gate.
