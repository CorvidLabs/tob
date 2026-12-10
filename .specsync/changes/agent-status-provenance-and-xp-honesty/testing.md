---
change: agent-status-provenance-and-xp-honesty
artifact: testing
---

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
