---
id: 2026-12-21-audit-fold-in-q-24-6
title: Audit fold-in q-24-6
type: journal
tags: [chough/journal, chough/shipped]
date: 2026-12-21
time: 2026-12-21T20:09:03Z
kind: shipped
links:
  - .chough/archive/sessions/2026-12-21-reconcile-080.md
  - .specsync/archive/changes/2026-12-21-reconcile-q21-dogfood-with-main-for-0-8-0/
record: .chough/archive/sessions/2026-12-21-reconcile-080.md
actor:
  - terminal: t1x6
---
# Audit fold-in q-24-6

Audit fold-in q-24-6: reconcile q21-dogfood with main b27f6fb6 (hc retirement #158, tob task verbs, agent verbs #157) keeping the five q-21 fixes; add the runtime field to the README seat shape per REQ-core-25; full suite green; rebuild and install 0.8.0; close q-21

Why: leif decided "Scope approval of reconcile-q21-dogfood-with-main-for-0-8-0": "Approve (Recommended)" (pi chat 01a289c2-aa70-74fc-b05b-36f1490eb102, t1x6 scope interview, answer toolResult 2026-12-21T17:30:35.491Z = 10:30:35 MT — tob-0.8 reconcile scope: merge origin/main b27f6fb6 into q21-dogfood keeping the 5 q-21 fixes, README seat-shape runtime field (REQ-core-25), TobKit 0.8.0 bump, suite green, rebuild+install, close q-21; release prep stays q-24-4.

Verified: Ran swift test --filter testCLIVersionLiteralAndTobKitVersionMatchThePinnedRelease for TC-core-version-single-constant: passed (exit 0).

Read more: [the story](../../.chough/archive/sessions/2026-12-21-reconcile-080.md) · [the archived change](../../.specsync/archive/changes/2026-12-21-reconcile-q21-dogfood-with-main-for-0-8-0/)
