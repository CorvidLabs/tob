---
change: ci-runner-flip-to-self-hosted-ci-yml-and-chough-labels-yml-runs-on-lines-move-to-self-hosted-macos-arm64-now-that-the
artifact: design
---

# Design

- Labels: [self-hosted, macOS, ARM64] - org runner defaults, so no runner-side
  relabel is needed; any of the five corvid-mac boxes can take the jobs.
- Two-phase policy lives in REQ-ci-1: private allows self-hosted for CI +
  labels; release stays hosted; public flip-back happens with the visibility
  switch in one change.
- Docs state the same policy in DEVELOPERS.md and CONTRIBUTING.md.
