# Delta — core

public-readiness-1: portable tool resolution and project discovery.

## Modified

### REQUIREMENT REQ-core-10

`TobKit` SHALL expose the canonical paths and facts as stable, documented,
*portable* values: `homeDirectory`, `tobWorkspace` (`TOB_WORKSPACE` override,
then `~/Development/_tob`), `choughProject` (`TOB_CHOUGH_PROJECT` override,
then `~/Development/CorvidLabs/chough`), `vaultRoot` (`~/Vault`, resolved with
`Vault.resolveRoot`, `TOB_VAULT` override), `choughBinary` (`TOB_CHOUGH`
override, then `chough` on `PATH`, then `~/.local/bin/chough`),
`specsyncBinary` (`TOB_SPECSYNC` override, then `specsync` on `PATH`, then the
Homebrew prefix `/opt/homebrew/bin`, then `~/.local/bin/specsync`),
`hcBinary` (`TOB_HC` override, then `hc` on `PATH`, then
`~/.local/bin/hc`), `environmentSummary` (macOS version + hostname), and
`orchestraSummary` (the three-model team as of 2026-11-21, with seats, the
256K context note, and the retired list: Inkling-2-Mini/Small, Ollama,
Nemotron, Gemma, no Claude template). All core commands SHALL take their
paths from `TobKit`, not from hard-coded strings in the handlers, and no
TobKit path value SHALL contain a user-specific absolute prefix when a
resolution order can express it.

Acceptance Criteria:
- `tob env` and every path-bearing command agrees with these values.
- Changing a machine path means changing `TobKit` once, not each handler.
- On a Mac without the CorvidLabs stack, `tob doctor` and path-bearing
  commands degrade with plain "(chough/specsync/hc unavailable...)"
  messages — no crash, no wrong-machine path printed as fact.
- `tob projects --root <dir>` discovers projects by bounded marker scan
  (Package.swift, .chough, .specsync, Cargo.toml) of the given root and
  prints each with kind + tags; no personal paths are hardcoded, and
  `--root` is honored (verified on a synthetic directory).
- `TOB_CHOUGH=/nonexistent/chough tob doctor` prints the resolver's
  resolved path in its unavailability message (real-path proof).
