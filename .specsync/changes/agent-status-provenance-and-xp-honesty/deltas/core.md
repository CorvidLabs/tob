## Added

### REQUIREMENT REQ-core-60

The `tob agent status` roster provenance line SHALL name a seated character that
really has a scorecard, with that file's path and row count, or SHALL say
`scorecard: none` and name the directory the per-seat defaults were looked for;
it SHALL never print an empty scorecard path or a row count for a source it did
not read. The scorecard and the ledger SHALL be separate clauses on that line.
The line SHALL count the ledger rows whose actor is not on the roster and name
those actors with their counts, because XP is awarded only where a row's actor
equals a roster id and such rows otherwise pay nothing in silence. The default
scorecard SHALL be one file per seated character,
`<tob workspace>/docs/evidence/<seat>-scores.jsonl`; the legacy single default
`docs/evidence/qwen4-scores.jsonl` SHALL remain one of those paths. A default
scorecard that names no file SHALL be skipped silently, and an explicitly passed
`--scorecard` that is unreadable SHALL still fail the command. The `--json`
payload's `sources` shape SHALL be unchanged. (q-3 finding 4, from the
2026-12-08 facts roll-up: the line printed `computed from  (0 rows)` beside a
33-row ledger because it was built from the first roster character's empty
source.)

Acceptance Criteria:
- `swift test`: 0 failures (654-test baseline or better).
- `python3 tools/lint_limits.py` exits 0.
- The real command, run with the clone as its workspace, names a seated character
  with a real scorecard row count, keeps the ledger clause separate, and reports
  the off-roster rows; no blank path and no `computed from` remain.
- `AgentDefaultScorecardTests` pins the blank-source defect, the clause split,
  the off-roster count and the legacy default's continued readability.

## Modified

- (none)

## Removed

- (none)
