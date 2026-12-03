# Delta — core

Release 0.4.1: the version pins in specs/core (requirements, testing) agree
with the shipped TobKit/CLI version 0.4.1. Text-only; the canonical text now
reads 0.4.1.

## Modified

### REQUIREMENT REQ-core-1

`tob` SHALL be a Swift 6 executable named `tob`, version `0.4.1`, whose
subcommands are exactly the registered surface, and the version pin in the
test SHALL equal it.

Acceptance Criteria:
- `tob --version` prints `0.4.1`.
- The CLI-version test passes with its pin and failure messages saying
  `0.4.1`.
