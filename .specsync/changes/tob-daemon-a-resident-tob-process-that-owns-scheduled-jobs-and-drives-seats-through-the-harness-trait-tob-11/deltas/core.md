# Delta — core

No behavior change to existing core requirements. This change adds the
`daemon` subcommand to the root command surface (registration in
`Sources/tob/Tob.swift`) and reuses the existing `Harness` trait unchanged.

## Modified

### REQUIREMENT REQ-core-900

The root command surface SHALL list `daemon` among tob's subcommands, with
help text in the established one-screen style (TOB-1). Existing subcommands
and their behavior are unchanged.

Acceptance Criteria:
- `tob --help` lists `daemon`; `tob daemon --help` exits 0 with usage; no
  existing subcommand's help or behavior changes.
