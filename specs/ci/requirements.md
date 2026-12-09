---
spec: ci.spec.md
---

# CI — requirements

Requirements for the repository's GitHub Actions workflows and release installer.

### REQ-ci-1

Enforced by CI, not prose: a dedicated job on a GitHub-hosted runner SHALL
fail when `release.yml` does not select `macos-15`, and SHALL fail when the
repository is public while any workflow names a self-hosted runner. The
two-phase policy is unchanged; this adds the enforcement gate the merge
941bf1ab proved necessary (prose did not stop release.yml landing self-hosted
on party-harness-driving).

Acceptance Criteria:

- The guard job runs on a hosted runner on every push and pull_request.
- With release.yml at any non-macos-15 value the job fails (verified once by
  an intentional dry-run or by rg-in-workflow logic).
- With the repository public and any self-hosted runs-on present, the job
  fails.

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

