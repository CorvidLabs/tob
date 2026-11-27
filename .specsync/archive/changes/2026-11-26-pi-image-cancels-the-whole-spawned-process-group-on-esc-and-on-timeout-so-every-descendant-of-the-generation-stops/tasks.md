---
change: pi-image-cancels-the-whole-spawned-process-group-on-esc-and-on-timeout-so-every-descendant-of-the-generation-stops
---

## Tasks

- [x] T1 `streamCommand`: POSIX `detached: true` spawn + `killGroup`
      (group SIGTERM with ESRCH/non-POSIX fallback to the single child)
      at the timeout and abort sites; export `streamCommand`
- [x] T2 Extension test — abort kills the group: fake command with a
      live grandchild, pids to a file (`$$ $!` as `$1` — stdout is
      filtered by `imageStatusLine`), abort, poll both pids to ESRCH,
      `killed === true`
- [x] T3 Extension test — timeout kills the group: same script, short
      timeout, code 124, both pids dead
- [x] T4 Extension tests — old input: normal exit 0 (code 0,
      `killed === false`), and a late abort after exit throws nothing
- [x] T5 `fledge run test-pi` green; `swift build && swift test` green
      (no Swift touched, run per the quest's gate)
