---
id: 2026-11-25-implement-character-panel-v0
title: Implement character panel v0
type: journal
tags: [chough/journal, chough/closed]
date: 2026-11-25
time: 2026-11-25T16:31:48Z
kind: closed
links:
  - .chough/archive/sessions/2026-11-25-char-panel-q18.md
  - .specsync/archive/changes/2026-11-25-tob-agent-status-renders-character-panels-from-existing-scorecard-and-session-records-per-the-approved-character-layer/
record: .chough/archive/sessions/2026-11-25-char-panel-q18.md
actor:
  - terminal: t14z
---
# Implement character panel v0

Implement character panel v0 (quest q-18): tob agent status renders character panels read-only from scorecard evidence and quest store records

Why: Closed without done: Work completed out-of-band: the orchestrator drove specsync directly (definition approval, verification, scoped review, ship) instead of driving chough stages; native change is archived with authenticated evidence and the scoped review, cases TC-core-agent-panel-appendix/render recorded with evidence. Session closed so the trail reflects reality; the next change runs chough stages end-to-end (vaulted lesson).

Verified: Ran the real handler live (pi chat t14z, 2026-11-25): roster shows FLINT Lv 0 at 85/100 xp with computed sources; --panel flint renders the full sheet (box-drawing, bars, stats with provenance, party, log); --panel nosuchname exits 1 naming known panels; read-only verified in source and tests.

Read more: [the story](../../.chough/archive/sessions/2026-11-25-char-panel-q18.md) · [the archived change](../../.specsync/archive/changes/2026-11-25-tob-agent-status-renders-character-panels-from-existing-scorecard-and-session-records-per-the-approved-character-layer/)
