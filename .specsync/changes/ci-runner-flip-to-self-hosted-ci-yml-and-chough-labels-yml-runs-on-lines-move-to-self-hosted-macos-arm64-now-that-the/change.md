---
id: ci-runner-flip-to-self-hosted-ci-yml-and-chough-labels-yml-runs-on-lines-move-to-self-hosted-macos-arm64-now-that-the
state: verifying
type: operations
base_commit: 7e25c96bb7640fe95362093ffe2fef6a28eddea7
---

# CI runner flip to self-hosted: ci.yml and chough-labels.yml runs-on lines move to [self-hosted, macOS, ARM64] now that the repo is private and CorvidLabs is out of hosted Actions minutes (Leif directed the switch in pi chat 2026-12-06); release.yml stays on hosted macos-15 to keep the release trust boundary; REQ-ci-1 amended to its two-phase form (private allows self-hosted, public flips back hosted-only in the same change as the visibility switch); developer docs updated to match

## Intent

CI runner flip to self-hosted: ci.yml and chough-labels.yml runs-on lines move to [self-hosted, macOS, ARM64] now that the repo is private and CorvidLabs is out of hosted Actions minutes (Leif directed the switch in pi chat 2026-12-06); release.yml stays on hosted macos-15 to keep the release trust boundary; REQ-ci-1 amended to its two-phase form (private allows self-hosted, public flips back hosted-only in the same change as the visibility switch); developer docs updated to match

## Affected Canonical Specs

- `ci`

## Acceptance Criteria

- ci.yml and chough-labels.yml select [self-hosted, macOS, ARM64] for every job while the repo is private; release.yml keeps macos-15; no pull_request_target/workflow_run introduced; third-party actions stay SHA-pinned; docs/DEVELOPERS.md and CONTRIBUTING.md updated to describe the two-phase runner policy; the public flip-back duty recorded in the requirement

## No-spec Rationale

Not applicable
