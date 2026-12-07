---
change: switch-tob-ci-from-github-hosted-macos-15-runners-to-self-hosted-corvidlabs-ci-mac-runner-labels-4-runs-on-lines-across
artifact: research
---

# Research

- Current state: 4 occurrences of runs-on: macos-15 (ci.yml:34, ci.yml:73,
  release.yml:14, chough-labels.yml:19) plus a comment mention in ci.yml:18.
- Target: [self-hosted, macOS, corvidlabs-ci] on each; the label matches the
  runner Leif registers on the CorvidLabs CI Mac.
- Hosted macOS minutes bill at 10x on private repos; self-hosted is free.
