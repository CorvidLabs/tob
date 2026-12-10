---
id: party-selector-nearest-start-within-skew-window
state: verifying
type: feature
base_commit: e82bd2d5504a55c66e17e19153563cb474428a77
---

# Party-selector-nearest-start-within-skew-window

## Intent

party-selector-nearest-start-within-skew-window

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- The per-terminal session selector picks the session whose header timestamp is nearest the terminal's anchor within the 5s skew window; a failing-first pin spaces two sessions 2s-inside and 1s-after the anchor and asserts the near-own one wins; the existing shared-cwd pin (skew case: session 1s before its terminal) still passes

## No-spec Rationale

Not applicable
