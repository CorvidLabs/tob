# Lesson bundle: leif-xp-runescape-curve-and-weighted-sources

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Leif-xp-runescape-curve-and-weighted-sources
- **Kind**: Feature
- **Specs**: core
- **Paths**: specs/core/requirements.md, Sources/TobKit/Character.swift, Sources/TobKit/CharacterScorecard.swift, Sources/TobKit/CharacterProfile.swift, Sources/TobKit/EvidenceLedger.swift, Sources/TobKit/EvidenceLedgerUsage.swift, Sources/TobKit/XpSources.swift, Sources/tob/Commands/AgentStatus.swift, Sources/tob/Tob.swift, README.md, Tests/TobKitTests/UsageXPTests.swift, Tests/TobKitTests/CharacterTests.swift, Tests/TobKitTests/EvidenceLedgerTests.swift, Tests/TobKitTests/WordingDriftTests.swift, Tests/TobKitTests/XpSourcesTests.swift
- **Acceptance**: REQ-core-26 accepts curve sqrt and classic (classic is the default); the classic-curve thresholds are pinned (L1=0, L2=83, L3=174, L10=1154, L50=101333, L92=6517253, L99=13034431, cap 99); four weighted sources from ~/.config/tob/xp.toml with shipped defaults (requests, tokens_per_second, confidence, tob_use) plus a name map; a shared model total pays no seat; a borrowed tok/s pays nothing; confidence 0 pays 0 and confidence at full_at pays the full award; the panel shows level, XP into the next threshold and four source bars, still naming each number's source; XP display-only; the flint extract still computes level 0 and 85 XP at curve sqrt

## Evidence

- Verification commit: `f9018ec135349c76c6bf28d961f351bba0337cb9`
- Base commit: `033b6416bbe9788a8aa9e26746ae090d6a5e572e`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

Leif asked (Cursor chat, 2026-12-10, quoted verbatim): "I want the XP to be a mixture of requests, tokens per second, and confidence of the change, and also using Tob itself. I want to be able to add and tweak all of that. The XP is a little too strict. Make the levels like RuneScape levels, with a big curve. The agents that are working hard should level up."

Constraints a session picking this up needs:
- XP stays display-only (REQ-core-38); a level never changes what a command does; casting never reads character state.
- The usage-XP gate (TOB-10, REQ-core-41) is unchanged: `--as`/`TOB_AS`, parse-derived work items, dedup, honest capped rows. Only the award size and daily cap move to config.
- Award sizes for completion/review stay binary defaults; the confidence multiplier scales them (full confidence = today's 40/15).
- History is never repriced: an event without a recorded confidence keeps the full award; the flint extract keeps level 0 / 85 XP at `curve: sqrt`.
- `docs/evidence/*.jsonl` and the ledger are read through the `[names]` map, never rewritten.
- The v0.6.0 seats file is `tob.toml`; the xp weights file is a separate `xp.toml` in the same config home.

Ruled out: putting the weights in `tob.toml` (mixes roster with economy), deriving confidence automatically from CI/review in this slice (the ledger cannot see tests-green/on-main yet — recorded confidence comes from the appender), and repricing legacy ledger rows.

## Known blemishes in this change's records (documented, not fixable in place)

- **L5 (round-2 review): the send-back reason is the literal string "placeholder".** The
  approvals ledger is append-only, so the record cannot be rewritten. The send-back
  (2026-12-10 ~19:38 MST) was actually made for the round-1 review findings B1 (approval
  record cited a task brief, not Leif's own chat), B2 (alias scorecard rows dropped), B3
  (records drifted from the approved delta) and L1-L5 of that round. Any reader of
  `approvals.json` should read this section as the real reason.
- **L6 (round-2 review): the change id keeps the word "runescape"** (`leif-xp-runescape-curve-and-weighted-sources`,
  state id/slug/title). Change ids are immutable paths in SpecSync — renaming would break
  the ledger and the archive. The CONTRACT wording is `classic` everywhere (the delta, the
  living requirements, the code); Leif's rename instruction (his message 8447 in session
  01a250fe, 2026-12-11T01:18:41Z) is reflected in the contract, not the id.

- **glm53-reviewer finding 5 (info): the usage daily cap rules the appends per RAW actor
  name** (`recordUsageOnce` dedups/caps on the claim actor), while the panel's tob-use bar
  counts per RESOLVED seat — a character paying through both a legacy alias and its real
  seat could show n/cap-today above the cap in the bar. The ledger's appends stay honestly
  capped per raw name; the bar's row count is a view. Contrived; left as-is for this change.

## From the change's design.md

# Design

## Curve (REQ-core-26)

`CharacterConfig` validates `curve` against `["sqrt", "classic"]`; `CharacterConfig.default.curve` becomes `"classic"`. `CharacterMath` gains:

- `classicXP(forLevel:)` — the classic cumulative threshold `floor(sum_{n=1}^{L-1} floor(n + 300 * 2^(n/7)) / 4)`, computed by direct summation per call (cheap: L ≤ 99), level 1 → 0.
- `level(forXp:curve:base:)` / `xpNext(forLevel:curve:base:)` — curve dispatch; the existing `level(forXp:base:)` / `xpNext(forLevel:base:)` keep sqrt semantics (old pins unchanged).

On `classic`, level = the highest L ≤ 99 with `classicXP(L) <= xp` (so xp 0 → level 1), xpNext = `classicXP(L+1)` (at cap: 13,034,431).

## xp.toml (REQ-core-38)

`Sources/TobKit/XpSources.swift`: `XpSourcesConfig` with four source structs + `names: [String: String]`. Path: `SeatsConfig.configHome(in: env)/xp.toml`. Missing file → `.default`. Parse with the same TOML-subset style as SeatsConfig (dotted tables → `sources/requests`, …, `names`). Unknown `[sources.<x>]` table → plain `XpSourcesError.unknownSource`. Unknown keys inside a known table → plain error naming the key. Values: ints parsed as Int; confidence floor/full_at parsed as Double and validated (0 ≤ floor ≤ full_at ≤ 1). `resolveName(_:)`: `names[lowercased] ?? input`.

## Ledger confidence (REQ-core-38)

`EvidenceLedgerEvent.confidence: Double?` — custom `encodeIfPresent` (nil rows serialize byte-identical → hash-as-written unchanged), lenient decode (`decodeIfPresent ?? nil`). `awardValue(forEvent:config:xp:)` scales witnessed `completion`/`review_verdict` events with a recorded confidence; `EvidenceAwards.awards(forEvents:config:xp:)` threads it. `append` gains a `confidence:` parameter (default nil); `tob ledger record --confidence <0..1>` exposes it (validated 0–1, plain error otherwise).

## Usage config (REQ-core-41)

`EvidenceLedger.usageAward`/`usageDailyCap` stay as the binary defaults; `recordUsageOnce` gains `award: Int = EvidenceLedger.usageAward, dailyCap: Int = EvidenceLedger.usageDailyCap`. `Tob.payUsageXP` loads `XpSourcesConfig` (a malformed file refuses the XP honestly on stderr — the command still runs) and passes `tobUse.xpPerCommand` / `tobUse.dailyCap`.

## Panel sources (REQ-core-38)

`AgentStatus.render` (roster and panel modes):
1. Name map: default scorecard paths additionally include `<alias>-scores.jsonl` for each alias whose target is a roster seat (group's characterId = the target); ledger actor matching goes through `resolveName`; the provenance line's off-roster count uses mapped actors.
2. Requests: fetch oMLX usage (range `today`); map each usage model's `model_id` through the team roster's member model ids — a model id owned by exactly one roster member pays that member's seat; shared by 2+ pays none. XP = `min(requests, daily_cap) * xp_per`. oMLX down → the requests bar says so honestly, pays 0.
3. Tokens-per-second: from the unified party table (already fetched in roster mode; fetched for panel mode too) — seats whose resolved name matches the character and whose `tokPerSecond` is non-nil pay `min(floor(tps/10) * xp_per_10, cap_per_turn)`.
4. tob_use: the character's witnessed usage rows for today (ledger), valued/capped per config — the bar shows today's xp and `n/cap`.
5. Confidence: the multiplier(s) applied to the character's witnessed change awards with recorded confidence — shown as `×m` with the ledger citation.

`CharacterCompute.state` gains `runtime: CharacterRuntimeSources?` (requests XP + tps XP + the bars) added to evidence XP before level computation. `CharacterState` carries `xpSources: [XpSourceBar]` (name, xp, detail); the renderer prints the four bars after the stats line; `--json` gains `xp_sources` (additive).

## From the change's testing.md

# Testing

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-26 | `XpSourcesTests.testClassicCurveThresholdsArePinned` (L1 0, L2 83, L3 174, L10 1154, L50 101333, L92 6517253, L99 13034431, cap 99); `testLevelCurveBoundariesDefaultBase` (sqrt boundaries unchanged); `testFlintExtractStillComputesLevel0And85XpAtCurveSqrt`; config validation `testCharacterConfigValidationIsPlainAndNamesTheValue` (classic accepted, linear refused) |
| REQ-core-38 | `XpSourcesTests` (defaults without a file, every table honored, unknown source name refuses plain, name map resolves); `testSharedModelTotalPaysNoSeat`; `testOwnedModelWithNoUsageStillGetsAnHonestZero`; `testDuplicateRosterKeysResolvingToOneSeatAreOneOwner`; `testOwnedModelRequestsSurviveASharedModelMark`; `testRuntimeSourcesPayOwnRatesOnly` (borrowed rate and nil rate pay nothing); `testConfidenceZeroOnAWitnessedRealAttemptPaysTheFloor` (a real attempt pays the floor), `testBareDonePaysZeroRegardlessOfConfidence` (a bare unwitnessed done pays 0 regardless), `testConfidenceAtFullAtPaysTheFullAward`, `testEventWithoutConfidenceKeepsTheFullAward` (history never repriced; legacy line/hash unchanged); `testLiveSeatIsNeverStolenByTheNameMap` (a live seat's own scorecard and ledger rows pay itself, evidence awards AND the confidence/tob-use bars agree); `testAliasFileRowsSurviveAlongsideTheSeatOwnFile`; `testTobUseBarDeduplicatesByWorkItemForLife` |
| REQ-core-41 | Usage award/cap from config: `testUsageAwardAndCapComeFromXpToml` (defaults 2/40, configured values honored, capped rows honest 0-XP); existing parse-derived work-item, dedup and flag-position pins unchanged and green |

Final run (2026-12-11): full `swift test` = **714 tests, 1 skipped, 0 failures** (baseline 692 + 22 new XpSourcesTests); `python3 tools/lint_limits.py` clean (800 lines/file, complexity 15).

Live render on a temp home (HOME + TOB_CONFIG_HOME temp, four-seat tob.toml, an 8-row hash-chained ledger with confidence 0.90 on the completions, TOB_OMLX_URL dead port): `tob agent status` shows BONSAI Lv 2 · 85/174 xp (the flint-scores.jsonl rows pay bonsai through the shipped `[names]` alias), GLM53 Lv 3 · 200/276 xp, GROK Lv 1 · 40/83 xp, QWEN4 Lv 1 · 80/83 xp; the per-seat panel renders the four source bars each naming its provenance (requests honestly degraded to "oMLX usage unavailable — requests unknown, 0 paid"); `--json` carries `xpSources` per character.

## Where these lessons go

- `specs/core/context.md`
