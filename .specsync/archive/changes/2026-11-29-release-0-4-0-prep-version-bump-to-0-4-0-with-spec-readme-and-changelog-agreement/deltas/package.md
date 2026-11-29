---
change: release-0-4-0-prep-version-bump-to-0-4-0-with-spec-readme-and-changelog-agreement
module: package
---

# Deltas — package

## Modified

### REQUIREMENT REQ-package-5

The `tob` executable SHALL report version `0.4.0` (set in the command configuration,
`Sources/tob/Tob.swift`), and the TobKit library's internal version SHALL be `0.4.0`.
The package manifest is version-agnostic: it carries no version field of its own, and
release versioning follows the CLI version.

Acceptance Criteria:
- `tob --version` prints `0.4.0`.
- `tob env` prints `TobKit v0.4.0`.
