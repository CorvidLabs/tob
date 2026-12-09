# Lesson bundle: switch-tob-ci-to-self-hosted-while-private-the-actions-budget-is-exhausted-and-hosted-jobs-refuse

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Switch-tob-ci-to-self-hosted-while-private-the-actions-budget-is-exhausted-and-hosted-jobs-refuse
- **Kind**: Feature
- **Specs**: ci
- **Paths**: .github/workflows/release.yml, .github/workflows/ci.yml, specs/ci/ci.spec.md, specs/ci/requirements.md
- **Acceptance**: Guard job runs self-hosted; private phase fails when release.yml names a hosted macos runner; public phase fails when any runs-on names self-hosted; all workflows name the self-hosted runner while private (rg-verified in-tree)

## Evidence

- Verification commit: `e9c8ee71a96f1696f97ec06a78a13ae95ec4e935`
- Base commit: `fb24b5d39230501a0335971cabf6e727306aaf63`
- Verified by: `specsync check --spec ci`

## From the change's context.md

# Context

Leif's decision (2026-12-09, pi chat, verbatim: "OHHH OMG PLEASE SWITCH ALL
TO SELF-HOSTED ... we fucked up and switched to github hosted, but didn't
make the repo public and then that burned all of our actions so this is our
fault and the repo tob caused it"): the GitHub Actions budget is exhausted —
observed live on PR #107 run 48339889475, where the hosted guard job refused
to start ("The job was not started because an Actions budget is preventing
further use") and the build job was skipped. All workflows move back to the
self-hosted runner while the repository is private; release.yml (forced to
hosted macos-15 by the Grok-audit change earlier today) returns to
`[self-hosted, macOS, ARM64]`; the guard job leaves ubuntu-latest and its
hosted-release check is inverted to the two-phase policy (private: hosted
release = fail; public: any self-hosted runs-on = fail, now matched on
runs-on lines only so comments cannot false-fail). REQ-ci-1 re-amended.
Public visibility remains gated on the Grok round-3 re-test of released 0.6.0
plus Leif's explicit go; the visibility switch moves everything back to
hosted-only (REQ-ci-1 two-phase, unchanged).

## From the change's testing.md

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

## Where these lessons go

- `specs/ci/context.md`
