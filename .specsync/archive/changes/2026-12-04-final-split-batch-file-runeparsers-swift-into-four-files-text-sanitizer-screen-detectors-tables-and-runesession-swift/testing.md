---
change: final-split-batch-file-runeparsers-swift-into-four-files-text-sanitizer-screen-detectors-tables-and-runesession-swift
artifact: testing
---

# Testing

- swift build 0; swift test twice, 0 failures; lint exit 0, allowlist empty.
- Rune live leg green post-split (rune backend exercised the parsers).

## Requirement evidence

| Requirement | Evidence |
|-------------|----------|
| REQ-core-49 | RuneParsers.swift (1,178) -> RuneParsersText 134, RuneScreen 687, RuneParsersDetect 101, RuneTables 261; RuneSession.swift (868) -> RuneSession 458 + RuneSessionPending 413; both allowlist entries deleted, KNOWN_BREACHES empty, lint exit 0; swift test 484/0 twice; rune + herdr live legs green. |
