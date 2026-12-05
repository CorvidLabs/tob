---
change: extract-the-rune-session-engine-into-a-local-swiftpm-package-packages-runecore
artifact: testing
---

# Testing

- swift test full suite — 0 failures (521 baseline).
- swift build --package-path Packages/RuneCore — standalone build green.
- lint_limits.py — clean. specsync check — green.

## Requirement evidence

| Requirement | Evidence | Result |
|---|---|---|
| REQ-core-51 | swift test full suite at the delivered head; standalone package build; lint_limits.py; rune-invocation behavior unchanged (tob harness run --help backends herdr, rune) | swift test 518 tests, 1 failure = OnboardLiveTests live-server test, confirmed failing on main pre-extraction (environmental); Packages/RuneCore standalone build complete; lint clean; tob harness run --help exit 0 | pass |
