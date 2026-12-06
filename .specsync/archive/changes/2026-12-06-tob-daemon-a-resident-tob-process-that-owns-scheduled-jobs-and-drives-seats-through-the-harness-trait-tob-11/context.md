---
change: tob-daemon-a-resident-tob-process-that-owns-scheduled-jobs-and-drives-seats-through-the-harness-trait-tob-11
artifact: context
---

# Context

Leif, 2026-12-05, in pi chat: "i mean tob shouild be the daemon and then it
drive all of it" (captured as TOB-11). Tonight's Notion library maintenance
grew an ad-hoc launchd wrapper script (`notion-delta-job.sh`) that hand-rolls
spawn/wait/link-fix logic — exactly the shell glue TOB-8 says belongs in tob.
The daemon makes tob the resident process that owns scheduled jobs and drives
seats through the existing harness trait, so jobs are config, not scripts.

Facts established tonight:
- Herdr Core (`hc`) is the harness backend; `HerdrHarness` already implements
  spawn/send/read/wait/ls/kill.
- Seats are declared in the user's home seats file `.config/tob/tob.toml`, under `[seats.<name>]`.
- The first consumer is the Notion library delta job: daily at 10:00, seat
  `vault-librarian`, cwd `<redacted:home-path>`, task text naming
  delta.json and the no-trash rule.
- launchd supervises (`KeepAlive`); the daemon must be foreground, single
  instance, and honest about failures (TOB-2/TOB-6).
