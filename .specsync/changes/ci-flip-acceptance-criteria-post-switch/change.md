---
id: ci-flip-acceptance-criteria-post-switch
state: approved
type: operations
base_commit: 7b4ca59c363aa2f20910215e82327563d13c7f6c
---

# Ci-flip-acceptance-criteria-post-switch

## Intent

ci-flip-acceptance-criteria-post-switch

## Affected Canonical Specs

- `ci`

## Acceptance Criteria

- All four workflows select only ephemeral hosted runners (macos-15); no workflow references a self-hosted runner or carries PRE-SWITCH/POST-SWITCH flip instructions; REQ-ci-1's acceptance criteria describe the shipped post-switch state (hosted-only, fork-PR approval, SHA pins, no pull_request_target/workflow_run, persist-credentials false, checksum verified); docs/DEVELOPERS.md describes hosted CI and the fork-approval gate; no workflow contains pull_request_target or workflow_run; all third-party actions pinned to 40-hex SHAs; release uploads the tar.gz and sha256 with install.sh verifying.

## No-spec Rationale

Not applicable
