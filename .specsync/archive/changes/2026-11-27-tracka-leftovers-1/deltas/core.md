# Delta — core

tracka-leftovers-1: doctor defaults to the current directory; the bounded
scan is one shared contract (REQ-core-10), not a per-command copy.

## Modified

### REQUIREMENT REQ-core-5

`tob doctor` SHALL run `chough status` and `specsync check` for one project
root and print a combined report. The root defaults to the current working
directory; `-r/--root` overrides it. When the root does not exist the
command SHALL fail fast: exit 1 with a plain one-line message naming the
missing root, before any child process is launched. When the `chough` or
`specsync` binary cannot be launched the existing annotation
(`(chough unavailable: …)`, `(specsync unavailable: …)`) SHALL be kept, a
failure SHALL be recorded per missing binary, its `✗` line printed like any
other failure, and the command SHALL exit 1. When the root exists and both
binaries launch, the report completes as before: `specsync check` stdout is
printed verbatim (its stderr goes to the terminal's stderr), the command
exits 0 when both children succeed — printing `═══ doctor complete ═══` —
and exits 1 when a child reports failure. Satisfies TOB-1, TOB-2 and TOB-6.

Acceptance Criteria:
- `tob doctor` with no `-r` targets the current working directory.
- Header `═══ Tob doctor — <root name> ═══`, then `— chough status —` and
  `— specsync check —` sections.
- Missing root: exit 1, one plain line naming the root, no child launched.
- Unavailable binary: the existing annotation plus a `✗` failure line, exit
  1, and no `═══ doctor complete ═══`.
- Success: exit 0 and `═══ doctor complete ═══`; child-reported failure:
  exit 1 (both pinned by tests).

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
resolution order can express it. The bounded project-marker scan (depth cap
4 below the root, entry cap 2000, truncation line on stderr) is ONE contract
shared by every command that discovers projects: `tob projects` and `tob
status` both use it, and no command ships a second, unbounded copy of the
scan.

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
