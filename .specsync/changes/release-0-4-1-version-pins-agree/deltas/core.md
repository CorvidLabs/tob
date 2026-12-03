# Delta — core

Release 0.4.1: REQ-core-1's version pin moves from 0.4.0 to 0.4.1 — the
original text verbatim with only the version changed. REQ-core-2's output
example and the testing checklist move from the stale TobKit v0.2.0 to
v0.4.1 (astra's 0.4.1 fast-follow).

## Modified

### REQUIREMENT REQ-core-1

`tob` SHALL be a Swift 6 executable named `tob`, version `0.4.1`, whose
subcommands are exactly: `env`, `projects`, `status`, `doctor`, `vault`,
`state`, `log`, `context`, `quest`, `guide`, `image`, `voice`, `hc`, `omlx`,
`dashboard`, `agent`. The version SHALL be held in a single shared constant —
`TobKit.version`, public static in the TobKit target — which the CLI's
`CommandConfiguration` version, the `TobKit` instance `version` property,
and every other version print (e.g. `tob env`) SHALL read; no second
literal version string SHALL live in the CLI target. Satisfies TOB-1
(readable help) and TOB-7 (Swift first).

Acceptance Criteria:
- `tob --version` prints `0.4.1`.
- `Tob.configuration.version`, `TobKit().version`, and `TobKit.version`
  are equal in a test, and the current value is pinned to `0.4.1`.
- The pinning test is named `testCLIVersionLiteralAndTobKitVersionMatchThePinnedRelease`
  (version-free so future bumps cannot leave a stale name behind).
- `tob --help` prints the abstract and one line per subcommand, each with
  its own `--help`.

