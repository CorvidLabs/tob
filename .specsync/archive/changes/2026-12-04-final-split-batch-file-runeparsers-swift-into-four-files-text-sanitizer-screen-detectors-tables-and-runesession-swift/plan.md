---
change: final-split-batch-file-runeparsers-swift-into-four-files-text-sanitizer-screen-detectors-tables-and-runesession-swift
artifact: plan
---

# Plan

## Approach

Cut at MARK boundaries; move verbatim; delete both allowlist entries; update
DEVELOPERS.md (the known-breaches sentence becomes "none — the allowlist is
empty").

## Out of scope

- Any behavior change; lint tool changes beyond the entry deletions.

## Steps

1. Extract the five new files; swift build.
2. Delete both allowlist entries; lint exit 0 with no breaches.
3. swift test twice; live legs; help spot-checks.
4. Records; ship; PR.

## Risks

- Cross-file internal references — compiler-caught.

## Constraints Consulted

- REQ-core-46/47/48 precedent; REQ-ci-2 (entries die as splits land).
