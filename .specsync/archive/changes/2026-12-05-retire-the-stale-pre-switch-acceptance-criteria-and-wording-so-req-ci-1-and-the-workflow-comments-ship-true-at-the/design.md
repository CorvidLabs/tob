---
change: retire-the-stale-pre-switch-acceptance-criteria-and-wording-so-req-ci-1-and-the-workflow-comments-ship-true-at-the
artifact: design
---

# Design

- REQ-ci-1's AC: replace the "while private" line with the post-switch
  criteria (hosted-only, fork-PR approval as the day-one gate, SHA pins, no
  pull_request_target/workflow_run, persist-credentials false, checksum
  verified). The normative two-phase narrative stays; only the AC list ships
  true.
- Workflow comments: release.yml and chough-labels.yml PRE/POST-SWITCH notes
  rewritten as done/post-switch statements; ci.yml toolchain note no longer
  claims a preinstalled Xcode version.
- docs/DEVELOPERS.md: CI section describes hosted macos-15 and the
  fork-approval gate; no self-hosted registration instructions.
