---
id: 2026-12-06-build-the-party-conductor-change-on-branch-party-harness
title: Build the party-conductor change on branch party-harness-driving
type: journal
tags: [chough/journal, chough/shipped]
date: 2026-12-06
time: 2026-12-06T20:55:48Z
kind: shipped
links:
  - .chough/archive/sessions/2026-12-06-2026-12-06-t14z-party-harness.md
  - .specsync/archive/changes/2026-12-06-party-conductor-launches-through-the-harness-backend/
record: .chough/archive/sessions/2026-12-06-2026-12-06-t14z-party-harness.md
actor:
  - terminal: t14z
---
# Build the party-conductor change on branch party-harness-driving

Build the party-conductor change on branch party-harness-driving: conductor launches through tob harness run, one-command party backend switch (herdr/rune) that prints which is live, daemon-owned rune sessions, one identical task per backend with party tok/s from the PartyDps sampler

Why: leif decided "Scope approval: build the party-conductor change per the plan in 7cd6ecfc — conductor launches through tob harness run (conductor never calls hc run; HerdrHarness keeps hc), daemon process owns the live rune session (later tob commands ask the daemon; the session-store file is the record), one command switches the party herdr/rune and prints which is live, one identical task per backend with party tok/s from the PartyDps sampler; only new test file Tests/TobKitTests/PartyHarnessTests.swift; core added to affected_specs; no menu bar, no visibility change, no edits to PR #100 or #99": "Yes.

Read more: [the story](../../.chough/archive/sessions/2026-12-06-2026-12-06-t14z-party-harness.md) · [the archived change](../../.specsync/archive/changes/2026-12-06-party-conductor-launches-through-the-harness-backend/)
