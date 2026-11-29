---
id: agent-characters-earn-xp-for-correct-tob-usage-writes-only-pay-as-tob-as-attribution-dedup-20-row-daily-cap-2-xp-per
state: verifying
type: feature
base_commit: eefeb1c1e83c68d34d7d09c120c145dfef432a07
---

# Agent characters earn XP for correct tob usage: writes-only pay, --as/TOB_AS attribution, dedup + 20-row daily cap, 2 XP per witnessed row

## Intent

agent characters earn XP for correct tob usage: writes-only pay, --as/TOB_AS attribution, dedup + 20-row daily cap, 2 XP per witnessed row

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- One witnessed 2-XP usage row per (seat, verb, target) for write commands that exit 0 under --as/TOB_AS; reads, unnamed humans and unknown names record nothing; row 21 per UTC day records 0 XP marked capped; panel and ledger list mark capped rows; XP display-only.

## No-spec Rationale

Not applicable
