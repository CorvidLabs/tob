---
change: ci-runner-flip-to-self-hosted-ci-yml-and-chough-labels-yml-runs-on-lines-move-to-self-hosted-macos-arm64-now-that-the
artifact: research
---

# Research

- REQ-ci-1 (specs/ci/requirements.md:11-28) currently forbids self-hosted
  runners outright; ci.spec.md:52-56 already describes the two-phase form.
- corvid-agent review of PR #103 (2026-12-06): three findings - requirement
  broken as written, workflow comments contradicting, template rename with
  dangling references. All three drive this redo.
- Leif's runner fleet: corvid-mac-0..4, self-hosted macOS ARM64, idle.
- Hosted macOS minutes bill 10x on private repos; corvidlabs is out of
  minutes.
