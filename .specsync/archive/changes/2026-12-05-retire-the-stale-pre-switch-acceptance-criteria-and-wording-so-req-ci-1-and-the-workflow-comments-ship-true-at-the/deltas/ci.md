## Added

- (none)

## Modified

### REQUIREMENT REQ-ci-1

No stranger-authored code ever executes on a self-hosted runner. Workflows
SHALL select only ephemeral GitHub-hosted runners: every job in
`.github/workflows/ci.yml`, `chough-labels.yml` and `release.yml` (including
the release job) SHALL run on `macos-15` or a later hosted image, and no
workflow SHALL reference a self-hosted runner. The day-one gate for fork
pull requests SHALL be the repository setting "Require approval for all
external contributors", plus never approving a workflow-diff pull request
unread. Third-party actions SHALL be pinned to full commit SHAs;
`pull_request_target` and `workflow_run` SHALL NOT be introduced; checkouts
SHALL set `persist-credentials: false`; the release job SHALL publish a
SHA-256 checksum beside every release asset and `scripts/install.sh` SHALL
verify it.

Acceptance Criteria:

- All four `runs-on` selectors across the three workflows name hosted
  images (`macos-15` or later); no workflow names a self-hosted runner
  (rg verified).
- No workflow contains `pull_request_target` or `workflow_run` (rg verified).
- All third-party actions are pinned to 40-hex SHAs (rg verified).
- Every checkout sets `persist-credentials: false`.
- Release uploads the `.tar.gz` and a `.sha256`; `scripts/install.sh`
  verifies the checksum.
- The fork-PR approval setting is enabled at the visibility switch.

## Removed

- (none)
