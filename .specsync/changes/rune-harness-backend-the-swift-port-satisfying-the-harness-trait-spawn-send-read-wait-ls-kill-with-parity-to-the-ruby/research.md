---
change: rune-harness-backend-the-swift-port-satisfying-the-harness-trait-spawn-send-read-wait-ls-kill-with-parity-to-the-ruby
artifact: research
---

# Research

## Sources consulted
- `docs/DESIGN-rune-swift-port.md` (202 lines) — the approved port design:
  council delta round 9 pass (Astra + Fable), Leif approved 2026-11-24.
  Module layout, parity checklist, scope (session core + screen renderer;
  cli/watch out of scope per Fable delta round 2).
- `docs/DESIGN-harness-layer.md` — the `Harness` trait the backend must
  satisfy (spawn/send/read/wait/ls/kill semantics, recorded outcomes,
  unobserved turns honest).
- Ruby ground truth: `~/Development/CorvidLabs/work/rune-swift-design`
  (`lib/rune/pty_runner.rb`, `lib/rune/output_limiter.rb`, `lib/rune/result.rb`,
  `lib/rune/parsers/`, `docs/HLD.md` — the HLD wins where it and the port
  design disagree).
- Existing tob harness machinery: `Sources/TobKit/Harness.swift` (the trait),
  `Sources/TobKit/HerdrHarness.swift` (the first backend — the shape to
  match), the live-suite backend selection in `scripts/live-suite.sh`.

## Key findings
- The trait needs only the session core + screen renderer; porting the CLI
  or watcher would be dead weight.
- The unfreeze fix (HerdrHarness wait re-observe) is behaviour the rune
  port must carry from the start: a later wait re-reads the recorded
  outcome without resending.
- Parity is the hard constraint: the Ruby implementation was hardened over
  many review rounds against real agent CLIs; behaviour-for-behaviour port
  with the design's parity table as the test checklist.
