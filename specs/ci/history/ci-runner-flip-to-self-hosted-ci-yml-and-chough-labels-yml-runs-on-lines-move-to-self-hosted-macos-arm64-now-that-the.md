---
change: "ci-runner-flip-to-self-hosted-ci-yml-and-chough-labels-yml-runs-on-lines-move-to-self-hosted-macos-arm64-now-that-the"
date: 2026-12-07
---

CI runner flip to self-hosted: ci.yml and chough-labels.yml runs-on lines move to [self-hosted, macOS, ARM64] now that the repo is private and CorvidLabs is out of hosted Actions minutes (Leif directed the switch in pi chat 2026-12-06); release.yml stays on hosted macos-15 to keep the release trust boundary; REQ-ci-1 amended to its two-phase form (private allows self-hosted, public flips back hosted-only in the same change as the visibility switch); developer docs updated to match
