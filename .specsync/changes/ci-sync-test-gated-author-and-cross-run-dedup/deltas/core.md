---
change: ci-sync-test-gated-author-and-cross-run-dedup
module: core
---

# Deltas — core

## Modified

### REQUIREMENT REQ-core-39

Source 4 (`tob ledger ci-sync`) SHALL pay the authoring seat only for a green
run whose delivered work added tests: the sync SHALL read the run's changed
files through `gh` (already authenticated; no new token, no secret printed)
and refuse the award when the run's diff shows no test additions, recording
an honest n/a line instead of a row. The `--author <seat>` value SHALL be
matched against the configured roster; an unknown name SHALL run the sync,
print an honest stderr refusal and record nothing. The per-run dedup SHALL
consult the ledger itself (not only the in-run `seen` set), so a second sync
— or a repeat run of the same delivered work — yields exactly one row per
(beneficiary, kind, work item) across runs. Origin parsing stays
`parseOriginRepo`. XP SHALL stay display-only.

Acceptance Criteria:
- A green run whose work added tests pays the authoring seat once.
- A green run with no test additions records an honest n/a line, no row.
- `--author nobody` (unconfigured name) runs the sync, refuses the award on
  stderr, records nothing.
- Running ci-sync twice (or re-syncing the same work item) appends no
  duplicate row (test).
- The suite is green.
