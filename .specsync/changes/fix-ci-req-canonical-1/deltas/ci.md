# Delta — ci

fix-ci-req-canonical-1: one REQ-ci-1 definition (the approved two-phase text).

## Modified

### REQUIREMENT REQ-ci-1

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

- specs/ci/requirements.md contains exactly one REQ-ci-1 heading, and its body
  byte-matches the approved ci-two-phase-1 delta (verified by diff against
  .specsync/archive/changes/2026-11-27-ci-two-phase-1/deltas/ci.md).
- No workflow header comment asserts the post-switch hosted state in present
  tense while runs-on is still self-hosted; each states the pre-switch phase
  and names the flip target (tob#52).
- No workflow file contains pull_request_target or workflow_run.
- All third-party actions are pinned to 40-hex SHAs.

Rationale: Astra r8 F0 — the canonical file held two contradictory definitions;
the paraphrase is removed on purpose (see the Removed section). F1 — honest
phase labeling in workflow comments.

## Removed

### REQUIREMENT REQ-ci-1

The paraphrase definition (previously the first REQ-ci-1 block in
specs/ci/requirements.md, headed "## REQ-ci-1: no stranger-authored code on a
self-hosted runner", unconditional post-switch wording, checksum clause
dropped, never materialized from an approved delta) — removed on purpose
(Astra r8 F0). The surviving definition (Modified above) is the approved
two-phase contract verbatim.

Acceptance Criteria:

- No unapproved paraphrase of REQ-ci-1 remains in specs/ci/requirements.md;
  exactly one REQ-ci-1 definition exists.
