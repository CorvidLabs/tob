---
change: persistent-rune-workers-owned-by-the-tob-daemon-the-daemon-owns-rune-sessions-that-survive-the-tob-process-and-auto
artifact: design
---

# Design

1. Template body: a `TemplateBodyLoader` in TobKit resolves a template name to
   its body file — installed templates home first, repo mirror fallback, a
   plain error if neither has it. `RuneHarness` delivers body then task as the
   first two sends on agent-runtime launches; shell-command launches unchanged.
2. Persistence: `DaemonRuneSessions` gains spawn/status; the daemon process
   keeps each `RuneSession` alive per name; socket methods: spawn (name, task,
   template, cwd, options), status (all sessions: name, state, idle), read
   (transcript tail), stop (name). The client side in TobKit mirrors them.
   Daemon auto-start: `DaemonHandle.ensureRunning()` — probe the socket, spawn
   `tob daemon run` when absent, wait for the socket, re-probe; idempotent.
3. Unified status: the status command merges herdr rows (existing hc sampling)
   with daemon rune rows into PartySeat (name, backend, state, tokPerSec);
   the CLI prints the party table. Missing rate prints a dash, never a guess.