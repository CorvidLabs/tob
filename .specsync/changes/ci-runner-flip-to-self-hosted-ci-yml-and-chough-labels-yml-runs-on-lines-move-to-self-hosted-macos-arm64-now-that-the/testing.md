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
