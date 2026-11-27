---
id: 2026-11-26-party-dps-meter-for-tob
title: Party DPS meter for tob
type: journal
tags: [chough/journal, chough/shipped]
date: 2026-11-26
time: 2026-11-26T17:55:57Z
kind: shipped
links:
  - .chough/archive/sessions/2026-11-26-q-9-7.md
  - .specsync/archive/changes/2026-11-26-party-dps-meter-aggregate-per-seat-and-per-character-token-generation-rate/
record: .chough/archive/sessions/2026-11-26-q-9-7.md
actor:
  - terminal: t14z
---
# Party DPS meter for tob

Party DPS meter for tob: aggregate per-seat and per-character token generation rate from omlx usage.models plus per-agent hc screen samples, render party DPS in tob agent status and --json

Why: leif decided "Approve the scope of party-dps-meter-aggregate-per-seat-and-per-character-token-generation-rate": "Approve + merge design doc (Recommended)" (pi chat t14z morning interview, 2026-11-26); recorded by pi-t14z; a relayed claim, not authenticated; no native approval ran (--no-native)

Verified: Party DPS meter: TobKit PartyDps aggregation tests (fake fixtures + real-path oMLX decode) green; full swift build / swift test (151 tests, 0 failures) and release build green; real-path run of built binary tob agent status and tob agent status --json exercised the dps line and dps object.

Read more: [the story](../../.chough/archive/sessions/2026-11-26-q-9-7.md) · [the archived change](../../.specsync/archive/changes/2026-11-26-party-dps-meter-aggregate-per-seat-and-per-character-token-generation-rate/)
