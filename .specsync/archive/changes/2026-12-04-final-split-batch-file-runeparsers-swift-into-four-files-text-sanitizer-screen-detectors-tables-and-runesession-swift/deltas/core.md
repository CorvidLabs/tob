---
change: final-split-batch-file-runeparsers-swift-into-four-files-text-sanitizer-screen-detectors-tables-and-runesession-swift
module: core
---

# Delta — core

## Added

### REQUIREMENT REQ-core-49
RuneParsers.swift SHALL be split by responsibility into four TobKit files —
RuneParsersText.swift (text sanitizer + ANSI scanning), RuneScreen.swift
(screen cells + renderer), RuneParsersDetect.swift (character width + prompt
detector), RuneTables.swift (table + key-value parsers) — and RuneSession.swift
SHALL split into RuneSession.swift (the session class) plus
RuneSessionPending.swift (send outcome, pending send, echo handling, prompt
scanner). Every file in the repository SHALL then sit at or under the 800-line
ceiling; the last two KNOWN_BREACHES entries SHALL be deleted in the same
change, leaving the allowlist empty; and all public symbols, behavior, and the
CLI surface SHALL be unchanged.

#### Acceptance Criteria

- python3 tools/lint_limits.py exits 0 with no KNOWN_BREACHES lines at all and
  no removable-entry warnings.
- Full swift test: 484/0 or better, twice.
- No behavior change; rune live legs stay green.

## Modified

None.

## Removed

None.
