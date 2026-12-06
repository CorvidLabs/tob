# Testing

## Requirement evidence

| Requirement | Evidence | Result |
|---|---|---|
| REQ-package-3 | rg checks in testing.md's manual QA (updated lines match Package.swift); package module tests green | pass |
| REQ-package-2 | Package.swift read at the stranger-accuracy head: TobKit deps = five external products (AppState, Scribe, Plugin, Logging, ArgumentParser) + the RuneCore path package; TobKitTests deps = [TobKit, tob]; tob = TobKit only. REQ-package-2's evidence is this manifest read + specsync check, not the suite | pass |

The module Constraints prose was aligned under Leif's option-A ruling
(2026-12-06): no local-path external dependencies; REQ citations renamed.
Commands: swift test (suite) — 552 executed, 1 skipped, 0 failures, run at revision 670bd592 (no Swift source changed after it; the later commits touch only .specsync records and specs/package prose, so the result holds at head); specsync check — exit 0, 100% LOC coverage.
