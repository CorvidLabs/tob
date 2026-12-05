---
id: extract-the-rune-session-engine-into-a-local-swiftpm-package-packages-runecore
state: verifying
type: refactor
base_commit: f66da3ded59a86b1011b1f70cebe0b522090085b
---

# Extract-the-rune-session-engine-into-a-local-swiftpm-package-packages-runecore

## Intent

extract-the-rune-session-engine-into-a-local-swiftpm-package-packages-runecore

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- Packages/RuneCore builds as its own SwiftPM target (swift-tools 6.0, Foundation/Darwin only, no TobKit dependency); the eight session-engine files move byte-identical; TobKit consumes the local path package and RuneHarness stays in TobKit importing RuneCore; swift test full suite 0 failures; standalone package build green; lint clean; the core spec's files list re-pointed by the delta (including dropping the stale Sources/TobKit/RuneParsers.swift entry); specsync check green.

## No-spec Rationale

Not applicable
