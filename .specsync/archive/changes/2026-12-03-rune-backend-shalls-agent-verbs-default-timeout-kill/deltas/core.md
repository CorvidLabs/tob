# Delta — core

Implementation-only change: REQ-core-42's text is REPEATED UNCHANGED below.
This change implements the SHALLs the text already carries (agent verbs
through the rune backend, the Herdr-absent default, wait timeout semantics,
idempotent kill, the live-suite proof); no word of the requirement moves.

## Modified

### REQUIREMENT REQ-core-42

Tob SHALL provide a rune harness backend — the Swift port of the rune Ruby
source's session core (`pty_runner`, `session`, `parsers`, `result`) per the
approved design `docs/DESIGN-rune-swift-port.md` (agent_review pass, Leif
approved 2026-11-24) — satisfying the `Harness` trait
(`DESIGN-harness-layer.md`): `spawn` (run-tagged names honored), `send`,
`read` (bounded transcript), `wait` (recorded outcomes; a later wait re-reads
without resending; unobserved turns honest), `ls`, `kill` (idempotent). When
no Herdr install is present tob SHALL select the rune backend by default; a
seat's session resolution SHALL match only tob-owned spawn names; the live
end-to-end suite SHALL prove the backend when the run configuration names it.

Acceptance Criteria:
- A `RuneHarness` type compiles against the `Harness` trait with the Ruby
  parity checklist from the design (each parity row tested where testable).
- `spawn/send/read/wait/ls/kill` behave with Ruby parity: bounded transcripts,
  prompt detection, UTF-8 stream decoding, output limiting.
- `tob agent <name> status` works through the rune backend when Herdr is
  absent (no default-backend hard failure).
- The live suite runs green with the rune backend configured.
- The full suite stays green.
