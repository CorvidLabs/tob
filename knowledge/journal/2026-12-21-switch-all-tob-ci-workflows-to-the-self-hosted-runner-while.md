---
id: 2026-12-21-switch-all-tob-ci-workflows-to-the-self-hosted-runner-while
title: Switch all tob CI workflows to the self-hosted runner while the repo…
type: journal
tags: [chough/journal, chough/closed]
date: 2026-12-21
time: 2026-12-21T16:43:42Z
kind: closed
links: [.chough/archive/sessions/2026-12-09-2026-12-09-selfhosted-ci.md]
record: .chough/archive/sessions/2026-12-09-2026-12-09-selfhosted-ci.md
actor:
  - terminal: t2fx
---
# Switch all tob CI workflows to the self-hosted runner while the repo…

Switch all tob CI workflows to the self-hosted runner while the repo is private (Leif, 2026-12-09: 'OHHH OMG PLEASE SWITCH ALL TO SELF-HOSTED ... we fucked up and switched to github hosted, but didn't make the repo public and then that burned all of our actions'). release.yml back to self-hosted; guard job off hosted ubuntu-latest; release.yml-must-be-macos-15 check amended to the two-phase policy; REQ-ci-1 re-amended.

Why: Closed without done: Stale intent-stage note from 2026-12-09; no change was ever opened; CI runner policy must be re-verified against current main before any new work — reopening as a fresh session if still needed

Read more: [the story](../../.chough/archive/sessions/2026-12-09-2026-12-09-selfhosted-ci.md)
