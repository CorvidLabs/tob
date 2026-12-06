# Delta — core

This change amends REQ-core-1: the root command surface gains the `daemon`
subcommand (registration in `Sources/tob/Tob.swift`). The daemon reuses the
existing `Harness` trait unchanged; no other core requirement changes.

## Modified

### REQUIREMENT REQ-core-1

`tob` SHALL be a Swift 6 executable named `tob`, version `0.5.1`, whose
subcommands are exactly: `env`, `projects`, `status`, `doctor`, `vault`,
`state`, `log`, `context`, `quest`, `guide`, `image`, `voice`, `hc`,
`harness`, `seat`, `providers`, `omlx`, `dashboard`, `agent`, `council`,
`party`, `ledger`, `onboard`, `daemon`. The version SHALL be held in a
single shared constant — `TobKit.version`, public static in the TobKit
target — which the CLI's `CommandConfiguration` version, the `TobKit`
instance `version` property, and every other version print (e.g. `tob env`)
SHALL read; no second literal version string SHALL live in the CLI target.
The `daemon` subcommand carries help text in the established one-screen
style (TOB-1). Satisfies TOB-1 (readable help) and TOB-7 (Swift first).

Acceptance Criteria:
- `tob --version` prints `0.5.1`.
- `Tob.configuration.version`, `TobKit().version`, and `TobKit.version`
  are equal in a test, and the current value is pinned to `0.5.1`.
- The pinning test is named `testCLIVersionLiteralAndTobKitVersionMatchThePinnedRelease`
  (version-free so future bumps cannot leave a stale name behind).
- `tob --help` prints the abstract and one line per subcommand, each with
  its own `--help`.
- `tob --help` lists `daemon`; `tob daemon --help` exits 0 with usage; no
  existing subcommand's help or behavior changes.
