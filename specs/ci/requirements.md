---
spec: ci.spec.md
---

# CI — requirements

Requirements for the repository's GitHub Actions workflows and release installer.

### REQ-ci-1

No stranger-authored code ever executes on a self-hosted runner. While the
repository is private, the CI and chough-labels workflows SHALL select the
CorvidLabs CI Mac (`runs-on: [self-hosted, macOS, ARM64]`); the release
workflow SHALL keep an ephemeral GitHub-hosted `macos-15` runner so a
trojanized tag can never publish binaries from a trusted machine. The day-one
gate for fork pull requests SHALL be the repository setting "Require approval
for all external contributors", plus never approving a workflow-diff pull
request unread. When the repository flips public, every workflow SHALL return
to hosted-only runners in the same change as the visibility switch (the
two-phase form already described in ci.spec.md). Third-party actions SHALL be
pinned to full commit SHAs; `pull_request_target` and `workflow_run` SHALL NOT
be introduced; checkouts SHALL set `persist-credentials: false`; the release
job SHALL publish a SHA-256 checksum beside every release asset and
`scripts/install.sh` SHALL verify it.

Acceptance Criteria:

- ci.yml and chough-labels.yml select `[self-hosted, macOS, ARM64]` for every
  job while the repository is private; release.yml selects `macos-15`
  (rg verified).
- The public flip-back is recorded in this requirement's text and SHALL be
  executed in the same change as the visibility switch.
- No workflow contains `pull_request_target` or `workflow_run` (rg verified).
- All third-party actions are pinned to 40-hex SHAs (rg verified).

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

