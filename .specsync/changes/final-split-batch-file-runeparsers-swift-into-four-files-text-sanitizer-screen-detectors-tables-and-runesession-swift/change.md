---
id: final-split-batch-file-runeparsers-swift-into-four-files-text-sanitizer-screen-detectors-tables-and-runesession-swift
state: verifying
type: refactor
base_commit: 52e0bbd8f1b3e15edd2f645868bc3d467c3671b1
---

# Final split-batch file: RuneParsers.swift into four files (text sanitizer, screen, detectors, tables) and RuneSession.swift into session + pending-send; every file under 800; the last two allowlist entries die and the allowlist becomes empty

## Intent

final split-batch file: RuneParsers.swift into four files (text sanitizer, screen, detectors, tables) and RuneSession.swift into session + pending-send; every file under 800; the last two allowlist entries die and the allowlist becomes empty

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- lint exit 0 with an EMPTY KNOWN_BREACHES (no breach lines, no removable warnings); five new files all under 800; swift test 484/0 or better twice; rune and herdr live legs green; no behavior change.

## No-spec Rationale

Not applicable
