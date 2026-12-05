---
change: ci-flip-acceptance-criteria-post-switch
artifact: testing
---

# Testing

- rg: no workflow file contains 'PRE-SWITCH', 'POST-SWITCH', or
  'self-hosted' outside the REQ-ci-1 narrative line; all runs-on lines are
  macos-15.
- rg: no pull_request_target / workflow_run anywhere under .github.
- specsync check green; python3 tools/lint_limits.py clean.

## Requirement evidence

| Requirement | Evidence | Result |
|---|---|---|
| REQ-ci-1 | rg over .github/workflows/*.yml + specs/ci/requirements.md diff at the delivered head; specsync check | rg verified at the delivered head: 4 runs-on macos-15 lines, zero PRE/POST-SWITCH strings, zero pull_request_target/workflow_run, persist-credentials false on checkouts; specsync check green | pass |
