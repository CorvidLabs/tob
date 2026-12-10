---
change: daemon-records-real-run-times-slots-and-in-flight-state
artifact: context
---

# Context

The 2026-12-10 facts roll-up (q-3 finding 1, root-caused by the Qwen4
investigation, /tmp/q3-flags/REPORT.md): the daemon's 21:30 tick ran both
jobs; the roll-up at 21:57 read morning-facts as "never" (state saved only
after each job), and every job in a tick was stamped with the tick's START
time — morning-facts finishing 21:58 was recorded 21:30:43. The identical
stamps also let a catch-up that finishes before its own slot double-fire at
the next tick.
