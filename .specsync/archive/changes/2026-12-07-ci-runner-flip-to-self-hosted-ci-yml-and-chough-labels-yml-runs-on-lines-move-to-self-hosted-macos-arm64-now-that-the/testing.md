---
change: ci-runner-flip-to-self-hosted-ci-yml-and-chough-labels-yml-runs-on-lines-move-to-self-hosted-macos-arm64-now-that-the
artifact: testing
---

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
