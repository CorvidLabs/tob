---
id: migrate-the-tob-hc-residue-in-house-tooling
state: verifying
type: feature
base_commit: 8cc42d0416e1e3145e6a708632fd94055bb8d882
---

# Migrate the tob hc residue in house tooling

## Intent

migrate the tob hc residue in house tooling

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- scripts/live-suite.sh counts run-tagged sessions via 'tob agents --json' (jq over the agents array) and never calls the retired 'tob hc' passthrough; the fledge.toml [tasks.hc] lane is deleted; the live-suite smoke tests pass (new: the suite's args never carry 'hc -- ls' and always carry 'agents --json'; the count expression counts the agents shape and returns 0 for the legacy terminals shape), the full swift test suite is green, and fledge run lint exits 0

## No-spec Rationale

Not applicable
