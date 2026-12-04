---
change: tob-swift-split-by-verb-family-sources-tob-commands-gets-one-file-per-family-agent-swift-quest-swift-vaultledger-swift
artifact: requirements
---

# Requirements

- REQ-core-46 (added): Tob.swift SHALL stay under the 800-line ceiling with its
  verb families split into Sources/tob/Commands/ — one file per family (Agent,
  Quest, VaultLedger, ImageVoice, Omlx, Harness, Dashboard) — as pure code
  motion; the CLI surface (every verb, flag and help text) SHALL be unchanged,
  no logic SHALL move or change, and the lint gate SHALL pass with the
  Tob.swift allowlist entry deleted.

#### Acceptance Criteria

- python3 tools/lint_limits.py exits 0 with no Tob.swift line and no
  removable-entry warning for Tob.swift.
- Every file under Sources/tob/ (root and Commands/) is at or under 800 lines.
- Full swift test: 484/0 or better, with no test file edited except imports.
- tob --help and every subcommand's --help byte-identical to the pre-split
  binary (diffed against the pre-split build).
