---
change: tob-daemon-a-resident-tob-process-that-owns-scheduled-jobs-and-drives-seats-through-the-harness-trait-tob-11
artifact: testing
---

# Testing

- Unit: `DaemonScheduler` due/missed-run decisions across clock boundaries
  (job time passed while down, already-run-today, malformed schedule).
- Integration: the `Daemon` runner against a stub `Harness` (records spawns,
  returns canned outcomes) with a temp log/state — one line per run, failure
  recorded, loop continues.
- Refusals: unknown/incomplete seat, second instance with live lock, stale
  lock reclaimed after 24h.
- Handler: `tob daemon --once` and `status` through the real command entry
  with a temporary config (TOB-9, real paths, not just helpers).
- Commands: `swift build`, `swift test`.
