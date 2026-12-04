# Lesson bundle: character-swift-split-by-responsibility-core-types-stay-in-character-swift-scorecard-math-compute-into

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Character.swift split by responsibility: core types stay in Character.swift, scorecard math/compute into CharacterScorecard.swift, profile front-matter and panel rendering into CharacterProfile.swift; the Character allowlist entry dies
- **Kind**: Refactor
- **Specs**: core
- **Paths**: Sources/TobKit/Character.swift, Sources/TobKit/CharacterScorecard.swift, Sources/TobKit/CharacterProfile.swift, tools/lint_limits.py, docs/DEVELOPERS.md
- **Acceptance**: lint exit 0 with no Character.swift line and no removable warning for Character; three files all at or under 800; swift test 484/0 or better twice; tob agent status --help byte-identical to the pre-split binary; no behavior change.

## Evidence

- Verification commit: `842a47684fd66ad51ec60253b862ee510ae08396`
- Base commit: `c25ab9137b192ba0f22ad1558f2f47e4fb3fdd7d`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

Third file in the split batch (Tob.swift and ComfyUI.swift done). Character.swift
is 1,331 lines of clean type/section boundaries — a three-file split puts every
file well under the ceiling with no exemption needed.

## From the change's design.md

# Design

Line ranges (1-indexed, from the current file):

| New file | Content | ~Lines |
|----------|---------|--------|
| Character.swift (stays) | L1-361: CharacterError, CharacterSource, CharacterSkill, CharacterStat, CharacterConfig, CharacterState, CharacterPanelJSON(+Entry), CharacterStoredBlock, Character | ~361 |
| CharacterScorecard.swift | L362-790: CharacterMath, ScorecardConfidence, ScorecardScores, ScorecardRow, CharacterEvidence, CharacterCompute | ~429 |
| CharacterProfile.swift | L791-1331: CharacterBlock, CharacterFrontMatter(+Parser), CharacterPartyLine, CharacterPanelRenderer | ~541 |

Pure code motion; all symbols already public (same module).

## From the change's testing.md

# Testing

- swift build 0; swift test twice, 0 failures; lint exit 0.
- tob agent status --help byte-identical pre/post.

## Requirement evidence

| Requirement | Evidence |
|-------------|----------|
| REQ-core-48 | Character.swift 1,331 -> 360; CharacterScorecard.swift 431; CharacterProfile.swift 544; lint exit 0 (allowlist entry gone, no removable warning); agent status --help + --json byte-identical vs the c25ab91 worktree build; swift test 484/0 twice; rune live leg 8 PASS lines (7 steps + self-check) and herdr leg 7/7. |

## Where these lessons go

- `specs/core/context.md`
