---
spec: ci.spec.md
---

# CI — requirements

Requirements for the repository's GitHub Actions workflows and release installer.

## REQ-ci-1: no stranger-authored code on a self-hosted runner

`Workflows triggered by pull_request (any type) SHALL select only ephemeral
GitHub-hosted runners. Self-hosted runners SHALL run only events whose code was
authored or merged by someone with write access: push to main, v* tags, and
workflow_dispatch. Third-party actions SHALL be pinned to full commit SHAs.
pull_request_target and workflow_run SHALL NOT be introduced.

### Acceptance Criteria

- Every pull_request-triggered job's `runs-on` names a GitHub-hosted label, and
  the selection does not depend on an `if:` guard a PR could strip (a fork PR
  supplies its own workflow file, runs-on included).
- No workflow file contains `pull_request_target` or `workflow_run`.
- Every third-party action reference is a full 40-hex commit SHA with the
  version in a comment.

Rationale (records why the fix cannot live only in the workflow file): for a
pull_request event GitHub executes the workflow file from the PR's merge ref,
including its runs-on and any if guards — any guard written inside a
PR-triggered workflow can be deleted by the PR itself. The day-one companion
gate is the repo setting "Require approval for all external contributors"
(a repository-settings change, Leif's call) and the rule: never approve a
workflow-diff PR without reading the diff.

### REQ-ci-1

No stranger-authored code ever executes on a self-hosted runner. While the
repository is private (collaborators only, no stranger PRs possible),
pull_request-triggered jobs MAY run on the self-hosted runner; each workflow
SHALL carry embedded flip-at-switch instructions naming every runs-on line to
change. When the repository becomes public, workflows triggered by
pull_request (any type) SHALL select only ephemeral GitHub-hosted runners and
the release job SHALL run hosted, the flip landing in the same change as the
visibility switch; the day-one gate is the repo setting "Require approval for
all external contributors" plus never approving a workflow-diff PR unread.
In BOTH phases: third-party actions SHALL be pinned to full commit SHAs;
pull_request_target and workflow_run SHALL NOT be introduced; checkouts SHALL
set persist-credentials: false; the release job SHALL publish a SHA-256
checksum beside every release asset and scripts/install.sh SHALL verify it.

Acceptance Criteria:

- REQ-ci-1's canonical text states both phases with the flip-in-same-change rule.
- While private: pull_request jobs' runs-on is self-hosted, and each workflow
  carries the flip instructions (verified by reading the files).
- No workflow contains pull_request_target or workflow_run (rg verified).
- All third-party actions are pinned to 40-hex SHAs (rg verified).
- Release uploads the .tar.gz and a .sha256; install.sh verifies the checksum
  and refuses Intel with a build-from-source message (bash -n verified).
- The flip is tracked as a quest TODO tied to the visibility switch.

Rationale: for a pull_request event GitHub executes the workflow file from the
PR's merge ref — runs-on and if guards included — so in-file guards are not
enforcement; a fork PR can strip them. While private no fork PR can exist.
Post-switch, the split by runner label limits blast radius and the approval
setting is the day-one gate.

