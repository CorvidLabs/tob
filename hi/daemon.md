---
hi: 1
families: [DAEMON]
---

# Daemon

## Intent

<!-- What is this for, and what should it feel like? Write it as a person. -->

## Criteria

- **DAEMON-9**  the daemon reaps a seat's still-live prior session under the spawn name before spawning the seat's scheduled job, so a stuck worker cannot starve the seat's schedule
- **DAEMON-10**  the reaped session's teardown is idempotent and a reap failure is a machine-side error line, never a crash; the spawn then proceeds or the slot errors with its reason
