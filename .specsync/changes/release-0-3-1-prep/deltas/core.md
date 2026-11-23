# Delta — core

Release 0.3.1 version bump, ordered by Leif ("yes all yes", 2026-11-23) together with the
q-5 ownership dedupe and the removal of the `tob image` default subcommand (image delta).
The version literal lives in `Sources/tob/Tob.swift` (`CommandConfiguration`) and the
TobKit library version in `Sources/TobKit/TobKit.swift`; the specs state both, so this
delta moves the version text. The TobKit version jumping 0.2.0 → 0.3.1 also fixes the
0.3.0 review finding that `tob env` reported a TobKit version two releases behind the CLI.

## Modified

### REQUIREMENT REQ-core-1

`tob` SHALL be a Swift 6 executable named `tob`, version `0.3.1`, whose subcommands are
exactly: `env`, `projects`, `status`, `doctor`, `vault`, `state`, `log`, `context`,
`quest`, `guide`, `image`, `voice`, `hc`, `omlx`, `dashboard`. Satisfies TOB-1 (readable help) and
TOB-7 (Swift first).

Acceptance Criteria:
- `tob --version` prints `0.3.1` (set in `CommandConfiguration`, `Sources/tob/Tob.swift`).
- `tob --help` prints the abstract and one line per subcommand, each with its own `--help`.
- The top-level discussion states that `tob hc` forwards to Herdr Core and that
  `chough`, `specsync`, and `hi` are not forwarded.