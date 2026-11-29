# Plan

## Approach
Tighten `LedgerCISync.run()` (Sources/tob/Tob.swift) in three moves, each
pinned by a test in TobCommandTests: (1) roster-validate `--author` against
the seats config before paying; (2) fetch the run's changed files via the
existing `gh` invocation path and pay only when a test file (Tests/…, *Tests.swift,
test targets) is among them; (3) seed the dedup set from
`ledger.loadEvents()` before the run loop.

## Out of scope
- Any change to award sizes or the witnessed-row mechanics.
- Rune backend work (proceeding in a separate clone).

## Steps
1. Roster-validate the author; honest stderr refusal, no row.
2. Test-gate the award on the run's changed files via gh.
3. Ledger-backed cross-run dedup.
4. Tests for each; README wording if needed; suite green.

## Risks
- gh changed-files shape varies (PR vs push runs) — parse defensively, treat
  unreadable shapes as honest n/a, never invent an award.

## Constraints consulted
- PR #59 review findings 2–3 (corvid-agent) name exactly these gaps.
- REQ-core-39's AC already promises "green runs with new tests".
