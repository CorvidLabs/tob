# Lesson bundle: agent-status-provenance-and-xp-honesty

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Agent-status provenance and XP honesty
- **Kind**: Feature
- **Specs**: core
- **Paths**: Sources/tob/Commands/AgentStatus.swift, Tests/TobKitTests/AgentDefaultScorecardTests.swift, Tests/TobKitTests/CharacterTests.swift, docs/DESIGN-character-layer.md, changelog.d/2026-12-10-agent-status-provenance.md
- **Acceptance**: tob agent status names a seated character that really has a scorecard (scorecard: <seat> <path> (<n> rows)) or says scorecard: none and the directory it looked in; the scorecard and ledger are separate clauses; the line counts ledger rows whose actor is off the roster (e.g. 30 of 37 rows name an actor off the roster (none 20, flint 7, qwen38 3)); the default scorecard is one file per seated character and the legacy qwen4-scores.jsonl is still read; the string "computed from" and any blank scorecard path are gone from the output; swift test 0 failures; tools/lint_limits.py clean.

## Evidence

- Verification commit: `ea508382f07ab3b5436f08dc6c416a7dcfdad1c2`
- Base commit: `54cdefb6d297f5a9a995a3b51145f36d3074e442`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

The 2026-12-08 daily facts roll-up (`~/Development/CorvidLabs/_report-facts/daily-facts-2026-12-08.md`)
reported that `tob agent status` printed `computed from  (0 rows)` while naming a
33-row evidence ledger, and flagged the XP column as untrustworthy. The read-only
investigation for q-3 finding 4 (`/tmp/q3-flags/REPORT.md`, tob main `54cdefb`)
found the cause and reproduced it live:

- `AgentStatus.render` built the roster provenance line from `entries.first`, the
  character that sorts first in the roster (`bonsai`). That character had no
  scorecard, so `CharacterSource` carried an empty `scorecardPath` and `rowCount`
  0, and the line printed a blank path beside the ledger's real row count.
- The only default scorecard was one hard-coded file
  (`docs/evidence/qwen4-scores.jsonl`), so every other seat's evidence was never
  read, and that one file is 0 bytes on this machine.
- XP is awarded only where a ledger row's `actor` equals a roster id
  (`CharacterScorecard.swift`), and 30 of 37 rows name `none`, `flint` or
  `qwen38` — actors that are not on the roster — so they paid nobody and nothing
  said so.

Constraints already known: `CharacterSource` is Codable and stored in
`$TOB_CHARACTERS/<id>.json`, so its shape is not to be changed lightly; the
design pins the roster render in `docs/DESIGN-character-layer.md` §11.5; TOB-9
requires tests to exercise the real command, not only pure helpers; TOB-6 forbids
failing silently.

## From the change's testing.md

# Testing

Unit (pure, `Tests/TobKitTests/AgentDefaultScorecardTests.swift`, 9 cases):

- `defaultScorecardRelativePaths(seatIds:)` returns one `<seat>-scores.jsonl` per
  seat under `docs/evidence`.
- the committed `docs/evidence` directory exists, and the legacy
  `docs/evidence/qwen4-scores.jsonl` is still both committed and one of the
  per-seat defaults (backwards compatibility).
- the line names a character that has a source and carries that file's row count.
- with no source at all the line starts `scorecard: none (no seated character
  has …)`, contains no `computed from`, and contains no double space (the blank
  path defect).
- the scorecard clause and the ledger clause are separate and neither carries the
  other's path.
- off-roster rows are counted and named busiest-first (`3 of 4 rows name an actor
  off the roster (none 2, flint 1)`); with every row on the roster the clause is
  absent and an unverified chain still says `unverified`.
- several seats with their own scorecards read `(+1 more seat scored)`.

Real path (TOB-9), not only helpers — `TOB_WORKSPACE=/tmp/q5-clone
.build/debug/tob agent status` prints:

```
scorecard: glm53 /tmp/q5-clone/docs/evidence/glm53-scores.jsonl (12 rows) (+1 more seat scored) · ledger: /Users/tob/.local/share/tob/ledger/events.jsonl (37 rows) · witnessed 13 · unwitnessed 24 · 30 of 37 rows name an actor off the roster (none 20, flint 7, qwen38 3) · hash chain verified · unverified until evidence is cross-checked against artifacts
```

Whole suite: `swift test` → 662 tests, 1 skipped, 0 failures (654 before; +9 new,
−1 replaced). Lint: `python3 tools/lint_limits.py` → clean.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-61 | Full suite on the rebased branch: 678 tests, 1 skipped, 0 failures; lint clean. Pins: blank-source defect, clause split, off-roster count, legacy default readability (`AgentDefaultScorecardTests`). Real-path render (TOB-9): `scorecard: glm53 /tmp/q5-clone/docs/evidence/glm53-scores.jsonl (12 rows) (+1 more seat scored) · ledger: … (37 rows) · witnessed 13 · unwitnessed 24 · 30 of 37 rows name an actor off the roster (none 20, flint 7, qwen38 3) · hash chain verified · unverified until evidence is cross-checked against artifacts`. |

## Where these lessons go

- `specs/core/context.md`
