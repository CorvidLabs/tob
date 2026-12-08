# Delta — package

Release 0.4.1: REQ-package-5's version pins move from 0.4.0 to 0.4.1 — the
original text verbatim with only the version changed.

## Modified

### REQUIREMENT REQ-package-5

The `tob` executable SHALL report version `0.4.1` (set in the command configuration,
`Sources/tob/Tob.swift`), and the TobKit library's internal version SHALL be `0.4.1`.
The package manifest is version-agnostic: it carries no version field of its own, and
release versioning follows the CLI version.

Acceptance Criteria:
- `tob --version` prints `0.4.1`.
- `tob env` prints `TobKit v0.4.1`.

