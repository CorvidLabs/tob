---
change: leif-xp-runescape-curve-and-weighted-sources
artifact: testing
---

# Testing

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-26 | `XpSourcesTests.testClassicCurveThresholdsArePinned` (L1 0, L2 83, L3 174, L10 1154, L50 101333, L92 6517253, L99 13034431, cap 99); `testLevelCurveBoundariesDefaultBase` (sqrt boundaries unchanged); `testFlintExtractStillComputesLevel0And85XpAtCurveSqrt`; config validation `testCharacterConfigValidationIsPlainAndNamesTheValue` (classic accepted, linear refused) |
| REQ-core-38 | `XpSourcesTests` (defaults without a file, every table honored, unknown source name refuses plain, name map resolves); `testSharedModelTotalPaysNoSeat`; `testOwnedModelWithNoUsageStillGetsAnHonestZero`; `testDuplicateRosterKeysResolvingToOneSeatAreOneOwner`; `testOwnedModelRequestsSurviveASharedModelMark`; `testRuntimeSourcesPayOwnRatesOnly` (borrowed rate and nil rate pay nothing); `testConfidenceZeroOnAWitnessedRealAttemptPaysTheFloor` (a real attempt pays the floor), `testBareDonePaysZeroRegardlessOfConfidence` (a bare unwitnessed done pays 0 regardless), `testConfidenceAtFullAtPaysTheFullAward`, `testEventWithoutConfidenceKeepsTheFullAward` (history never repriced; legacy line/hash unchanged); `testLiveSeatIsNeverStolenByTheNameMap` (a live seat's own scorecard and ledger rows pay itself, evidence awards AND the confidence/tob-use bars agree); `testAliasFileRowsSurviveAlongsideTheSeatOwnFile`; `testTobUseBarDeduplicatesByWorkItemForLife` |
| REQ-core-41 | Usage award/cap from config: `testUsageAwardAndCapComeFromXpToml` (defaults 2/40, configured values honored, capped rows honest 0-XP); existing parse-derived work-item, dedup and flag-position pins unchanged and green |

Final run (2026-12-11): full `swift test` = **714 tests, 1 skipped, 0 failures** (baseline 692 + 22 new XpSourcesTests); `python3 tools/lint_limits.py` clean (800 lines/file, complexity 15).

Live render on a temp home (HOME + TOB_CONFIG_HOME temp, four-seat tob.toml, an 8-row hash-chained ledger with confidence 0.90 on the completions, TOB_OMLX_URL dead port): `tob agent status` shows BONSAI Lv 2 · 85/174 xp (the flint-scores.jsonl rows pay bonsai through the shipped `[names]` alias), GLM53 Lv 3 · 200/276 xp, GROK Lv 1 · 40/83 xp, QWEN4 Lv 1 · 80/83 xp; the per-seat panel renders the four source bars each naming its provenance (requests honestly degraded to "oMLX usage unavailable — requests unknown, 0 paid"); `--json` carries `xpSources` per character.
