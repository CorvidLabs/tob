---
id: ci-sync-test-gated-author-and-cross-run-dedup
state: implementing
type: feature
base_commit: f06f282cb0d30228e49acb7c8030444e6293677a
---

# Ci-sync test-gated author and cross-run dedup

## Intent

ci-sync test-gated author and cross-run dedup

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- ci-sync pays the authoring seat only for green runs whose delivered work added tests (no test additions = honest n/a line, no row); the author is validated against the configured roster (unknown name = honest stderr, no row); dedup consults the ledger so running ci-sync twice yields exactly one row per (beneficiary, kind, work item) across runs; suite green.

## No-spec Rationale

Not applicable
