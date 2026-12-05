---
change: retire-the-stale-pre-switch-acceptance-criteria-and-wording-so-req-ci-1-and-the-workflow-comments-ship-true-at-the
artifact: context
---

# Context

PR #92 (the hosted-runner flip) merges at the visibility switch. corvid-agent's
review flagged that REQ-ci-1's acceptance criteria describe the pre-switch
state and go false the moment the flip lands, and that release.yml,
chough-labels.yml and docs/DEVELOPERS.md still carry PRE-SWITCH wording above
macos-15 lines. This change retires the stale AC line and wording so the spec
is true in the state it ships. It also normalizes REQ-ci-1's heading level to
### (the level every other requirement heading uses and the level specsync
delta blocks anchor on) — committed separately at 5a226da.
