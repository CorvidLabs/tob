---
spec: ci.spec.md
---

# CI — requirements

Requirements for the repository's GitHub Actions workflows and release installer.

## REQ-ci-1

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

