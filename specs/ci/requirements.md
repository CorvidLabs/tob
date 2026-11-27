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

