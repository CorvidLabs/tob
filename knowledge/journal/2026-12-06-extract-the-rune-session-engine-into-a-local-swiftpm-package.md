---
id: 2026-12-06-extract-the-rune-session-engine-into-a-local-swiftpm-package
title: Extract the rune session engine into a local SwiftPM package
type: journal
tags: [chough/journal, chough/closed]
date: 2026-12-06
time: 2026-12-06T01:40:14Z
kind: closed
links: [.chough/archive/sessions/2026-12-05-rune-package.md]
record: .chough/archive/sessions/2026-12-05-rune-package.md
actor:
  - terminal: t14z
---
# Extract the rune session engine into a local SwiftPM package

Extract the rune session engine into a local SwiftPM package (Packages/RuneCore): RunePTY, RuneSession, RuneSessionPending, RuneParsersDetect, RuneParsersText, RuneScreen, RuneTables, RuneResult move; RuneHarness stays in TobKit (it implements tob's Harness trait and reads seats/templates config); behavior byte-identical, all tests green

Why: Closed without done: superseded: the RuneCore extraction shipped through PR #87 (merged as 581f056 on main); this checkout's copy of the session was left active when the work moved to its own checkout and PR — closing it so the active pointer is honest

Read more: [the story](../../.chough/archive/sessions/2026-12-05-rune-package.md)
