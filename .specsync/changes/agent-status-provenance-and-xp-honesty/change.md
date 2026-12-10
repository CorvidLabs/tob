---
id: agent-status-provenance-and-xp-honesty
state: verifying
type: feature
base_commit: 54cdefb6d297f5a9a995a3b51145f36d3074e442
---

# Agent-status provenance and XP honesty

## Intent

agent-status provenance and XP honesty

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- tob agent status names a seated character that really has a scorecard (scorecard: <seat> <path> (<n> rows)) or says scorecard: none and the directory it looked in; the scorecard and ledger are separate clauses; the line counts ledger rows whose actor is off the roster (e.g. 30 of 37 rows name an actor off the roster (none 20, flint 7, qwen38 3)); the default scorecard is one file per seated character and the legacy qwen4-scores.jsonl is still read; the string "computed from" and any blank scorecard path are gone from the output; swift test 0 failures; tools/lint_limits.py clean.

## No-spec Rationale

Not applicable
