---
change: switch-tob-ci-to-self-hosted-while-private-the-actions-budget-is-exhausted-and-hosted-jobs-refuse
artifact: testing
---

# Testing

- Full swift test suite green; lint clean.
- rg-in-worktree checks: release.yml names `[self-hosted, macOS, ARM64]`;
  no workflow release job names a hosted macos runner; the guard's public
  phase matches `runs-on` lines only (comments excluded).

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-ci-1 | rg checks in-tree at `fb24b5d39230501a0335971cabf6e727306aaf63`: (1) `grep -E "^[[:space:]]*runs-on:.*self-hosted" .github/workflows/*.yml` finds ci.yml build + guard, chough-labels, and release.yml — every workflow self-hosted while private; (2) `grep -E "^[[:space:]]*runs-on: macos-1[0-9]" .github/workflows/release.yml` finds nothing — the private-phase guard step passes; (3) the public-phase grep now matches runs-on lines only, so a public switch still fails closed while comments no longer false-fail. The guard job itself runs on `[self-hosted, macOS, ARM64]` (an exhausted Actions budget refuses to start hosted jobs — observed live on PR #107 run 48339889475). |

## Verification evidence (recorded 2026-12-09)

- Command: `swift test` (full suite, unfiltered) in this checkout, branch
  `party-harness-driving`, with this change's workflow edits applied.
- Raw summary line: `Executed 647 tests, with 1 test skipped and 0 failures
  (0 unexpected) in 127.002 (127.054) seconds`
- Exit code: 0
- Commit SHA at recording: `fb24b5d39230501a0335971cabf6e727306aaf63`
- Lint: `python3 tools/lint_limits.py` → clean (exit 0).
