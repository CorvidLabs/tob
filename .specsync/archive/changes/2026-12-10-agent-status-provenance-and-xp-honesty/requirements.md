---
change: agent-status-provenance-and-xp-honesty
artifact: requirements
---

# Requirements

- The roster provenance line SHALL name a seated character that really has a
  scorecard, with that file's path and row count, or SHALL say
  `scorecard: none` and name where the per-seat defaults were looked for. It SHALL
  never print an empty path or a row count for a source it did not read.
- The scorecard and the ledger SHALL be separate clauses on that line, so one
  source's row count cannot be read as the other's.
- The line SHALL count the ledger rows whose actor is not on the roster and name
  those actors with their counts, because XP is awarded only where the actor
  equals a roster id.
- The default scorecard SHALL be one file per seated character,
  `<tob workspace>/docs/evidence/<seat>-scores.jsonl`. The legacy single default
  `docs/evidence/qwen4-scores.jsonl` SHALL remain one of those paths.
- A default scorecard that names no file SHALL be skipped silently (the scorecard
  is a bonus, not a requirement); an explicitly passed `--scorecard` that is
  unreadable SHALL still fail the command.
- The JSON payload's `sources` shape SHALL be unchanged, so stored character
  blocks stay readable.
