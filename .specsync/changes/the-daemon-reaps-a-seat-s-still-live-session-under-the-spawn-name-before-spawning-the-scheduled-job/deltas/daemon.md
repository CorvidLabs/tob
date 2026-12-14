## Modified

### REQUIREMENT REQ-daemon-reap-1

Before spawning a seat's scheduled job, the daemon SHALL tear down any still-live
session under the seat's tob-owned spawn name (idempotent), so a stuck prior worker
cannot starve the seat's schedule; a reap failure settles the slot as error with a
sanitized reason and never crashes the daemon.

#### Acceptance Criteria

- AC1: live session named tob-<seat> is killed through the harness before spawn.
- AC2: reap failure settles the slot error with the sanitized reason; no crash.
- AC3: with the name freed, the spawn proceeds and the slot runs.

#### Source

Root-cause investigation 2026-12-14 (daemon spawn-failed since 12-10); criteria
DAEMON-9/DAEMON-10 in hi/daemon.md; Leif's scope approval in pi chat.
