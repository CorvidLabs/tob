---
id: 2026-12-19-tob-0-7-0-release-prep-green-branch-awaiting-the-human-release
title: "tob 0.7.0 release prep: green branch awaiting the human release act"
type: journal
tags: [chough/journal, chough/shipped]
date: 2026-12-19
time: 2026-12-19T00:49:52Z
kind: shipped
links: [.chough/archive/sessions/2026-12-19-rel-070.md]
record: .chough/archive/sessions/2026-12-19-rel-070.md
actor:
  - terminal: t25z
---
# tob 0.7.0 release prep: green branch awaiting the human release act

0.6.0 -> 0.7.0 on release/0.7.0: TobKit.version, the three pin-test literals, README, docs/ARCHITECTURE, the mechanical spec version pins (core/package requirements+testing, the bump #84 and 0cb3d24 made), the version-constant case text, and CHANGELOG [0.7.0] - 2026-12-18 from the 47 commits since v0.6.0 - the hc-passthrough retirement leads Removed, the native verbs lead Added.

Verified: swift build exit 0; swift test 913 executed / 0 failures / 1 skipped / exit 0; lint_limits.py exit 0; tob --version -> 0.7.0 and tob env -> TobKit v0.7.0 exit 0; TC-core-version-single-constant re-run passed.

Next: the human decides the release act - push release/0.7.0, PR to main, squash-merge, tag v0.7.0. The dispatch's 'Leif approved' is second-hand; per the standing rule it is not a recordable approval.

Read more: [the story](../../.chough/archive/sessions/2026-12-19-rel-070.md)
