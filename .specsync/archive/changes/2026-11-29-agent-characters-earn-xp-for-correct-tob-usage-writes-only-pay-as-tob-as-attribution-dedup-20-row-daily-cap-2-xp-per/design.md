---
change: agent-characters-earn-xp-for-correct-tob-usage-writes-only-pay-as-tob-as-attribution-dedup-20-row-daily-cap-2-xp-per
artifact: design
---

# Design

- Root flag `--as <seat>` on the tob root AsyncParsableCommand (plus `TOB_AS`
  env when the flag is absent); carried in the parsed root state.
- One pay site after the dispatched subcommand completes with exit 0:
  classify the verb with a fixed read-only list in the binary; resolve the
  claim against the configured character roster; compute
  `usage:<verb>:<target>` (target = the command's primary argument, e.g. the
  quest id); append kind=usage, witnessed, award 2 — or the honest 0-XP capped
  row when the UTC-day count reaches 20; dedup rides the ledger's
  one-award-per-(beneficiary,kind,workItem) rule.
- Panel and `tob ledger list` mark capped rows the way unwitnessed rows are
  marked.
