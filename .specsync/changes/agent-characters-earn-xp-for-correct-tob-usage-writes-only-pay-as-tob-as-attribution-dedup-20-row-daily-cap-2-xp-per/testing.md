---
change: agent-characters-earn-xp-for-correct-tob-usage-writes-only-pay-as-tob-as-attribution-dedup-20-row-daily-cap-2-xp-per
artifact: testing
---

# Testing

Suite: `swift test` — Executed 352 tests, with 0 failures (2026-11-29, this branch, after the review round).

## Review round 1 (qwen38-reviewer r-usagexp, VERDICT: block, 2026-11-29)

All findings applied:
1. BLOCKING quest handoff/loop are reads → removed from the paying map + pinned in testReadCommandsNeverPay.
2. BLOCKING voice "say"/ledger "append" are phantom commands → map now has the real voice speak/generate/download, no append; testPhantomCommandsNeverPay.
3. MEDIUM agent do quest over-dedup → target keys the quest id after the keyword; testAgentDoQuestKeysTheQuestIdNotTheKeyword.
4. MEDIUM-LOW TOCTOU → one locked recordUsageOnce (flock-held dedup+cap+append); the pay site calls it.
5. LOW map scope vs the delta's universal read → extended to the real writing subcommands (quest side/sub-done, vault init/add/index/sync/push, voice generate/download); README names the fixed set.
6. LOW --as scan crossed subcommand regions → root-position scan only (stops at the verb; honors nothing after it).
7. LOW free-text targets in the ledger → 12-hex sha256 key (testFreeTextTargetIsHashedNotRaw); same text dedups, no raw prose.
8. LOW dead test code → inline capture removed where unused; non-pay pins for handoff/loop + phantoms added.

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
