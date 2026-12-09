# Lesson bundle: ci-runner-flip-to-self-hosted-ci-yml-and-chough-labels-yml-runs-on-lines-move-to-self-hosted-macos-arm64-now-that-the

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: CI runner flip to self-hosted: ci.yml and chough-labels.yml runs-on lines move to [self-hosted, macOS, ARM64] now that the repo is private and CorvidLabs is out of hosted Actions minutes (Leif directed the switch in pi chat 2026-12-06); release.yml stays on hosted macos-15 to keep the release trust boundary; REQ-ci-1 amended to its two-phase form (private allows self-hosted, public flips back hosted-only in the same change as the visibility switch); developer docs updated to match
- **Kind**: Operations
- **Specs**: ci
- **Paths**: .github/workflows/ci.yml, .github/workflows/chough-labels.yml, specs/ci/requirements.md, specs/ci/history, docs/DEVELOPERS.md, CONTRIBUTING.md
- **Acceptance**: ci.yml and chough-labels.yml select [self-hosted, macOS, ARM64] for every job while the repo is private; release.yml keeps macos-15; no pull_request_target/workflow_run introduced; third-party actions stay SHA-pinned; docs/DEVELOPERS.md and CONTRIBUTING.md updated to describe the two-phase runner policy; the public flip-back duty recorded in the requirement

## Evidence

- Verification commit: `a590a7c2b23abda64aa18b368defe10682bf3ffe`
- Base commit: `7e25c96bb7640fe95362093ffe2fef6a28eddea7`
- Verified by: `specsync check --spec ci`

## From the change's context.md

# Context

CorvidLabs ran out of GitHub-hosted Actions minutes (Leif, 2026-12-06: switch
to self-hosted, then "make qwen do it NOW"). Leif registered five idle
corvid-mac runners at the org level. The first PR attempt (#103) bundled the
workflow flip with template renames and used a no-spec change - the corvid-agent
review correctly rejected it: REQ-ci-1 (self-hosted forbidden) was broken, the
release workflow's trojanized-tag comment contradicted the flip, and template
references dangled. This change is the process-correct redo: flip ci +
chough-labels only, keep release hosted, amend REQ-ci-1 to its two-phase form,
fix the docs. The template rename rework stays on party-harness-driving as its
own change.

## From the change's design.md

# Design

- Labels: [self-hosted, macOS, ARM64] - org runner defaults, so no runner-side
  relabel is needed; any of the five corvid-mac boxes can take the jobs.
- Two-phase policy lives in REQ-ci-1: private allows self-hosted for CI +
  labels; release stays hosted; public flip-back happens with the visibility
  switch in one change.
- Docs state the same policy in DEVELOPERS.md and CONTRIBUTING.md.

## From the change's testing.md

# Testing

- rg over .github/workflows: ci.yml + chough-labels.yml self-hosted with
  [self-hosted, macOS, ARM64]; release.yml macos-15; no pull_request_target or
  workflow_run; SHA pins unchanged.
- specsync change check --commit at the tip; the PR's queued checks become the
  end-to-end proof once the runners pick them up.

## Requirement evidence

| Requirement | Evidence | Outcome |
|---|---|---|
| REQ-ci-1 | `rg -n "runs-on" .github/workflows/` — ci.yml:34,73 and chough-labels.yml:19 select `[self-hosted, macOS, ARM64]`, release.yml:14 keeps `macos-15`; `rg -n "pull_request_target|workflow_run" .github/workflows/` — zero hits; third-party action SHA pins unchanged (git diff shows only runs-on lines + comments); docs/DEVELOPERS.md and CONTRIBUTING.md now state the two-phase policy; REQ-ci-1 amended via the change's ci delta with the public flip-back duty | passed |

## Where these lessons go

- `specs/ci/context.md`
