---
change: leif-xp-runescape-curve-and-weighted-sources
artifact: plan
---

# Plan

## Approach

Leif's XP change (his words, 2026-12-10, quoted verbatim in change.md): XP becomes a mixture of requests, tokens per second, confidence of the change, and using Tob itself, with operator-tweakable weights; the level curve becomes classic big-curve with a cap at 99; XP stays display-only.

1. `Sources/TobKit/XpSources.swift` (new): `XpSourcesConfig` — `~/.config/tob/xp.toml` (`TOB_CONFIG_HOME` honored via the seats config home), missing file → shipped defaults, unknown `[sources.<name>]` table → plain error naming the name. Tables: `sources/requests` (xp_per 1, daily_cap 200), `sources/tokens_per_second` (xp_per_10 1, cap_per_turn 20), `sources/confidence` (floor 0.25, full_at 0.90), `sources/tob_use` (xp_per_command 2, daily_cap 40), `names` (alias → seat map, arbitrary keys). `resolveName(_:)` applies the map; an empty map is today's names.
2. `Character.swift`: `CharacterConfig` accepts `curve: sqrt` and `curve: classic`; the default becomes `classic`; `base` stays a positive integer (drives sqrt). `CharacterMath` gains the classic threshold function (`floor(sum floor(n + 300*2^(n/7))/4)`, cap 99) and curve-aware `level`/`xpNext`; the existing sqrt signatures stay.
3. `EvidenceLedger.swift`: `EvidenceLedgerEvent` gains an optional `confidence: Double?` (lenient decode, `encodeIfPresent` so legacy rows and the hash-as-written shape are unchanged); `awardValue(forEvent:config:xp:)` scales witnessed change awards (completion, review_verdict) by `clamp(floor + (1−floor)·min(c/full_at, 1))`; an event without a recorded confidence keeps the full award (history is never repriced); a bare done pays 0 regardless. The usage award (`xp_per_command`) and daily cap (`daily_cap`) come from xp.toml through the callers.
4. `AgentStatus.swift`: applies the name map when reading default scorecards (`<alias>-scores.jsonl` attributes to its target seat) and when matching ledger actors; computes the two runtime sources per character — requests from the oMLX usage report (today) mapped through unique roster model ids (a model total shared by several seats pays none), tokens-per-second from the unified party table's own-session rates (a borrowed rate pays nothing, a null rate pays nothing) — and passes a `CharacterRuntimeSources` value into `CharacterCompute.state` so the total XP and level include them.
5. Panel: the roster line and `--json` gain the four source bars (requests, tokens_per_second, confidence, tob_use), each naming where its number came from; XP into the next classic-curve threshold stays the `xp/next` shape.
6. Tests: classic-curve thresholds pinned; shared model total pays no seat; borrowed tok/s pays nothing; confidence 0 pays 0 and confidence at full_at pays the full award; flint extract still computes level 0 and 85 XP at curve sqrt; xp.toml load/defaults/unknown-source/name-map pins.

## Out of scope

- The queue and daemon drain (FR-3/FR-4, control-plane slice 2).
- Rewriting any history file: `docs/evidence/*.jsonl` and the ledger are read through the name map, never edited.
- Automatic confidence signal detection (tests green / review / on main): slice 1 records confidence when an event is appended; deriving it from CI/review evidence is later work.
- Level-gated command behavior: XP stays display-only; no command reads a level to decide anything.

## Steps

1. Write deltas/core.md (full new text of REQ-core-26, REQ-core-38, REQ-core-41); apply the same text to specs/core/requirements.md.
2. XpSourcesConfig + tests.
3. Curve (CharacterConfig, CharacterMath) + tests.
4. Ledger confidence field + scaled awards + usage config plumbing + tests.
5. AgentStatus name map, runtime sources, source bars, panel/JSON + tests.
6. Full `swift test` + `python3 tools/lint_limits.py`; fix until green.
7. `tob agent status` on a temp home with a real ledger shape showing the four seats; live-verify the panel wording.
8. Commit, open PR (do not merge; Leif's gates are day-gated separately).

## Risks

- Adding `confidence` to the ledger event shape touches the hash chain: mitigated by `encodeIfPresent` (nil rows serialize byte-identical to today) and a pin that a legacy row's line/hash is unchanged.
- The usage award/cap moving to config changes historical read-time values only when the operator edits xp.toml; defaults keep today's numbers (2 / 40-cap... default cap becomes 40 — rows past 20 paid in old histories read as paid again; acceptable: read-time config, display-only).
- oMLX usage fetch in a read-only panel: degrade honestly (source line says unreachable), never fail the panel.

## Constraints consulted

- TOB-9 (real-behavior tests), TOB-10 (usage XP gate unchanged), REQ-core-38 (XP display-only; cast never reads character state), REQ-core-41 (parse-derived work items, dedup, honest capped rows), REQ-core-62 (independent per-source degradation — the panel sources follow the same shape), the vault lesson that review-report examples are guesses until pinned against the implementation.
