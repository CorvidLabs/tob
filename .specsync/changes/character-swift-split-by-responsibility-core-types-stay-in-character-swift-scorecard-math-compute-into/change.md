---
id: character-swift-split-by-responsibility-core-types-stay-in-character-swift-scorecard-math-compute-into
state: verifying
type: refactor
base_commit: c25ab9137b192ba0f22ad1558f2f47e4fb3fdd7d
---

# Character.swift split by responsibility: core types stay in Character.swift, scorecard math/compute into CharacterScorecard.swift, profile front-matter and panel rendering into CharacterProfile.swift; the Character allowlist entry dies

## Intent

Character.swift split by responsibility: core types stay in Character.swift, scorecard math/compute into CharacterScorecard.swift, profile front-matter and panel rendering into CharacterProfile.swift; the Character allowlist entry dies

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- lint exit 0 with no Character.swift line and no removable warning for Character; three files all at or under 800; swift test 484/0 or better twice; tob agent status --help byte-identical to the pre-split binary; no behavior change.

## No-spec Rationale

Not applicable
