---
change: agent-characters-earn-xp-for-correct-tob-usage-writes-only-pay-as-tob-as-attribution-dedup-20-row-daily-cap-2-xp-per
artifact: tasks
---

# Tasks

- [ ] Root `--as <seat>` flag + `TOB_AS` env, parsed on the tob root and carried to the pay site
- [ ] Write/verb classification fixed in the binary; pay site runs only after a writing subcommand exits 0
- [ ] Character resolution against the configured roster; unknown names refuse the XP on stderr, command still runs
- [ ] Ledger: witnessed usage row, work item `usage:<verb>:<target>`, 2 XP; dedup by work item; 20-row UTC-day cap with honest 0-XP capped rows
- [ ] Panel + `tob ledger list` mark capped rows
- [ ] Tests: pay, no-flag, unknown name, read-only, dedup, cap, env var, panel rendering
- [ ] README + CHANGELOG
