# Delta — package

Release 0.3.1 version bump (companion to the core delta): the CLI version and the TobKit
library version move together so `tob env` stops reporting a TobKit version two releases
behind the CLI (0.3.0 review finding), ordered by Leif ("yes all yes", 2026-11-23).
The legacy requirement heading `REQ-pkg-5` is renamed to `REQ-package-5` (ID only, done
directly so this Modified operation can find the block; the normative content moves
only through this delta).

## Modified

### REQUIREMENT REQ-package-5

The `tob` executable SHALL report version `0.3.1` (set in the command configuration,
`Sources/tob/Tob.swift`), and the TobKit library's internal version SHALL be `0.3.1`.
The package manifest is version-agnostic: it carries no version field of its own, and
release versioning follows the CLI version.

Acceptance Criteria:
- `tob --version` prints `0.3.1`.
- `tob env` prints `TobKit v0.3.1`.