---
change: character-swift-split-by-responsibility-core-types-stay-in-character-swift-scorecard-math-compute-into
module: core
---

# Delta — core

## Added

### REQUIREMENT REQ-core-48
Character.swift SHALL be split by responsibility into three TobKit files:
core types (error, sources, skills/stats, config, state, panel JSON, stored
block, Character) stay in Character.swift; scorecard confidence/scores/rows,
evidence, math, and computation move to CharacterScorecard.swift; profile
front matter, its parser, the party line, and panel rendering move to
CharacterProfile.swift. Every resulting file SHALL sit at or under the
800-line ceiling, the Character allowlist entry SHALL be deleted in the same
change, and all public symbols, behavior, and the CLI surface SHALL be
unchanged.

#### Acceptance Criteria

- python3 tools/lint_limits.py exits 0 with no Character.swift line and no
  removable-entry warning for Character.
- Full swift test: 484/0 or better, twice.
- tob agent status --help and the character-panel invocations byte-identical
  to the pre-split binary.

## Modified

None.

## Removed

None.
