---
change: character-swift-split-by-responsibility-core-types-stay-in-character-swift-scorecard-math-compute-into
artifact: design
---

# Design

Line ranges (1-indexed, from the current file):

| New file | Content | ~Lines |
|----------|---------|--------|
| Character.swift (stays) | L1-361: CharacterError, CharacterSource, CharacterSkill, CharacterStat, CharacterConfig, CharacterState, CharacterPanelJSON(+Entry), CharacterStoredBlock, Character | ~361 |
| CharacterScorecard.swift | L362-790: CharacterMath, ScorecardConfidence, ScorecardScores, ScorecardRow, CharacterEvidence, CharacterCompute | ~429 |
| CharacterProfile.swift | L791-1331: CharacterBlock, CharacterFrontMatter(+Parser), CharacterPartyLine, CharacterPanelRenderer | ~541 |

Pure code motion; all symbols already public (same module).
