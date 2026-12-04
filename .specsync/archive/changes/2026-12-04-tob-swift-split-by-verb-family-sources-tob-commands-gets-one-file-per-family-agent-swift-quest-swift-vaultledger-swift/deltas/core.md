---
change: tob-swift-split-by-verb-family-sources-tob-commands-gets-one-file-per-family-agent-swift-quest-swift-vaultledger-swift
module: core
---

# Delta — core

## Added

### REQUIREMENT REQ-core-46
Tob.swift SHALL stay under the 800-line ceiling with its verb families split
into Sources/tob/Commands/ — one file per family (Agent, AgentStatus, Quest,
VaultLedger, ImageVoice, Omlx, Harness, Dashboard, Show) — as pure code motion. The CLI surface
SHALL be unchanged: every verb, flag and help text identical to the pre-split
binary. No logic SHALL move or change beyond widening file-private helpers to
internal where a moved struct needs them, and the tools/lint_limits.py
allowlist entry for Tob.swift SHALL be deleted in the same change.

#### Acceptance Criteria

- python3 tools/lint_limits.py exits 0 with no Tob.swift line and no
  removable-entry warning for Tob.swift.
- Every file under Sources/tob/ (root and Commands/) is at or under 800 lines.
- The delta's design amendment (AgentStatus and Show as their own files,
  QuestAwardRecorder in Quest) is recorded in the change's design.md.
- Full swift test: 484/0 or better, with no test file edited except imports.
- tob --help and every subcommand's --help byte-identical to the pre-split
  binary.

## Modified

None.

## Removed

None.
