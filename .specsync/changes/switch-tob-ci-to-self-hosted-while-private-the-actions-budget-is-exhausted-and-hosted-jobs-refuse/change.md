---
id: switch-tob-ci-to-self-hosted-while-private-the-actions-budget-is-exhausted-and-hosted-jobs-refuse
state: verifying
type: feature
base_commit: fb24b5d39230501a0335971cabf6e727306aaf63
---

# Switch-tob-ci-to-self-hosted-while-private-the-actions-budget-is-exhausted-and-hosted-jobs-refuse

## Intent

switch-tob-ci-to-self-hosted-while-private-the-actions-budget-is-exhausted-and-hosted-jobs-refuse

## Affected Canonical Specs

- `ci`

## Acceptance Criteria

- Guard job runs self-hosted; private phase fails when release.yml names a hosted macos runner; public phase fails when any runs-on names self-hosted; all workflows name the self-hosted runner while private (rg-verified in-tree)

## No-spec Rationale

Not applicable
