# Tasks

- [x] pty_runner + result port, parity-tested (826a702; 17 tests).
- [x] parsers port (sanitizer, screen, prompt detector, table/kv, width) (a85a865-12fed35; hand-rolled ANSI scanner, no invalid regex).
- [x] session core port (send-and-settle, pending-send semantics, transcript) (12fed35; council findings implemented: absorb(fresh:) incremental + quiet-tick-is-a-decision).
- [x] RuneHarness Harness-trait adapter + backend selection (3f397db-320aa8f: rune/rune-shell seats answer in AgentCommandHarness) + witnessed completions (quest-done-follows-evidence) + cwd honor (606e6a1).
- [x] Full suite green: 458/0 on 0.4.1. The LIVE e2e suite (tob-live-smoke) still drives the herdr backend — switching it to rune is the follow-up (the rune backend is selectable per-seat; the smoke suite predates it).
