---
change: character-swift-split-by-responsibility-core-types-stay-in-character-swift-scorecard-math-compute-into
artifact: testing
---

# Testing

- swift build 0; swift test twice, 0 failures; lint exit 0.
- tob agent status --help byte-identical pre/post.

## Requirement evidence

| Requirement | Evidence |
|-------------|----------|
| REQ-core-48 | Character.swift 1,331 -> 360; CharacterScorecard.swift 431; CharacterProfile.swift 544; lint exit 0 (allowlist entry gone, no removable warning); agent status --help + --json byte-identical vs the c25ab91 worktree build; swift test 484/0 twice; rune live leg 8 PASS lines (7 steps + self-check) and herdr leg 7/7. |
