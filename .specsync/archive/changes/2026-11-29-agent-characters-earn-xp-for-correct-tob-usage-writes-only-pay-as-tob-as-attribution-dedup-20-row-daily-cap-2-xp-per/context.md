---
change: agent-characters-earn-xp-for-correct-tob-usage-writes-only-pay-as-tob-as-attribution-dedup-20-row-daily-cap-2-xp-per
artifact: context
---

# Context

- Architecture decision: the pay site sits where the command's exit code is
  known (the root dispatcher after the subcommand runs), so every writing verb
  pays through one implementation, not per-verb patches.
- The `--as` value is a CLAIM matched against the configured character roster;
  unknown claims never pay (a mistyped seat cannot mint XP for a stranger).
- Dedup reuses the ledger's existing one-award-per-(beneficiary,kind,workItem)
  rule; the cap is a new UTC-day count over paid usage rows.
