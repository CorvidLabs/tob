---
change: tob-daemon-a-resident-tob-process-that-owns-scheduled-jobs-and-drives-seats-through-the-harness-trait-tob-11
artifact: research
---

# Research

- Existing primitives inspected: `Harness` trait and `HerdrHarness`
  (spawn/send/read/wait/ls/kill over `hc`), seat config loader for
  `[seats.<name>]`, quest handoff model (`tob quest loop` prints but never
  drives — the daemon is the driving counterpart).
- Host precedent tonight: `~/Development/notion-intake/notion-delta-job.sh`
  (launchd wrapper: lock, hc check, delta, spawn, wait) — the behaviour to
  absorb into config + runner.
- macOS supervision: launchd `KeepAlive` + `StartCalendarInterval` both work
  with a foreground resident process; the daemon itself owns scheduling so
  launchd only needs to keep it alive.
