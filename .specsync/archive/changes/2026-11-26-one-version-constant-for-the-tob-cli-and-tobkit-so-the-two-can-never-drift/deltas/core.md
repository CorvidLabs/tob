# Delta — core

QUEST q-6 subquest q-6-3. The version literal is maintained twice (CLI
`CommandConfiguration` and the `TobKit` instance property) and drifted
before (the 0.3.0 finding); one shared constant makes drift structurally
impossible.

## Modified

### REQUIREMENT REQ-core-1

`tob` SHALL be a Swift 6 executable named `tob`, version `0.3.1`, whose
subcommands are exactly: `env`, `projects`, `status`, `doctor`, `vault`,
`state`, `log`, `context`, `quest`, `guide`, `image`, `voice`, `hc`, `omlx`,
`dashboard`. The version SHALL be held in a single shared constant —
`TobKit.version`, public static in the TobKit target — which the CLI's
`CommandConfiguration` version, the `TobKit` instance `version` property,
and every other version print (e.g. `tob env`) SHALL read; no second
literal version string SHALL live in the CLI target. Satisfies TOB-1
(readable help) and TOB-7 (Swift first).

Acceptance Criteria:
- `tob --version` prints `0.3.1`.
- `Tob.configuration.version`, `TobKit().version`, and `TobKit.version`
  are equal in a test, and the current value is pinned to `0.3.1`.
- `tob --help` prints the abstract and one line per subcommand, each with
  its own `--help`.
- The top-level discussion states that `tob hc` forwards to Herdr Core and
  that `chough`, `specsync`, and `hi` are not forwarded.

## Added

(none)
