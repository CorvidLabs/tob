---
change: character-swift-split-by-responsibility-core-types-stay-in-character-swift-scorecard-math-compute-into
artifact: plan
---

# Plan

## Approach

Cut at the MARK/type boundaries; move verbatim; delete the allowlist entry;
update DEVELOPERS.md.

## Out of scope

- RuneParsers/RuneSession splits; any behavior change.

## Steps

1. Extract the two new files; swift build.
2. Delete the allowlist entry; lint exit 0.
3. Help diff (agent status family); swift test twice.
4. Records; ship; PR.

## Risks

- Cross-file internal references — compiler-caught.

## Constraints Consulted

- REQ-core-46/47 precedent; REQ-ci-2 (entries die as splits land).
