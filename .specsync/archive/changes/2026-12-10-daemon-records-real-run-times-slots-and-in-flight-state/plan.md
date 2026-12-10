---
change: daemon-records-real-run-times-slots-and-in-flight-state
artifact: plan
---

# Plan

## Approach

1. Daemon.swift runOnce: started/finished capture; running marker write +
   clear; lastRuns/record stamped finished; slot recorded.
2. DaemonScheduler.dueJobs: new lastSlots parameter; stamp = slot ?? run
   time.
3. statusTable: "running since" + outcome "running".
4. Tests: slot no-double-fire pins, in-flight rendering pin; the two
   tick-start pins updated to the real-finish contract.

## Out of scope

- Concurrent job execution / lower default jobTimeout (proposal 4 of the
  investigation — a separate change).
- Finding 4 (agent-status provenance): separate change.
- The weekly-facts unobserved outcome chase: separate.

## Steps

1. Implement; DaemonTests filtered; full suite; lint; check --commit;
   review (ask Leif first); ship.

## Constraints consulted

- HI TOB-6 (plain failures), TOB-9 (real-behaviour tests).
- The Qwen4 q-3 investigation report (2026-12-09): root causes A/B and the
  worked double-fire example; REQ-daemon-6 (no secrets — the marker carries
  only job name + time).
- The re-baseline lesson: delta built from the CURRENT canonical block.

## Risks

- Old state files without slots fall back to run-time comparison — pinned
  by test.
