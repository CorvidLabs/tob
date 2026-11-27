# Lesson bundle: seats-harness

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Seats-harness
- **Kind**: Feature
- **Specs**: core
- **Paths**: Sources/TobKit/Shell.swift, Sources/TobKit/Hc.swift, Sources/TobKit/Harness.swift, Sources/TobKit/HerdrHarness.swift, Sources/TobKit/Seat.swift, Sources/tob/Tob.swift, Tests/TobKitTests/ShellStreamingTests.swift, Tests/TobKitTests/HarnessRealPathTests.swift, docs/DESIGN-harness-layer.md, herdr-templates/qwen38-worker.md, specs/core/core.spec.md
- **Acceptance**: AC1-AC4 as written in change.md: no-hang hc read over 64KB, six-op Harness trait with herdr backend per the corrected hc 0.1.22 mapping, real-path tests (real hc session + 200KB streaming child), seat bindings resolved by explicit config only with plain non-zero refusals

## Evidence

- Verification commit: `b1eb559a5dfc795ee4df2de03498df06557ef253`
- Base commit: `960c1022432b6da6a2100f9d6233e4ad3107ef09`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context — seats-harness

Leif approved the tob 1.0 design baseline (pi chat t14z, 2026-11-24: "I
approve" on PR #36) and then said "Yes continue" to the adopted council
sequencing. This slice is the first implementation step: the Harness trait
with the herdr-only backend and seat bindings, including the Shell.run
streaming fix (the 64 KB hang Fable measured — `tob hc read --lines N` past
64 KB hangs today).

The design contract is `docs/DESIGN-harness-layer.md` (approved): six-op
trait, herdr mapping checked against hc 0.1.22, detached-supervisor facts,
and `docs/DESIGN-provider-layer.md` §5.1/§7 for the seat binding model.
Constraints: TOB-2 (stable non-interactive output), TOB-4 (never print a
secret), TOB-5 as amended (no env override, no global selection),
TOB-6 (plain non-zero failures), TOB-9 (tests exercise the real path).

## From the change's design.md

# Design — seats-harness

Follows the approved `docs/DESIGN-harness-layer.md` exactly; this slice is
its first implementation, no design changes.

- `Shell.run`: stream-read stdout/stderr on background queues while
  `waitUntilExit()` runs on the calling thread; bounded by a timeout
  parameter (default unchanged for existing callers).
- `Harness` protocol in TobKit with `SessionID`, `TurnHandle`, `Outcome`
  (done/blocked/error/message + `.no_turn`, `.unobserved`), `Transcript`.
- `HerdrHarness: Harness` shells out via the fixed `Shell.run`; decodes
  `hc --json` results with Codable structs.
- `Seat` struct + `SeatResolver` reading `~/.config/tob/tob.toml` via
  Toml parsing (add dependency or minimal parser — decide in implementation,
  prefer a tiny hand-rolled subset if no small Swift-TOML dep exists).
- Minimal CLI: `tob seat list`, `tob harness run <seat> <task>` (herdr only).

Deliberately deferred: rune-shell, provider registry internals, ledger.

## From the change's testing.md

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

## Where these lessons go

- `specs/core/context.md`
