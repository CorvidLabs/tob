# Delta — core

This change amends REQ-core-1: the root command surface gains the `daemon`
subcommand (registration in `Sources/tob/Tob.swift`). The daemon reuses the
existing `Harness` trait unchanged; no other core requirement changes.

## Modified

### REQUIREMENT REQ-core-1

`tob` SHALL be a Swift 6 executable named `tob`, version `0.5.1`, whose
subcommands are exactly: `env`, `projects`, `status`, `doctor`, `vault`,
`state`, `log`, `context`, `quest`, `guide`, `image`, `voice`, `hc`, `omlx`,
`dashboard`, `agent`, `daemon`. The version SHALL be held in a single shared
constant — `TobKit.version`, public static in the TobKit target — which the
CLI's `CommandConfiguration` version, the `TobKit` instance `version`
property, and every other version print (e.g. `tob env`) SHALL read; no
second literal version string SHALL live in the CLI target. The `daemon`
subcommand carries help text in the established one-screen style (TOB-1);
existing subcommands and their behavior are unchanged. Satisfies TOB-1
(readable help) and TOB-7 (Swift first).

Acceptance Criteria:
- `tob --help` lists `daemon`; `tob daemon --help` exits 0 with usage; no
  existing subcommand's help or behavior changes.
