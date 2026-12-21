---
change: reconcile-q21-dogfood-with-main-for-0-8-0
artifact: research
---

# Research

- Divergence measured 2026-12-21: merge-base 8eaa872c; main is 4 commits ahead (Native verbs #157, hc retirement #158, Release 0.7.0 #159, tag v0.7.0); q21-dogfood is 7 commits ahead (five q-21 fixes + lifecycle records).
- Seven files are touched on both sides — real conflicts expected: README.md, Sources/tob/Commands/Harness.swift, specs/core/core.spec.md, specs/core/requirements.md, specs/daemon/requirements.md, Tests/TobKitTests/DaemonTests.swift, Tests/TobKitTests/TobCommandTests.swift.
- The version constant is `Sources/TobKit/TobKit.swift` `TobKit.version` (currently "0.6.0" on the branch; main carries "0.7.0"); the single-constant pin TC-core-version-single-constant guards the 0.8.0 bump.
- REQ-core-25 (specs/core/requirements.md, "Satisfies TOB-2") already mandates the four seats fields `runtime`, `model`, `provider`, `harness`; only the README lags.
- The audit source: 2026-12-21 tob audit relayed by t1x6 (registered as quest q-24-6).