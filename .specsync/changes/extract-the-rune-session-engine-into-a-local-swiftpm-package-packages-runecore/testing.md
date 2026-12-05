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
| REQ-core-51 | swift test full suite at the delivered head; standalone package build; lint_limits.py; rune-invocation behavior unchanged (tob harness run --help backends herdr, rune) | recorded at build/test stage |
