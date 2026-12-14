---
change: the-daemon-reaps-a-seat-s-still-live-session-under-the-spawn-name-before-spawning-the-scheduled-job
artifact: tasks
---

# Tasks

# Tasks

- [x] Session + criteria (DAEMON-9/DAEMON-10)
- [x] Change + interview
- [x] Red-first pins (2 failed red: no reap happened; 1 passed trivially — the no-collision pin)
- [x] Implement reap (DaemonRunner.runJob reaps live sessions under tob-<seat> before spawn; reap failure settles error)
- [x] Full suite green (854 tests, 0 failures, 1 skipped)
- [x] Review findings closed: dup # Testing headings collapsed; sanitization-negative pin + two-stale-refs pin added (both green immediately — honest record)
