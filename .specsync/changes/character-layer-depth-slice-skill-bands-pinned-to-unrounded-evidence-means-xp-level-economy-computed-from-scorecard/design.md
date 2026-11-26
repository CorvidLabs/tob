# Design (depth on the merged v0)

Build on `Sources/TobKit/Character.swift` as merged in base (`5d84dc9`).
No renderer rework beyond the two sheet changes (per-stat provenance
lines; dynamic `tests` stat). CLI: one new option in the `agent`
subcommand handler.

## 1. `CharacterConfig` (new, TobKit)

```swift
public struct CharacterConfig: Sendable, Equatable, Codable {
    public let curve: String        // "sqrt" (1.0; anything else → badConfig)
    public let base: Int            // > 0; default 100
    public let completionAward: Int // default 40, ≥ 0
    public let reviewVerdictAward: Int // default 15, ≥ 0
    public let completionMinChough: Int // default 50, 0...100
    public static let `default` = CharacterConfig(
        curve: "sqrt", base: 100,
        completionAward: 40, reviewVerdictAward: 15,
        completionMinChough: 50)
    public init(...) // validating init; `characterConfig(curve:base:...)`
}
```

- Validation (plain `CharacterError.badConfig` with the bad value's name,
  no silent fallback): `curve != "sqrt"`; `base <= 0`; any award `< 0`;
  `completionMinChough` outside 0...100.
- `CharacterMath.level(forXp:base:)` / `xpNext(forLevel:base:)` added;
  the existing `level(forXp:)` delegates with base 100 (v0 callers keep
  compiling).

## 2. Compute (modified `CharacterCompute.state`)

```swift
public static func state(
    character: Character, rows: [ScorecardRow],
    source: CharacterSource,
    config: CharacterConfig = .default,
    now: Date = Date()
) -> CharacterState
```

- Awards: worker row, `chough != nil && chough >= config.completionMinChough`,
  deduplicated per `task` (v0 rule) → `+config.completionAward`;
  `role == "reviewer"` → `+config.reviewVerdictAward` (v0 semantics, values
  from config).
- `level`/`xpToNext` via `CharacterMath` with `config.base`.
- `test_pass_rate` stat: rows with non-nil `test_pass_rate` → mean/100
  (two decimals), provenance = those rows' citations; otherwise nil with
  `[]` (v0 committed-extract behavior preserved).
- Cap: `capped: rowCount > 0 && rowCount < 3` for **all** skills
  (v0 sets `false` for process/testing, deviating from the universal cap
  the v0 requirement already states; align the code, test it).
- Provenance: every stat gets row-level citations
  `scorecard:<file>:<row>:<ts>` (1-based row, row's own `ts` string,
  `<file>` = the loaded path): `review_accuracy` ← reviewer rows;
  `test_pass_rate` ← rows carrying the field; `gate_discipline`/
  `throughput_tok_s` ← `[]` (null, no cited record yet);
  `tasksCompletedProvenance` (new field on `CharacterState`, lenient
  decode default `[]`) ← completion rows.
- Old call sites keep compiling (default parameters).

## 3. Front matter (new — v0 has none)

`Character.seated` is a hard-coded static and v0 parses no profile or
front matter at all. New in TobKit:

```swift
public struct CharacterFrontMatter: Sendable, Equatable {
    public let handWritten: [CharacterFrontMatterEntry] // opaque, preserved
    public let config: CharacterConfig?
    public let character: CharacterBlock?
}
public enum CharacterFrontMatterParser {
    public static func parse(_ text: String) throws -> CharacterFrontMatter
    public static func emit(_ matter: CharacterFrontMatter) -> String
}
```

- `character_config:` block (design §11.1 shape — `level_curve:` `curve`/
  `base`, nested `xp_awards:` `completion`/`review_verdict`/
  `completion_min_chough`) maps to the flat `CharacterConfig`; absent
  keys take defaults; a present block validates (`curve: sqrt` only,
  `base > 0`, awards ≥ 0, `completion_min_chough` 0...100) — a bad value
  is a plain error naming the key and value.
- `character:` block: **exactly the design §3 shape** — `computed`,
  `level`, `xp`, `xp_next`, `skills` (five, `capped`/`n` when capped),
  `stats` (five: `review_accuracy`, `test_pass_rate`, `gate_discipline`,
  `throughput_tok_s`, `tasks_completed`), `provenance` (five keys,
  citation lists; empty list → `[]`).
- Unknown hand-written keys pass through opaque (byte-stable on re-emit);
  unknown keys **inside** `character:`/`character_config:` → plain error
  (structured blocks are strict). Duplicate key in a block → plain error.
- `emit` renders the canonical form (2-space indent, fixed key order
  within blocks, hand-written entries in original order; citation lists as
  inline `["a", "b"]` or `[]`).
- Round-trip contract: for every parseable text `t`,
  `emit(parse(emit(parse(t)))) == emit(parse(t))`, and canonical text
  re-emits byte-identical. (The parser is lenient about surrounding
  whitespace; the emitter is canonical — idempotency, not raw-text
  identity, is the contract.)
- The command never writes a profile: `--profile` reads; `character:`
  blocks are not written into tracked files in this slice (design §3:
  deferred).

## 4. CLI (one option) + renderer (TobKit sheet changes)

- `tob agent status [--panel NAME] [--scorecard PATH …] [--profile PATH]
  [--json] [--ascii]`.
- `--profile PATH`: read the file (missing → plain error naming the path),
  `CharacterFrontMatterParser.parse` (error → plain error), use
  `config ?? .default`; invalid config → plain error naming the bad
  value. No `--profile` → `.default` (v0 numbers unchanged). Applied in
  both the `--panel` branch and the roster branch (config affects level/
  xp for every line rendered).
- Sheet changes in `CharacterPanelRenderer.panelLines` (TobKit):
  - provenance section: one line per stat with a non-empty citation list,
    in stat order: `│          <stat_name>: <c1>, <c2>, …`; then
    `│          tasks_completed: <…>` when it has citations. Replaces the
    v0 single `provenance: <path>` line.
  - stats line: `tests <pct>%` when `test_pass_rate` has a value (the
    same whole-percent `percent` helper), else `tests n/a`.
- `CharacterPanelJSONEntry` gains `tasksCompleted: Int` and
  `tasksCompletedProvenance: [String]`; per-stat provenance lists now
  carry row-level citations. Strict decode keeps old fields.

## 5. Errors

All plain text, exit 1, name the offending value/path:
`badConfig(key: value)` for config; profile file missing/invalid. No
stack traces, no invented data.

## 6. What deliberately does not change

- Band function, skill mapping/pooling, roster/party/log semantics,
  `--scorecard` defaulting, read-only file behavior, `asciiify` glyph
  map (including `·` → `-`), the `TOB_CHARACTERS` flat-file store.
- `specs/core/core.spec.md` module listing (the file set is unchanged).
