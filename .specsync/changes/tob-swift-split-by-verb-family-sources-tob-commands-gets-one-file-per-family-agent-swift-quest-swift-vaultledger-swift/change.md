---
id: tob-swift-split-by-verb-family-sources-tob-commands-gets-one-file-per-family-agent-swift-quest-swift-vaultledger-swift
state: verifying
type: refactor
base_commit: d063a2d0ed362413bef1122060e0e8616bec86e6
---

# Tob.swift split by verb family: Sources/tob/Commands/ gets one file per family (Agent.swift, Quest.swift, VaultLedger.swift, ImageVoice.swift, Omlx.swift, Harness.swift, Dashboard.swift), Tob.swift keeps the root command + core verbs under the 800-line ceiling; its KNOWN_BREACHES allowlist entry dies

## Intent

Tob.swift split by verb family: Sources/tob/Commands/ gets one file per family (Agent.swift, Quest.swift, VaultLedger.swift, ImageVoice.swift, Omlx.swift, Harness.swift, Dashboard.swift), Tob.swift keeps the root command + core verbs under the 800-line ceiling; its KNOWN_BREACHES allowlist entry dies

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- Tob.swift under 800 (746) with its KNOWN_BREACHES entry deleted; nine Commands/ files each under 800; lint exit 0; FULL recursive help tree byte-identical pre/post; swift test 484/0 twice; rune and herdr live legs 7/7 post-split; the qwen38-* template model-pointer swap (Leif's 2026-12-04 qwen4 order) rides this PR as its own commit.

## No-spec Rationale

Not applicable
