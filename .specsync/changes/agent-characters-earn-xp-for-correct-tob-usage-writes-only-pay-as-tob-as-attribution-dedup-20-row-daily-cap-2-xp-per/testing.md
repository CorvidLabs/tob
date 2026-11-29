---
change: agent-characters-earn-xp-for-correct-tob-usage-writes-only-pay-as-tob-as-attribution-dedup-20-row-daily-cap-2-xp-per
artifact: testing
---

# Testing

Suite: `swift test` — Executed 348 tests, with 0 failures (2026-11-29, this branch).

New tests (Tests/TobKitTests/UsageXPTests.swift, 10): pay under `--as` (witnessed
usage row, work item `usage:<verb>:<target>`, award 2), no-flag records nothing,
unknown claim records nothing, reads never pay (agent status / quest list /
ledger verify / help), `TOB_AS` env claims, same write pays once + distinct
target pays again, row 21 is the capped 0-XP row (20 paid / 1 capped, capped
never counts toward the cap), `ledger list` marks capped rows "capped"
(never "unwitnessed"), `party cast` pays with a distinct target.

Real-binary checks (2026-11-29, /tmp ledger):
- `--as nobody quest log …` → stderr `usage xp: no character 'nobody' — xp refused`, 0 rows.
- `--as flint quest log q-20 …` → 1 row; repeat → still 1 (dedup); q-21 → 2 rows.
- `agent status` / `quest list` under `--as flint` → 0 new rows.
- 21 distinct paying writes → 20 paid + row 21 `claim capped, witnessed false`.
- Panel renders `… · witnessed 20 · unwitnessed 0 · capped 1 · …`.

The award sizes test now pins `usageAward == 2` and `usageDailyCap == 20`
(REQ-core-41 fixed-in-binary rule).
