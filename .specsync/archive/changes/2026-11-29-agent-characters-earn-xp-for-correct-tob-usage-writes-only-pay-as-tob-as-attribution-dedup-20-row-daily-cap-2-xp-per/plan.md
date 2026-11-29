---
change: agent-characters-earn-xp-for-correct-tob-usage-writes-only-pay-as-tob-as-attribution-dedup-20-row-daily-cap-2-xp-per
artifact: plan
---

# Plan

## Approach

One pay site at the tob root dispatcher, after the dispatched subcommand
completes with exit 0: classify the verb (fixed read-only list in the binary),
resolve the `--as`/`TOB_AS` claim against the configured character roster,
compute the work item `usage:<verb>:<target>`, then append the witnessed
usage row (2 XP), a deduped no-row, or the honest 0-XP capped row.

## Out of scope

- Read commands ever paying; per-verb pay patches; any config knob for the
  award size or the cap; cloud or non-local attribution; XP affecting command
  behavior beyond the ledger row.

## Steps

1. Root `--as <seat>` flag + `TOB_AS` env fallback on the tob root command.
2. Write/verb classification list fixed in the binary.
3. Character resolution against the configured roster; unknown claims refuse
   the XP on stderr while the command itself still runs.
4. Pay site: witnessed usage row (kind=usage, 2 XP, work item
   `usage:<verb>:<target>`), dedup by work item, 20-row UTC-day cap with
   honest 0-XP capped rows.
5. Panel + `tob ledger list` mark capped rows.
6. Tests: pay, no-flag, unknown name, read-only, dedup, cap, env var, panel.
7. README + CHANGELOG.

## Risks

- Farming: mitigated by writes-only + dedup + daily cap (Leif's answers).
- Wrong attribution: mitigated by roster matching (unknown claims never pay).
- Verb misclassification: the read-only list is fixed and tested.

## Constraints consulted

- TOB-10 (Leif's 2026-11-28 interview criterion): writes-only, --as/TOB_AS,
  dedup + 20-row daily cap, 2 XP witnessed rows.
- REQ-core-39 precedent: one award per (beneficiary, kind, work item);
  awardValue fixed in the binary; panel marks special rows plainly.
- XP display-only (standing rule from the RPG design council).
