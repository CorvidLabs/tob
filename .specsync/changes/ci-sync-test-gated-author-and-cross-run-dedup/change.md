---
id: ci-sync-test-gated-author-and-cross-run-dedup
state: verifying
type: feature
base_commit: f06f282cb0d30228e49acb7c8030444e6293677a
---

# Ci-sync test-gated author and cross-run dedup

## Intent

ci-sync test-gated author and cross-run dedup

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- Each XP source pays exactly once per (beneficiary, kind, work item); bare sub-done records 0 XP unwitnessed; self-review earns nothing; gh unavailable renders honest n/a; panel and ledger list distinguish witnessed/unwitnessed; ci-sync pays the authoring seat only for green runs whose delivered work added tests (no test additions = honest n/a line, no row); unknown --author runs the sync, refuses on stderr, records nothing; running ci-sync twice appends no duplicate row; suite green.

## No-spec Rationale

Not applicable
