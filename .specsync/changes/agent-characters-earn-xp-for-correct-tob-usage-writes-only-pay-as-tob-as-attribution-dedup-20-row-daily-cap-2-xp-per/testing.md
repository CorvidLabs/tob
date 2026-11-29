---
change: agent-characters-earn-xp-for-correct-tob-usage-writes-only-pay-as-tob-as-attribution-dedup-20-row-daily-cap-2-xp-per
artifact: testing
---

# Testing

Planned verification (worker fills the evidence table at verify time):

| Check | Expected |
|---|---|
| `swift test` | full suite, 0 failures |
| usage pay test | `--as flint quest log` appends one witnessed 2-XP row, work item `usage:quest-log:<id>` |
| no-flag test | same command without `--as`/`TOB_AS` records nothing |
| unknown-name test | `--as nobody` runs, refuses XP on stderr |
| read-only test | `--as flint agent status` records nothing |
| dedup test | second identical write records nothing new |
| cap test | row 21 in a UTC day records 0 XP marked capped |
| panel test | capped rows render distinctly in roster + `tob ledger list` |
