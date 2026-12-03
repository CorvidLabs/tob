# Delta — package

Release 0.4.1: REQ-package-5's version pins agree with the shipped version
0.4.1. Text-only; the canonical text now reads 0.4.1.

## Modified

### REQUIREMENT REQ-package-5

The `tob` executable SHALL report version `0.4.1` (set in the command
configuration), and the TobKit library's internal version SHALL be `0.4.1`.

Acceptance Criteria:
- `tob --version` prints `0.4.1`.
- `tob env` prints `TobKit v0.4.1`.
- The specs/package testing checklist expects `0.4.1`.
