# Delta — core

`tob notes` is retired into `tob vault` (Leif's recorded decision, 2026-11-21:
"Retire it into tob vault (Recommended)", recorded on session ship-010). The command,
its help text and its tests are removed; vault access is `tob vault` (vault module).

## MODIFIED

### REQUIREMENT REQ-core-1

`tob` SHALL be a Swift 6 executable named `tob`, version `0.1.0`, whose subcommands are
exactly: `env`, `projects`, `status`, `doctor`, `vault`, `state`, `log`, `context`,
`guide`, `image`, `voice`, `hc`, `omlx`, `dashboard`. Satisfies TOB-1 (readable help) and
TOB-7 (Swift first).

Acceptance Criteria:
- `tob --version` prints `0.1.0` (set in `CommandConfiguration`, `Sources/tob/main.swift`).
- `tob --help` prints the abstract and one line per subcommand, each with its own `--help`.
- The top-level discussion states that `tob hc` forwards to Herdr Core and that
  `chough`, `specsync`, and `hi` are not forwarded.

### REQUIREMENT REQ-core-2

`tob env` SHALL print the machine's local tooling environment: the `TobKit` name and
version (`TobKit 0.2.0`), the one-line environment summary (macOS version + hostname),
the workspace path (`~/Development/_tob`), the vault root (`~/Vault`, the `tob vault`
root, `TOB_VAULT` override), the paths of
the `chough`, `specsync`, and `hc` binaries, and the model-orchestra summary.

Acceptance Criteria:
- Output starts with `🍎 TobKit v0.2.0` followed by the environment summary.
- It prints the fixed canonical paths from `TobKit` (see REQ-core-10) and the orchestra
  block describing the three-model team (GLM-5.3-Flash, Qwen3.8 27B, Flint) on
  oMLX at `http://127.0.0.1:8000/v1`, including the retired-models note.
- It makes no network calls. Satisfies TOB-1, TOB-5.

## REMOVED

### REQUIREMENT REQ-core-8

`tob notes` is retired into `tob vault` (Leif's recorded decision, 2026-11-21:
"Retire it into tob vault (Recommended)"). The `notes` subcommand, its help text and
its tests are removed; vault access is `tob vault` (vault module). See the vault
delta's ADDED requirements for the replacement behaviour.

## Modified

### REQUIREMENT REQ-core-7

`tob context` SHALL maintain TOB's durable cross-project memory as per-domain markdown
files under `<workspace>/.tob/context/<domain>.md` (default domain `general`), and a
cross-project briefing:

- `tob context` (or `tob context show`) prints, in order: the chough status of the chough
  project (via the REQ-core-6 renderer), `specsync check` per spec project (the four roots
  from REQ-core-4, each marked `✓`/`✗` with one summary line), the five most recent
  agent-vault notes (from the `tob vault` root's `agents/` tree, via the vault module),
  and the memory contents of every existing domain
  (or one domain with `-d/--domain <name>`), plus the legacy flat
  `<workspace>/.tob/context.md` file when present and no domain is selected.
- `tob context remember <text>… [-d <domain>]` appends an entry
  `### <yyyy-MM-dd HH:mm:ss>\n<joined text>\n` to the domain file, creating the
  `.tob/context/` directory and file as needed, and prints `remembered: <stamp> — <text>  [domain: <d>]`.
- `tob context recall [-d <domain>]` prints the domain file's contents, or a hint naming
  `tob context remember` when the domain has no file yet.
- `tob context list-domains` lists existing domain names (sorted) with a `•` marker, or a
  creation hint when none exist.

The `tob context search <query>` full-text vault search is removed: the personal vault
it searched becomes `people/leif` under the one-vault design, which agents must never
read (REQ-vault-5); `tob vault find` searches the agent vault instead (Leif,
2026-11-21: "Point briefing at agents/, drop search (Recommended)").

Acceptance Criteria:
- The briefing is headed `🧠 TOB context — <workspace>` and ends
  `🏁 context briefing complete`.
- `remember` followed by `recall` on the same domain round-trips the text with a dated
  `###` heading; the legacy flat file is still shown in the briefing when present.
- The briefing's vault section lists the five most recent notes from the `tob vault`
  root's `agents/` tree; a missing vault or no notes degrades gracefully.
- Satisfies TOB-1, TOB-5, TOB-9.

### REQUIREMENT REQ-core-10

`TobKit` SHALL expose the canonical paths and facts for this Mac as stable, documented
values: `homeDirectory`, `tobWorkspace` (`~/Development/_tob`), `choughProject`
(`~/Development/CorvidLabs/chough`), `vaultRoot` (`~/Vault`, resolved with
`Vault.resolveRoot`, `TOB_VAULT` override; replaces `lifeNotesVault`), `choughBinary`
(`/Users/tob/.local/bin/chough`), `specsyncBinary` (`/opt/homebrew/bin/specsync`),
`hcBinary` (`/Users/tob/.local/bin/hc`), `environmentSummary` (macOS version + hostname),
and `orchestraSummary` (the three-model team as of 2026-11-21, with seats, the 256K
context note, and the retired list: Inkling-2-Mini/Small, Ollama, Nemotron, Gemma, no
Claude template). All core commands SHALL take their paths from `TobKit`, not from
hard-coded strings in the handlers.

Acceptance Criteria:
- `tob env` and every path-bearing command agrees with these values.
- Changing a machine path means changing `TobKit` once, not each handler.