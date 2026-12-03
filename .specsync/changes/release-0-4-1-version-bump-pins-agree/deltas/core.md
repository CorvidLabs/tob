# Delta — core

Release 0.4.1: the version pins in specs/core (requirements, testing) move
from 0.4.0 to 0.4.1 to agree with the shipped TobKit/CLI version. Text-only.

## Modified

### REQUIREMENT REQ-core-1

`tob` SHALL be a Swift 6 executable named `tob`, version `0.4.1` (was
`0.4.0`), and the version pin in the test SHALL equal it.

Acceptance Criteria:
- `tob --version` prints `0.4.1`.
- The CLI-version test passes with its pin and failure messages saying
  `0.4.1`.
