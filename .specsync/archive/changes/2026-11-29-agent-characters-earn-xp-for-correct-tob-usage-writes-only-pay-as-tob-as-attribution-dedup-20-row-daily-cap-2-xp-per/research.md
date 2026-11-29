---
change: agent-characters-earn-xp-for-correct-tob-usage-writes-only-pay-as-tob-as-attribution-dedup-20-row-daily-cap-2-xp-per
artifact: research
---

# Research

- The ledger already enforces one award per (beneficiary, kind, work item) —
  dedup needs no new machinery, only the work-item key.
- Award sizes are fixed in the binary (awardValue(forEvent:)); usage joins as
  a new kind with value 2, cap enforced at the pay site, not in the ledger.
- Precedent: the witnessed-turn rule (REQ-core-39) and its capped/unwitnessed
  row rendering in the panel.
