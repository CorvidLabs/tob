---
id: party-cast-1
state: archived
type: feature
base_commit: 91becbe5cf3255c025d531619aec718c13668812
---

# Party-cast-1

## Intent

party-cast-1

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- Characters read from the user's seats config (TOB_SEATS) with an honest empty roster when missing; a configured seat with no evidence renders an honest empty sheet at level 0; roles + party file + tob party cast bind declared roles to configured seats with hard-requirement refusals and cast-time binding digests; tob agent <name> do quest | status | send | stop work through the harness trait with sessions outliving the starting command (cross-process outcome persistence); tob agent party <party> "<message>" fans out to advisor seats in turn under one shared deadline, writes per-seat verdict files, prints every reply plus a disagreement line, and records the round in the quest log; the evidence ledger (~/.local/share/tob/ledger/events.jsonl) is hash-chained, refuses rows without citation, and the panel unions+dedups ledger awards with scorecard rows; XP stays display-only; swift test passes (293/0).

## No-spec Rationale

Not applicable

## Approval annotation (2026-11-28)

Leif's own words closing the definition-approval question, pi chat t14z
2026-11-28: **"Umm I approve all of those, make it easier for me to approve"** —
replying to the enumerated list that named this change. Earlier approval
citations in this record (handoff-brief words relayed as "Leif's dictated
brief, verbatim") are annotated, not erased: the brief was drafted by the
external reviewer, so it authorized scope, not the definition. The approval
protocol set 2026-11-28: only Leif's own enumerated "I approve" is a definition
approval; batch approval of an enumerated list counts.
