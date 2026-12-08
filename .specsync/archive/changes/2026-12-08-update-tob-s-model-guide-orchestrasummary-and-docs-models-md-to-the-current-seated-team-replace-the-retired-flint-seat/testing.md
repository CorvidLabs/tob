---
change: update-tob-s-model-guide-orchestrasummary-and-docs-models-md-to-the-current-seated-team-replace-the-retired-flint-seat
artifact: testing
---

# Testing

## Verification

1. `swift test` green, including the updated WordingDriftTests.
2. `tob guide models` output matches the live server's three ids
   (`tob omlx status --json` cross-check).

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-52 | swift test WordingDriftTests (new assertions); tob guide models output vs tob omlx status --json |

## Gate

Leif's approval of the change definition, recorded through the lifecycle.
