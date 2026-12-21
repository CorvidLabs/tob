---
change: the-daemon-reaps-a-seat-s-still-live-session-under-the-spawn-name-before-spawning-the-scheduled-job
artifact: context
---

# Context

# Context

Root-caused 2026-14-12: daemon jobs spawn seats under fixed names tob-<seat> (AgentCommandHarness.spawnName); a prior still-live session holds the name, hc refuses (exit 1, no JSON kind), and every later slot for that seat errors spawn-failed (observed 2026-12-10..13 for bonsai + weekly-facts). Leif approved the scope in pi chat ("i approve", 2026-12-14).
# Context

Root-caused 2026-12-14: daemon jobs spawn seats under fixed names tob-<seat> (AgentCommandHarness.spawnName); a prior still-live session holds the name, hc refuses (exit 1, no JSON kind), and every later slot for that seat errors spawn-failed (observed 2026-12-10..13 for bonsai + weekly-facts). Leif approved the scope in pi chat ("i approve", 2026-12-14).
