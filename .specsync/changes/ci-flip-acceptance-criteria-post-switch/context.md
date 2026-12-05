---
change: ci-flip-acceptance-criteria-post-switch
artifact: context
---

# Context

PR #92 (the hosted-runner flip, reopened) merges at the visibility switch.
corvid-agent's review flagged that REQ-ci-1's acceptance criteria describe the
pre-switch state ("While private: pull_request jobs' runs-on is self-hosted")
which goes false the moment the flip lands, and that release.yml,
chough-labels.yml and docs/DEVELOPERS.md still carry PRE-SWITCH wording above
macos-15 lines. This change retires the stale AC line and wording so the
spec is true in the state it ships.
