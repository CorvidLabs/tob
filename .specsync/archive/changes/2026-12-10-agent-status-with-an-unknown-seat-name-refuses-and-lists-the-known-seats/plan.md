---
change: agent-status-with-an-unknown-seat-name-refuses-and-lists-the-known-seats
artifact: plan
---

# Plan

## Approach

In `Agent.run` (Sources/tob/Commands/Agent.swift), after the verb-first
refusal and the roster lookup: when `seatName` is non-nil, not one of the
driving verbs (status/send/stop/do), and resolves to no roster seat, write a
plain refusal naming the seat and the known seats, exit 1 (TOB-6). The verb
set mirrors the name-first forms the docs pin.

## Out of scope

- Party-row honesty and the scorecard default rename (Grok minors 1 and 3).

## Steps

1. Implement + unit test (exit code + message content).
2. Full suite; lint; check; review (ask Leif first); ship; PR.

## Risks

- A seat legitimately named like a verb: seats are config names; the verb set
  is small and the refusal lists the known seats so the user can recover.
