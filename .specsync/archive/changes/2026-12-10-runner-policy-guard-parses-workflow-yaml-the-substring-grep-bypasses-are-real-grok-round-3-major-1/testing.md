---
change: runner-policy-guard-parses-workflow-yaml-the-substring-grep-bypasses-are-real-grok-round-3-major-1
artifact: testing
---

# Testing

- Bypass shapes replayed in /tmp/grok-bypass: b7 quoted block list (public),
  b10 folded scalar (public), b11 matrix flow (public, fail-closed),
  b4 hosted ci.yml job (private), b9 .yaml glob — ALL exit 1.
- Current tree: private phase passes (3 files); public phase correctly fails
  (we are self-hosted while private) with every self-hosted job named.
- Full swift test suite green; lint clean.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-ci-1 | In-tree at `eb8184f46cf1ba72b82754cec412637237d29544`: private phase passes on the real tree; public phase fails naming archive/guard/build/release jobs; all five constructed bypass trees exit 1; unresolvable matrix runs-on fails closed (b11). Guard steps call `python3 scripts/runner-policy.py --phase <phase>`. |

## Verification evidence (recorded 2026-12-10)

- Command: `swift test` (full suite, unfiltered).
- Raw summary line: `Executed 654 tests, with 1 test skipped and 0 failures
  (0 unexpected) in 132.139 (132.185) seconds`
- Exit code: 0
- Commit SHA at recording: `3a4ce934efa62215e8ede5b24b8ec45e863408a7` (post-ship hardening head; suite re-run 654/0/1)
- Lint: `python3 tools/lint_limits.py` → clean (exit 0).
