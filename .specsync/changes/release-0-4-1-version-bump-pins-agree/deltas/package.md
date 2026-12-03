# Delta — package

Release 0.4.1: REQ-package-5's version pins (requirements + testing
checklist) move from 0.4.0 to 0.4.1. Text-only.

## Modified

### REQUIREMENT REQ-package-5

The `tob` executable SHALL report version `0.4.1`; `tob env` SHALL print
`TobKit v0.4.1`.

Acceptance Criteria:
- `tob --version` prints `0.4.1`.
- `tob env` prints `TobKit v0.4.1`.
- The specs/package testing checklist expects `0.4.1`.
