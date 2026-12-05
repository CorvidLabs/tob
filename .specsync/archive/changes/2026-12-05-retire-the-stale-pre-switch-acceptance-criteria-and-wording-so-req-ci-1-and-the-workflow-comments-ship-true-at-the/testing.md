---
change: retire-the-stale-pre-switch-acceptance-criteria-and-wording-so-req-ci-1-and-the-workflow-comments-ship-true-at-the
artifact: testing
---

# Testing

- rg: no workflow file contains 'PRE-SWITCH' or 'POST-SWITCH'; all runs-on
  lines are macos-15; no pull_request_target / workflow_run anywhere under
  .github; persist-credentials false on checkouts.
- specsync check green; python3 tools/lint_limits.py clean.

## Requirement evidence

| Requirement | Evidence | Result |
|---|---|---|
| REQ-ci-1 | rg over .github/workflows/*.yml + specs/ci/requirements.md at the delivered head; specsync check | recorded at check stage |
