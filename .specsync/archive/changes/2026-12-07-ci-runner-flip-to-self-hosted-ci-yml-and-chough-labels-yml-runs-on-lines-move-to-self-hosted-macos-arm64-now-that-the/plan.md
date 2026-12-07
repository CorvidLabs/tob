---
change: ci-runner-flip-to-self-hosted-ci-yml-and-chough-labels-yml-runs-on-lines-move-to-self-hosted-macos-arm64-now-that-the
artifact: plan
---

# Plan

## Approach

1. ci.yml + chough-labels.yml: the four runs-on lines (excluding release.yml)
   become [self-hosted, macOS, ARM64] - the default labels of Leif's
   corvid-mac runners, no custom label needed.
2. release.yml untouched: stays macos-15 (trust boundary; one job per tag is
   negligible minutes).
3. REQ-ci-1 amended via the delta to the two-phase form; history entry added.
4. docs/DEVELOPERS.md and CONTRIBUTING.md: replace the "no self-hosted
   machine ever executes CI code" promise with the two-phase policy.
5. All workflow comments updated so they describe what the file now does.

## Out of scope

- release.yml runner change; template renames (own change on
  party-harness-driving); the repo visibility flip (when it happens, hosted-
  only returns in the same change).

## Steps

1. Edit the two workflows; grep verify.
2. Apply the delta to specs/ci (through the change, not hand-edited), history
   entry.
3. Docs updates; specsync change check; commit; push to the PR branch.

## Risks

- Jobs queue if the org runners lose their default labels: they are standard
  self-hosted labels (self-hosted, macOS, ARM64) per Leif's runner list.
- Xcode/Swift toolchain path on the CI Mac may differ from the hosted image:
  DEVELOPER_DIR may need a follow-up if the build fails on the runner.

## Constraints consulted

- REQ-ci-1's trust model: stranger-authored code never runs on a self-hosted
  runner; fork PRs gated by the repo setting and unread-diff rule.
- Leif's decisions in pi chat (switch to self-hosted; the corvid-mac fleet).
- corvid-agent's PR #103 review (three findings, all accepted).
