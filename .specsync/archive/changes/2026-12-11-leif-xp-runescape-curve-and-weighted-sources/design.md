---
change: leif-xp-runescape-curve-and-weighted-sources
artifact: design
---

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
