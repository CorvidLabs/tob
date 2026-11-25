---
change: pi-image-cancels-the-whole-spawned-process-group-on-esc-and-on-timeout-so-every-descendant-of-the-generation-stops
---

## Tasks

- [ ] T1 `streamCommand`: POSIX `detached: true` spawn + `killGroup`
      (group SIGTERM with ESRCH/non-POSIX fallback to the single child)
      at the timeout and abort sites; export `streamCommand`
- [ ] T2 Extension test — abort kills the group: fake command with a
      live grandchild, PIDS line, abort, poll both pids to ESRCH,
      `killed === true`
- [ ] T3 Extension test — timeout kills the group: same script, short
      timeout, code 124, both pids dead
- [ ] T4 Extension tests — old input: normal exit 0 (code 0,
      `killed === false`), and a late abort after exit throws nothing
- [ ] T5 `fledge run test-pi` green; `swift build && swift test` green
      (no Swift touched, run per the quest's gate)
