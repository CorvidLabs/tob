---
change: agent-characters-earn-xp-for-correct-tob-usage-writes-only-pay-as-tob-as-attribution-dedup-20-row-daily-cap-2-xp-per
artifact: tasks
---

# Tasks

- [x] Root `--as <seat>` flag + `TOB_AS` env, intercepted from argv in `Tob.main` and carried to the pay site
- [x] Write/verb classification fixed in the binary (`Tob.payingVerbs`); pay site runs only after a writing subcommand exits 0
- [x] Character resolution against the configured roster; unknown names refuse the XP on stderr, command still runs
- [x] Ledger: witnessed usage row, work item `usage:<verb>:<target>`, 2 XP (`recordUsage`); dedup (`hasUsageAward`); 20-row UTC-day cap with honest 0-XP capped rows (`recordCappedUsage`, `paidUsageCount`)
- [x] Panel + `tob ledger list` mark capped rows
- [x] Tests: pay, no-flag, unknown name, read-only, dedup, cap, env var, panel rendering (UsageXPTests, 10 tests)
- [x] README + CHANGELOG
