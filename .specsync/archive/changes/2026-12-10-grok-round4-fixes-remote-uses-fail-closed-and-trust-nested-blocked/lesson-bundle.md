# Lesson bundle: grok-round4-fixes-remote-uses-fail-closed-and-trust-nested-blocked

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Grok-round4-fixes-remote-uses-fail-closed-and-trust-nested-blocked
- **Kind**: BugFix
- **Specs**: ci
- **Paths**: scripts/runner-policy.py,scripts/runner-policy-fixtures,.github/workflows/ci.yml
- **Acceptance**: A remote reusable-workflow call fails the guard in both phases (fixture verified); local ./ callees pass with their callee checked; the 12-fixture metadata replay is green and cannot pass vacuously

## Evidence

- Verification commit: `b08d3487b0a4713854fcf9a541ba412de3dece99`
- Base commit: `54cdefb6d297f5a9a995a3b51145f36d3074e442`
- Verified by: `specsync check --spec ci`

## From the change's context.md

# Context

Grok dogfood round 4 (2026-12-10, read-only re-test of the merged YAML-real
guard) returned NOT CLEAN. MAJOR A: the guard skipped ALL uses: jobs, so a
job whose callee is a remote reusable workflow (owner/repo/path@ref) — a
file outside the scanned tree — left the guard at exit 0 while a self-hosted
job could hide in that remote callee. Round-3 shapes all confirmed fixed.

## From the change's testing.md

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

## Where these lessons go

- `specs/ci/context.md`
