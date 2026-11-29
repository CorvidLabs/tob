---
change: release-0-4-0-prep-version-bump-to-0-4-0-with-spec-readme-and-changelog-agreement
artifact: testing
---

# Testing

Suite on this branch (`swift test`): Executed 371 tests, with 0 failures
(2026-11-29).

## Requirement evidence

| Requirement | Evidence | Result |
|---|---|---|
| REQ-core-1 (version constant agreement, pinned 0.4.0) | `testCLIVersionLiteralAndTobKitVersionMatchThePinnedRelease` (TobCommandTests) — `Tob.configuration.version == TobKit().version == TobKit.version == "0.4.0"` | pass |
| REQ-package-5 (executable + env report 0.4.0) | same pin test; `tob env` reads the shared constant (no second literal — grep sweep over Sources found none) | pass |

## How it was run

`swift test` after the bump; the renamed pin test is version-free so future
bumps change only the literals. Spec checklists (core testing.md, package
testing.md) updated to expect 0.4.0.
