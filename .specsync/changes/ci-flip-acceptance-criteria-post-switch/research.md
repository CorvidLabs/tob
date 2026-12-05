---
change: ci-flip-acceptance-criteria-post-switch
artifact: research
---

# Research

- corvid-agent review on #92 (2026-12-05, da190d8): flagged REQ-ci-1 AC going
  stale at the flip, PRE/POST-SWITCH comments above macos-15 lines in
  release.yml and chough-labels.yml, the ci.yml toolchain comment claiming a
  preinstalled Xcode, and DEVELOPERS.md's self-hosted runner instructions.
- rg over .github/workflows: the old cutoff hash string appears only in
  .specsync files, so the workflow comments are the only product-surface
  changes.
- GitHub-hosted macos-15 ships a Swift 6.x toolchain; the exact version gets
  pinned after the first hosted run confirms it.
