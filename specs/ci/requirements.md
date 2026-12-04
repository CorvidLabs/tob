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


## REQ-ci-2

CI SHALL fail on every push and pull request where a Swift source file exceeds
800 lines or a function exceeds cyclomatic complexity 15, as counted by
`tools/lint_limits.py`. The five files known to breach the ceiling at the
gate's adoption (Tob.swift, ComfyUI.swift, Character.swift, RuneParsers.swift,
RuneSession.swift) SHALL be allowlisted by name and pinned line count in the
tool; a breach not on the allowlist SHALL fail CI, an allowlisted file that
grows past its pinned count SHALL fail CI, and an allowlisted file that shrinks
under the ceiling SHALL produce a warning naming the removable entry.
`docs/DEVELOPERS.md` SHALL document both ceilings and the allowlist's purpose.

Acceptance criteria:

- `python3 tools/lint_limits.py` exits 0 on the repository as it stands at the
  gate's adoption, with the five allowlisted breaches reported as warnings.
- A source file not on the allowlist that crosses either ceiling makes the
  tool exit non-zero, and the CI lint step fails.
- An allowlisted file that grows past its pinned line count makes the tool
  exit non-zero.
- An allowlisted file that shrinks under the ceiling produces a warning naming
  the removable entry.
- The CI lint step runs green; the full test suite stays at its passing count.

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

