# Lesson bundle: retire-the-stale-pre-switch-acceptance-criteria-and-wording-so-req-ci-1-and-the-workflow-comments-ship-true-at-the

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Retire the stale pre-switch acceptance criteria and wording so REQ-ci-1 and the workflow comments ship true at the visibility flip: REQ-ci-1's acceptance criteria re-pointed at the post-switch state (hosted-only runners, fork-PR approval as the day-one gate), PRE/POST-SWITCH comments removed from release.yml and chough-labels.yml, the ci.yml toolchain note corrected, and docs/DEVELOPERS.md's CI section describing hosted runners
- **Kind**: Operations
- **Specs**: ci
- **Paths**: .github/workflows/ci.yml, .github/workflows/release.yml, .github/workflows/chough-labels.yml, specs/ci, docs/DEVELOPERS.md
- **Acceptance**: All four workflows select only ephemeral hosted runners (macos-15); no workflow references a self-hosted runner or carries PRE-SWITCH/POST-SWITCH flip instructions; REQ-ci-1's acceptance criteria describe the shipped post-switch state; docs/DEVELOPERS.md describes hosted CI and the fork-approval gate; no pull_request_target or workflow_run anywhere; third-party actions pinned to 40-hex SHAs; persist-credentials false; release checksum verified by install.sh.

## Evidence

- Verification commit: `852b0dab85df593a1d45fdf7ff34d3ba292fa9fa`
- Base commit: `a15d1c87178adf91d87cbe443708873da9811055`
- Verified by: `specsync check --spec ci`

## From the change's context.md

# Context

PR #92 (the hosted-runner flip) merges at the visibility switch. corvid-agent's
review flagged that REQ-ci-1's acceptance criteria describe the pre-switch
state and go false the moment the flip lands, and that release.yml,
chough-labels.yml and docs/DEVELOPERS.md still carry PRE-SWITCH wording above
macos-15 lines. This change retires the stale AC line and wording so the spec
is true in the state it ships. It also normalizes REQ-ci-1's heading level to
### (the level every other requirement heading uses and the level specsync
delta blocks anchor on) — committed separately at 5a226da.

## From the change's design.md

# Design

- REQ-ci-1's AC: replace the "while private" line with the post-switch
  criteria (hosted-only, fork-PR approval as the day-one gate, SHA pins, no
  pull_request_target/workflow_run, persist-credentials false, checksum
  verified). The normative two-phase narrative stays; only the AC list ships
  true.
- Workflow comments: release.yml and chough-labels.yml PRE/POST-SWITCH notes
  rewritten as done/post-switch statements; ci.yml toolchain note no longer
  claims a preinstalled Xcode version.
- docs/DEVELOPERS.md: CI section describes hosted macos-15 and the
  fork-approval gate; no self-hosted registration instructions.

## From the change's testing.md

# Testing

- rg: no workflow file contains 'PRE-SWITCH' or 'POST-SWITCH'; all runs-on
  lines are macos-15; no pull_request_target / workflow_run anywhere under
  .github; persist-credentials false on checkouts.
- specsync check green; python3 tools/lint_limits.py clean.

## Requirement evidence

| Requirement | Evidence | Result |
|---|---|---|
| REQ-ci-1 | rg over .github/workflows/*.yml + specs/ci/requirements.md at the delivered head; specsync check | recorded at check stage |

## Where these lessons go

- `specs/ci/context.md`
