---
change: switch-tob-ci-to-self-hosted-while-private-the-actions-budget-is-exhausted-and-hosted-jobs-refuse
artifact: requirements
---

# Requirements

### REQ-ci-1 — two-phase runner policy, enforced from the private side too

See deltas/ci.md for the full amended text: the guard job runs self-hosted;
while private it fails when release.yml names a hosted macos runner; when
public it fails when any runs-on names a self-hosted runner (runs-on lines
only).

Acceptance Criteria:

- The guard job runs on the self-hosted runner on every push and pull_request.
- Private + hosted release.yml → guard fails (rg-verified in-tree).
- Public + any self-hosted runs-on → guard fails (rg-verified in-tree).
- All workflows name the self-hosted runner while the repository is private.
