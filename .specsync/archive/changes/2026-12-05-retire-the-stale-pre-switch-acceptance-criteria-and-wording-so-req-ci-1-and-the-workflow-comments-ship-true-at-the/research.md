---
change: retire-the-stale-pre-switch-acceptance-criteria-and-wording-so-req-ci-1-and-the-workflow-comments-ship-true-at-the
artifact: research
---

# Research

- corvid-agent review on #92 (2026-12-05): flagged REQ-ci-1 AC going stale at
  the flip, PRE/POST-SWITCH comments above macos-15 lines, the ci.yml
  toolchain comment claiming a preinstalled Xcode, and DEVELOPERS.md's
  self-hosted runner instructions.
- GitHub-hosted macos-15 ships a Swift 6.x toolchain; the exact version gets
  pinned after the first hosted run confirms it.
- REQ-ci-1's heading was '##' while every other requirement heading is '###';
  normalized in commit 5a226da so delta blocks anchor correctly.
