---
id: party-selector-forward-match-unbounded
state: verifying
type: feature
base_commit: 0d4152138e2a66ae378b84629a000063aa9efa96
---

# Party-selector-forward-match-unbounded

## Intent

party-selector-forward-match-unbounded

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- The forward match has no upper bound: beyond +5s the earliest at/after session wins; failing-first pin at anchor+10s (red at the two-sided window, verified); the skew and shared-cwd pins stay green

## No-spec Rationale

Not applicable
