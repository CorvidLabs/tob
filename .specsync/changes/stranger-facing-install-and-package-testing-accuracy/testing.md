# Testing

## Requirement evidence

| Requirement | Evidence | Result |
|---|---|---|
| REQ-package-3 | rg checks in testing.md's manual QA (updated lines match Package.swift); package module tests green | pass |
| REQ-package-2 | Package.swift read at the stranger-accuracy head: TobKit deps = six external products + RuneCore path package; TobKitTests deps = [TobKit, tob]; tob = TobKit only; suite green | pass |

The module Constraints prose was aligned under Leif's option-A ruling
(2026-12-06): no local-path external dependencies; REQ citations renamed.
Commands: swift test (suite) — 552 executed, 1 skipped, 0 failures at the stranger-accuracy head (chough evidence, this change); specsync check — exit 0, 100% LOC coverage.
