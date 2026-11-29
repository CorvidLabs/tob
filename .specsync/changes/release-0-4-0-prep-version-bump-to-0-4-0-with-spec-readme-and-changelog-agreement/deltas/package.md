---
change: release-0-4-0-prep-version-bump-to-0-4-0-with-spec-readme-and-changelog-agreement
module: package
---

# Deltas — package

## Modified

### REQUIREMENT REQ-package-5

Version literal updated from `0.3.1` to `0.4.0`: the `tob` executable reports
`0.4.0` (from the shared `TobKit.version` constant) and `tob env` prints
`TobKit v0.4.0`. No second literal is introduced; the equality pin is the
renamed version-free test.

Acceptance Criteria:
- `tob --version` prints `0.4.0`.
- `tob env` prints `TobKit v0.4.0`.
