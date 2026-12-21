---
id: reconcile-q21-dogfood-with-main-for-0-8-0
state: verifying
type: feature
base_commit: d8c1dff9289c3d1227298ce95724abdae11822ee
---

# Reconcile q21-dogfood with main for 0.8.0

## Intent

reconcile q21-dogfood with main for 0.8.0

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- origin/main b27f6fb6 is an ancestor of q21-dogfood (git merge-base --is-ancestor exits 0); all five q-21 fixes survive (seat list honors TOB_SEATS/TOB_CONFIG_HOME, up status prints DaemonError's plain message non-zero, vault init git-inits or sync says so, daemon status keeps JOB/SEAT/state columns, README rows for up/update/morning-lessons); README seat shape names runtime, model, provider, harness per REQ-core-25; no raw hc passthrough in tob's surface; swift test full suite exits 0; installed binary reports 0.8.0

## No-spec Rationale

Not applicable
