---
change: grok-round4-fixes-remote-uses-fail-closed-and-trust-nested-blocked
artifact: testing
---

# Testing

- remote-uses-public exits 1 in BOTH phases with the plain violation naming
  the job and callee (verified in-tree).
- local-uses-ok: exits 0 private (callee self-hosted), 1 public (callee
  hosted — rejected). local-uses-public-ok: exits 0 public.
- Metadata-driven replay over 12 fixtures: rc=0; a missing/near-empty
  fixtures directory fails the replay closed.
- Full swift test suite green; lint clean.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-ci-1 | In-tree at commit f7ceff7f (this branch head a02ca1cd360d0aecf29005cbe6f0626667b3197a): remote-uses-public rejects both phases; local-uses fixtures behave per expectation; 12-fixture metadata replay rc=0; real tree private 0 / public 1. |

## Verification evidence (recorded 2026-12-10)

- Command: `swift test` (full suite, unfiltered).
- Raw summary line: `Executed 660 tests, with 1 test skipped and 0 failures (0 unexpected) in 128.417 (128.466) seconds`
- Exit code: 0
- Commit SHA at recording: a02ca1cd360d0aecf29005cbe6f0626667b3197a
- Lint: clean.
