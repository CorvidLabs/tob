---
change: tob-daemon-a-resident-tob-process-that-owns-scheduled-jobs-and-drives-seats-through-the-harness-trait-tob-11
artifact: design
---

# Design

```
tob daemon (foreground, launchd KeepAlive)
  └─ DaemonRunner
       ├─ config: [daemon] { log, state, tick_seconds }
       │          [[daemon.jobs]] { name, seat, schedule="daily@HH:MM", cwd, task }
       ├─ DaemonScheduler (pure): (now, lastRuns) -> due jobs (incl. missed-run catch-up)
       ├─ Harness trait (HerdrHarness in production, stub in tests): spawn + wait
       ├─ lock: .local/state/tob/daemon.lock under the user's home (PID, 24h stale reclaim)
       └─ state: .local/state/tob/daemon-state.json under the user's home (last run per job)
```

Boundaries: the daemon knows nothing about Notion or any domain — jobs are
config text. Seats are resolved through the existing seat config; the daemon
never shells out to anything except through the Harness trait. Secrets: the
daemon prints and logs only job name, seat, schedule, and outcome.
