---
spec: ci.spec.md
---

# CI — requirements

Requirements for the repository's GitHub Actions workflows and release installer.

### REQ-ci-1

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
  verifies the checksum and refuses non-arm64 (Intel) with a
  build-from-source message (bash -n verified).
- The fork-PR approval setting is enabled at the visibility switch.


### REQ-ci-2

CI SHALL fail on every push and pull request where a Swift source file exceeds
800 lines or a function exceeds cyclomatic complexity 15, as counted by
`tools/lint_limits.py`. The five files known to breach the
ceiling at the gate's adoption (Tob.swift, ComfyUI.swift, Character.swift,
RuneParsers.swift, RuneSession.swift) are allowlisted by name and line count
in the tool; a breach not on the allowlist fails CI, and an allowlisted file
that shrinks under the ceiling produces a warning naming the removable entry.
`docs/DEVELOPERS.md` documents both ceilings and the allowlist's purpose.

#### Acceptance Criteria

- `python3 tools/lint_limits.py` exits 0 on the repository as it stands at the
  gate's adoption, with the five allowlisted breaches reported as warnings.
- A source file not on the allowlist that crosses either ceiling makes the
  tool exit non-zero, and the CI lint step fails.
- An allowlisted file that grows past its pinned line count makes the tool
  exit non-zero.
- An allowlisted file that shrinks under the ceiling produces a warning naming
  the removable entry.
- The CI lint step on PR #75 runs green; the full test suite remains 484/0.

