---
id: retire-the-stale-pre-switch-acceptance-criteria-and-wording-so-req-ci-1-and-the-workflow-comments-ship-true-at-the
state: verifying
type: operations
base_commit: a15d1c87178adf91d87cbe443708873da9811055
---

# Retire the stale pre-switch acceptance criteria and wording so REQ-ci-1 and the workflow comments ship true at the visibility flip: REQ-ci-1's acceptance criteria re-pointed at the post-switch state (hosted-only runners, fork-PR approval as the day-one gate), PRE/POST-SWITCH comments removed from release.yml and chough-labels.yml, the ci.yml toolchain note corrected, and docs/DEVELOPERS.md's CI section describing hosted runners

## Intent

Retire the stale pre-switch acceptance criteria and wording so REQ-ci-1 and the workflow comments ship true at the visibility flip: REQ-ci-1's acceptance criteria re-pointed at the post-switch state (hosted-only runners, fork-PR approval as the day-one gate), PRE/POST-SWITCH comments removed from release.yml and chough-labels.yml, the ci.yml toolchain note corrected, and docs/DEVELOPERS.md's CI section describing hosted runners

## Affected Canonical Specs

- `ci`

## Acceptance Criteria

- All four workflows select only ephemeral hosted runners (macos-15); no workflow references a self-hosted runner or carries PRE-SWITCH/POST-SWITCH flip instructions; REQ-ci-1's acceptance criteria describe the shipped post-switch state; docs/DEVELOPERS.md describes hosted CI and the fork-approval gate; no pull_request_target or workflow_run anywhere; third-party actions pinned to 40-hex SHAs; persist-credentials false; release checksum verified by install.sh.

## No-spec Rationale

Not applicable
