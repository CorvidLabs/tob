---
spec: core.spec.md
---

# Core — requirements

The `tob` CLI and its TobKit foundation: command parsing, canonical paths on this Mac,
logging, and the shell-out clients that drive the local `chough`, `specsync`, and `hc`
binaries plus the agent vault and HI files. The command handlers for `env`, `projects`,
`status`, `doctor`, `vault`, `state`, `log`, `context`, `guide`, `hc`, and `voice` live in
`Sources/tob/Tob.swift`; the shared kit lives in `Sources/TobKit/`. `image`, `omlx`, and
`dashboard` are separate modules with their own contracts.

## Requirements

### REQ-core-1 — The tob command

`tob` SHALL be a Swift 6 executable named `tob`, version `0.6.0`, whose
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
- `tob --version` prints `0.6.0`.
- `Tob.configuration.version`, `TobKit().version`, and `TobKit.version`
  are equal in a test, and the current value is pinned to `0.6.0`.
- The pinning test is named `testCLIVersionLiteralAndTobKitVersionMatchThePinnedRelease`
  (version-free so future bumps cannot leave a stale name behind).
- `tob --help` prints the abstract and one line per subcommand, each with
  its own `--help`.
- `tob --help` lists `daemon`; `tob daemon --help` exits 0 with usage; no
  existing subcommand's help or behavior changes.

### REQ-core-2 — `tob env`

`tob env` SHALL print the machine's local tooling environment: the `TobKit` name and
version (`TobKit 0.6.0`), the one-line environment summary (macOS version + hostname),
the workspace path (`~/Development/_tob`), the vault root (`~/Vault`, the `tob vault`
root, `TOB_VAULT` override), the paths of
the `chough`, `specsync`, and `hc` binaries, and the model-orchestra summary.

Acceptance Criteria:
- Output starts with `🍎 TobKit v0.6.0` followed by the environment summary.
- It prints the fixed canonical paths from `TobKit` (see REQ-core-10) and the orchestra
  block describing the team the roster serves (the shipped default is
  GLM-5.3-Flash-oQ4e-mtp, Qwen4-35B-A3B-oQ6e-mtp, Ternary-Bonsai-2.5-27B-mlx-2bit on
  oMLX at `http://127.0.0.1:8000/v1` — see REQ-core-52), including the retired-models note.
- The orchestra block's model names match the loaded roster and `tob omlx status`;
  no retired model appears in the served-team lines (the retired note naming them is
  required).
- It makes no network calls. Satisfies TOB-1, TOB-5.

### REQ-core-3 — `tob projects`

`tob projects` SHALL list the known local projects found on this Mac. It checks a fixed
list of known roots (`~/Development/AppState`, `~/Development/augur`,
`~/Development/CorvidLabs/chough`, `~/Development/CorvidLabs/plugin-swift6`,
`~/Development/CorvidLabs/scribe-swift6`, `~/Development/CorvidLabs/starling`,
`~/Development/_tob`, `~/vault`); the `-r/--root` option changes the printed header
root but the checked list stays the fixed one. Each found project is printed with its name,
kind (`obsidian-vault` for `_notes`, `rust` if `Cargo.toml` exists, `swift-package` if
`Package.swift` exists, else `other`), its path, and tags for `SPM`, `chough` (`.chough/`),
and `specsync` (`.specsync/`) when present.

Acceptance criteria:
- Header line `📁 Workspace projects (root: <root>)`.
- Each project prints `• <name>  (<kind>)  [tags]` then the path on the next line.
- If nothing is found it prints `(none found)` and still exits 0. Satisfies TOB-1.

### REQ-core-4 — `tob status`

`tob status` SHALL print a workspace dashboard over a fixed list of project roots
(`~/Development/CorvidLabs/chough`, `~/Development/AppState`, `~/Development/augur`,
`~/Development/_tob`). For each root that exists it prints `chough status` (with cwd set to
the root) when the root has a `.chough` directory, and `specsync check` when it has a
`.specsync` directory; a root with neither prints `(no chough or specsync records)`.
Unreachable binaries print `(chough unavailable: …)` / `(specsync unavailable: …)` and the
report continues.

Acceptance criteria:
- Report is headed `📋 Workspace status` and ends `🏁 workspace status complete`.
- chough output goes through the shared status renderer (REQ-core-6) so a missing session
  is a muted hint, not a crash-looking error.
- The command exits 0 even when a section reports a non-zero child exit (the section is
  annotated, e.g. `(specsync exited 1)`); this is the current behaviour and conflicts with
  TOB-6 (see open questions in `testing.md`).

### REQ-core-5 — `tob doctor`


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

### REQ-core-6 — chough status rendering

The shared renderer for `chough status` results SHALL distinguish the benign
"no open session" case from real failures. When `chough status` exits with empty stdout,
a stderr containing `no open session` (case-insensitive) or any zero-exit empty stdout
prints the muted hint `(no open chough session — run `chough session new <key>` to start
one)`; any other non-zero exit prints a one-line note with the first stderr line
(`(chough status exited N: …)` or `(chough exited N: …)` next to printed output). Raw
stderr SHALL never be dumped into the report (it would race buffered stdout).

Acceptance criteria:
- No open session: one muted hint line, no stack-looking stderr.
- Real failure: one line only, with the exit code and the first stderr line.
- Used by `tob status`, `tob doctor`, and the `tob context` briefing.

### REQ-core-7 — `tob context` (durable memory and briefing)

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

Acceptance criteria:
- The briefing is headed `🧠 TOB context — <workspace>` and ends
  `🏁 context briefing complete`.
- `remember` followed by `recall` on the same domain round-trips the text with a dated
  `###` heading; the legacy flat file is still shown in the briefing when present.
- The briefing's vault section lists the five most recent notes from the `tob vault`
  root's `agents/` tree; a missing vault or no notes degrades gracefully.
- Satisfies TOB-1, TOB-5, TOB-9.

### REQ-core-9 — `tob guide`

`tob guide` SHALL print a copy-pasteable reference. With no topic it lists the four topics
(`hi`, `specsync`, `chough`, `models`). Each topic page states that the corresponding
binary is run directly — `tob` does not forward `chough`, `specsync`, or `hi` — while
`tob status` and `tob doctor` still call them when building dashboards. `tob guide models`
prints the orchestra summary from the loaded roster plus `tob hc run …` launch examples
for the seated templates (the shipped default names `glm53-orchestrator`,
`qwen4-worker`, and `bonsai-worker`), the note that Pi's subagent package is off, and a
pointer to `tob omlx status` and `docs/MODELS.md`.

Acceptance Criteria:
- `tob guide models` output includes the served models from the loaded roster and
  `http://127.0.0.1:8000/v1`.
- Every launch example names a template present in `herdr-templates/`; no retired
  template (`flint-*`, `qwen38-*`, `deepseek-*`) appears in a launch example.
- An unknown topic prints `Unknown topic: <t> (use hi | specsync | chough | models)`.
- No guide text claims that `tob` forwards chough, specsync, or hi. Satisfies TOB-1.

### REQ-core-10 — Canonical paths and environment facts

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

### REQ-core-11 — `tob hc` (Herdr Core passthrough)

`tob hc` SHALL forward every remaining argument to the `hc` binary (default
`~/.local/bin/hc`) unchanged — flags included, using `--` where needed
(`tob hc -- --help`). It SHALL print `hc`'s stdout, forward `hc`'s stderr to stderr, and
exit with `hc`'s exit code. When the `hc` binary is missing it SHALL print
`hc binary not found at <path>` with an install hint and exit 1.

Acceptance criteria:
- `tob hc ls` and bare `hc ls` produce identical stdout and the same exit code.
- A failing `hc` invocation (e.g. reading a stopped terminal) makes `tob hc` exit non-zero.
- Satisfies TOB-2 (stable, non-interactive, non-zero on failure) and TOB-6.

### REQ-core-12 — `tob voice` (local TTS)

`tob voice` SHALL provide local text-to-speech with the macOS built-in `say` as the
baseline and a Kokoro-82M shell-out for file synthesis:

- `tob voice speak <text>… [-v <voice>]` runs `/usr/bin/say` (with `-v <voice>` when
  given). A non-zero `say` exit prints `say exited with status N` but the command exits 0
  (current behaviour).
- `tob voice list-voices` runs `say -v ?` and prints the full system voice list.
- `tob voice download` prints a hint and opens System Settings → Accessibility
  (`x-apple.systempreferences:com.apple.preference.accessibility`).
- `tob voice generate <text>… [--kokoro-model <p>] [--kokoro-voice <p>] [-s <speed>]
  [--out <file>]` synthesizes to a WAV file. Defaults: model
  `<workspace>/models/voice/kokoro-v1_0.pth`, voice
  `<workspace>/models/voice/af_heart.pt`, speed `1.0`, out
  `~/Pictures/TOB/voice/out.wav`. It shells out to the Python 3.12 venv at
  `~/venvs/kokoro` running `<workspace>/tools/voice-kokoro.py`. A missing venv, script,
  model, or voice tensor prints a setup hint and exits 0 (not yet wired is a readable
  state); a non-zero Kokoro exit prints `kokoro exited with status N`; success prints
  `🔊 synthesized (kokoro): <out>`.

Acceptance criteria:
- `speak` and `list-voices` work with zero installation (only `/usr/bin/say`).
- `generate` without the venv never fails loudly; it prints the two-line setup recipe.
- All synthesis is local; no network calls. Satisfies TOB-5, TOB-7 (shell-out to the
  Python venv is the permitted ecosystem exception).

### REQ-core-13 — `tob state` and `tob log`

`tob state` SHALL print the two fixed lines confirming that the AppState dependency is
linked into TobKit. `tob log <message>… [-l <level>]` SHALL emit the message through
`TobLogger` (Scribe + swift-log, console plugin) at the requested level —
`info` (default), `warning`, `error`, or `debug` — and flush the logger before exiting.

Acceptance criteria:
- `tob log "hello"` prints a console line in the form `[INFO] hello`.
- `tob log -l bogus "x"` exits non-zero with `unknown level: bogus (use info | warning | error | debug)`.
- `tob state` output mentions AppState by name. Satisfies TOB-1, TOB-6.

### REQ-core-14 — Shell-out clients (`Shell`, `ChoughClient`, `SpecSyncClient`, `HcClient`)

`Shell` SHALL run child processes with streaming pipe reads: stdout and
stderr SHALL be consumed while the child runs, not after
`waitUntilExit()`, and each run SHALL take an explicit timeout. A child
producing 200 KB of output SHALL complete without hanging. Existing
collect-then-return call sites keep their semantics. Satisfies TOB-2.

Acceptance Criteria:
- A unit test runs a child emitting 200 KB and completes under the timeout.
- `tob hc read --lines 200` on a large transcript completes (no hang).

### REQ-core-15 — Human Intent access (`HumanIntentClient`)

`HumanIntentClient` SHALL read and write HI criterion files as plain markdown in a
project's `hi/` directory: `listCriteria()` lists the `.md` files sorted by name (empty
array when the directory is missing), `read(named:)` returns the file contents or `nil`
when missing, and `write(named:content:)` creates the directory if needed and writes
atomically. Note: no `tob` subcommand uses this client today — it is TobKit's public
library API (the `hi` binary is the real HI tool and is not forwarded by `tob`).

Acceptance criteria:
- The API is file-based: no `hi` binary is invoked by TobKit.
- Round-trip: `write` then `read` returns the same content; `read` of a missing name is
  `nil`, not a throw.

### REQ-core-18 — `tob quest`

`tob quest` SHALL store one goal per quest under `TOB_QUESTS` (default
`~/.tob/quests`). Subcommands are `new`, `side`, `sub`, `list`, `handoff`,
`loop`, `log`, `done`, `sub-done`, and `block`. Every write of a quest
record SHALL be atomic (write to a temp file, then rename over the target),
and any operation touching more than one record file SHALL hold an
exclusive lock on a lock file under `TOB_QUESTS` for the operation's
duration, so concurrent `tob quest` processes never lose a write. `sub`
SHALL work on a side quest as well as on a quest; a side quest still SHALL
NOT change any other quest. A quest or subquest SHALL carry status
`blocked` with a reason, set by `tob quest block <id> <reason>`, rendered
by `handoff`, `loop`, and `list`, and cleared by `done`/`sub-done`. `loop`
SHALL print the goal and the open subquests until the quest is done, and
SHALL NOT start an agent. A subquest records its worker as any configured
seats-config seat name (for example `qwen4`, `bonsai`) or `none` — the
same seat vocabulary the quest commands resolve against; retired seats
are never named. `new` SHALL reject an empty goal — empty or whitespace-only —
as a plain usage error with a non-zero exit and SHALL NOT create a quest
record; a non-empty goal is stored exactly as given. `loop`'s
`--max-ticks` SHALL accept 0 or more: a value of 0 runs zero ticks (no tick
line printed, exit 0, quest status unchanged), and a value below 0 SHALL be
a plain usage error. Satisfies TOB-1, TOB-2, TOB-5, and TOB-8.

Acceptance Criteria:
- Two concurrent writers to the same quest record both land; no lost update.
- The quests root holds no `.tmp-*` debris after runs; listings ignore
  dotfiles.
- `tob quest block <id> <reason>` sets status `blocked` with the reason;
  `handoff`, `loop`, and `list` show it; `done`/`sub-done` clear it;
  unknown id exits non-zero with a plain message.
- `tob quest side` creates a second record and leaves the first quest's
  goal and status unchanged.
- `tob quest sub` works on a side quest; other quests' files are
  byte-identical.
- `tob quest loop` prints `GOAL` or `SIDE` and each open subquest, and does
  not start a process.
- Records written by previous versions read unchanged (no migration).
- `tob quest new ""` (and a whitespace-only goal) exits non-zero with a
  plain message and creates no record (pinned by a test).
- `tob quest loop <id> --max-ticks 0` prints no tick line, exits 0, and
  leaves the quest's status unchanged; `--max-ticks -1` is a plain usage
  error; `--max-ticks 1` on a waiting quest prints exactly one tick line
  (pinned by tests).

## Constraints

- **Local only (TOB-5).** Every core command works on the local filesystem and local
  binaries (`chough`, `specsync`, `hc`, `say`, `/usr/bin/open`). No network I/O in this
  module.
- **Never print a secret (TOB-4).** Core commands read no API keys and print none; the
  oMLX key handling lives in the omlx module.
- **Loud failures (TOB-2, TOB-6).** Invalid arguments and unknown subcommands throw
  `ValidationError` (non-zero exit with a plain message). Passthrough commands (`tob hc`)
  propagate the child's exit code. Known gap: `tob status` and `tob doctor` exit 0 when a
  child section fails (annotated in the report) — see `testing.md` open questions.
- **Non-interactive.** No prompt of any kind; agents run these from a shell and get stable
  stdout (TOB-2).
- **Shared files.** `Sources/tob/Tob.swift` also holds the `image`, `omlx`, and
  `dashboard` command structs; this contract describes the core commands' behaviour, and
  the other modules' contracts describe theirs.

## Out of Scope

- `tob omlx status` — omlx module (`Sources/TobKit/Omlx.swift`).
- `tob dashboard` — dashboard module (`Sources/TobKit/Dashboard.swift`).
- `tob image generate` / `tob image list-models` — image module (`tools/image-gen.py` and
  the handlers in `main.swift`).
- Pi slash commands — pi module (`pi-extensions/`).
- Vault access layer rules — vault module (`Sources/TobKit/Vault.swift`); core
  commands consume it.
- Dependency pinning — package module (`Package.swift`, `Package.resolved`).
- The `chough`, `specsync`, and `hi` binaries themselves: separate tools, run directly,
  never forwarded by `tob`.

### REQ-core-23

`tob quest loop <id> --json` SHALL print one JSON object describing the quest: id,
kind (`quest` or `side`), goal, status, and the open subquests with their worker and
status fields. It SHALL NOT start an agent. An unknown id SHALL exit non-zero with a
plain message.

Acceptance Criteria:
- Output decodes with a strict JSON decoder and matches the record files.
- Plain `loop` output is unchanged.
- Unknown id exits non-zero with a plain message.

### REQ-core-24

tob SHALL define a `Harness` protocol with six operations —
`spawn(name, task, cwd, options) -> (SessionID, TurnHandle)`,
`send(session, text) -> TurnHandle`, `read(session) -> Transcript`,
`wait(turn, timeout) -> Outcome`, `ls() -> [SessionRef]`, and
`kill(session)` — and SHALL provide `HerdrHarness`, the herdr-only backend,
implemented by shelling out to `hc`. The mapping SHALL match the installed
`hc` CLI: `send` text is positional and returns `{turn, status, started,
wait}` (with `--wait` blocking for the settle outcome); `wait` has no
`--turn` option, so per-turn outcomes come from `send --wait` or from the
launch turn recorded via `hc run --json` `first_message.turn` (`sent ==
false` means a refused launch with `reason`; a plain command run yields a
`.no_turn` launch handle whose `wait` returns immediately). Outcomes SHALL
be typed (`done`, `blocked`, `error`, `message`, plus `.no_turn` and
`.unobserved`). Satisfies TOB-2 and TOB-9.

Acceptance Criteria:
- A real-path test drives a real `hc` session in an isolated workspace:
  spawn -> wait launch turn -> send -> wait -> read -> kill, asserting typed
  outcomes.
- Refused launches (`.sent == false`) surface as an error outcome carrying
  the reason.

### REQ-core-25

tob SHALL resolve seats from `~/.config/tob/tob.toml` `[seats.<name>]`
(fields: `runtime`, `model`, `provider`, `harness`). The `TOB_SEATS` file
override names the roster and SHALL reach every resolver, `tob harness run` and
`tob seat show` included. Resolution SHALL be by explicit binding only: no
environment variable other than the seats-file override, and no global pointer,
may change a resolved seat's provider or harness (TOB-5 as amended). The
providers file SHALL resolve from the config home, which follows
`TOB_CONFIG_HOME`, and never from the seats-file override. The provider
profiles the onboard run writes SHALL carry `base_url` and `api_key_ref` so the
strict registry loader accepts them. Unknown seat, harness or provider names
SHALL exit non-zero with a plain message naming the problem (TOB-2, TOB-6).
Seats reference provider profiles by name only; no key material is read in this
slice (TOB-4).

Acceptance Criteria:
- `tob seat list` prints configured seats or a plain empty-state line.
- A seat naming an unknown harness exits non-zero with a plain message.
- No environment variable other than the seats-file override changes a resolved seat's binding (test).
- A seats file outside the config home named by the override resolves a seat whose provider table lives in the config home's providers.toml; the same seat with a provider the config home does not declare refuses with a plain message (test).
- An unknown provider name in a resolved seat exits non-zero with a plain message.
- Writing the onboard templates to a temp home loads through the strict `ProviderRegistry.load` without error, and every seat of the onboard roster resolves against it.
- `tob onboard` writes a minimal providers.toml when none exists and never overwrites an existing one.

### REQ-core-26

tob SHALL compute character state purely from evidence in `Sources/TobKit/Character.swift`, recomputed on every render and never accumulated by hand (design §1, §6): a character's level SHALL come from the configured level curve — `curve` and `base` read from the profile's `character_config:` front-matter block (default `curve: classic`, `base: 100`) — and the curve SHALL accept `sqrt` and `classic` (Leif, 2026-12-10: "Make the levels like RuneScape levels, with a big curve."); any other curve is a plain validation error, and `base` SHALL be a positive integer. On the `sqrt` curve the level SHALL be `floor(sqrt(max(0, xp) / base))` and xp-to-next `base * (level + 1)^2`. On the `classic` curve (the default) the level SHALL be the highest level L ≤ 99 whose threshold `floor(sum_{n=1}^{L-1} floor(n + 300 * 2^(n/7)) / 4)` is at most the character's xp (level 1 begins at 0 xp), xp-to-next SHALL be the next level's threshold (13,034,431 at the level-99 cap), and the thresholds L1=0, L2=83, L3=174, L10=1154, L50=101333, L92=6517253, L99=13034431 SHALL be pinned by tests. XP SHALL be the evidence total (scorecard proxy rows with configurable award values, default completion 40, review-verdict 15, `completion_min_chough` 50 — a `worker` row whose `scores.chough` is non-null and at least `completion_min_chough` earns the completion award, and each `reviewer` row earns the review-verdict award — plus the ledger awards of REQ-core-38/41) plus the runtime source XP of REQ-core-38's `xp.toml` weights (requests and tokens-per-second pay through the panel; they never write the ledger); a level SHALL never change what a command does — XP stays display-only (REQ-core-38). Skills `code`, `review`, `process`, `writing`, `testing` SHALL be 0–5 from the **unrounded** windowed evidence mean over the scorecard fields (`code`; `review_accuracy`; pooled non-null `chough` + `specsync` + `gates_safety`; `writing_accuracy`; `test_pass_rate` when such rows exist), using the bands 0 = no rows, 1 = <50, 2 = 50–65, 3 = 65–75, 4 = 75–90, 5 = ≥90 — a mean of exactly 65, 75 or 90 belongs to bands 3, 4, 5, and the band SHALL be computed from the unrounded mean, never a rounded display value, and a skill with fewer than 3 scored rows SHALL cap at level 2 with a `capped, n=<rows>` annotation. Stats `review_accuracy` (mean of `review_accuracy` rows, 0–1), `test_pass_rate` (mean of `test_pass_rate` rows / 100, 0–1, when such rows exist; null otherwise), `gate_discipline` and `throughput_tok_s` (null without a cited decision/ledger record — absence of evidence is null, never an invented number, design §1), and `tasks_completed` (count of rows awarded as completions) SHALL each carry a provenance list of row-level citations — `scorecard:<file>:<row>:<ts>` (row is 1-based; `chough:<session-id>`, `review:<session-id>`, `decision:<gate-id>` once the ledger feeds them) — and an empty list SHALL mean unknown. The profile front matter SHALL support the `character_config:` block (level curve and award configuration) and the computed `character:` block (design §3 shape, citations included), both parseable and re-emittable with byte-stable idempotency (a canonical text re-emits byte-identical; `emit(parse(emit(parse(text)))) == emit(parse(text))` for every parseable text). Satisfies TOB-9.

Acceptance Criteria:
- The classic-curve thresholds are pinned: `CharacterMath` computes thresholds 0, 83, 174, 1154, 101333, 6517253 and 13034431 for levels 1, 2, 3, 10, 50, 92 and 99; xp 0 computes level 1 (next 83); xp 82 is level 1 and xp 83 is level 2 (next 174); xp at or beyond 13,034,431 caps at level 99 with xp-to-next 13,034,431; the cap never yields a level above 99.
- The real-path test on the real scorecard file (v0 criterion) still holds on the committed extract `docs/evidence/flint-scores.jsonl` at `curve: sqrt`: Flint level 0, xp 85, xp_next 100, skills 4 (code), 2 (review), 4 (process), 2 (writing, capped n=2), 0 (testing), review_accuracy 0.60, tasks_completed 1, test_pass_rate/gate_discipline/throughput null with empty provenance; on the default `classic` curve the same extract computes level 2 with xp_next 174.
- Band pinning on the unrounded mean: `band(forMean:)` returns 1/2/3/4/5 at 49.9/50.0/65.0/75.0/90.0 and 2/3/4 at 64.9/74.9/89.9; a row set whose unrounded code mean is 74.9 computes skill level 3 even though its 1-decimal display rounds to 75.0; a mean of 64.5 computes 2 (a rounded 65 would be 3); a single 95 caps at 2; the flint extract's pooled process mean (76.4 over 14 values) computes 4.
- Level-curve boundaries on the `sqrt` curve (default base 100): xp 0 → level 0 (next 100), 99 → 0 (100), 100 → 1 (400), 399 → 1 (400), 400 → 2 (900), 899 → 2 (900), 900 → 3 (1600), 10000 → 10 (12100); a negative xp (−100) clamps to level 0 with plain text, no crash; configured `base: 25` gives xp 25 → level 1 with next 100; `curve: linear` and `base: 0` are plain validation errors, not silent fallbacks; `curve: classic` is accepted.
- Award configuration drives the economy: the flint rows with `review_verdict: 30` compute xp 130 (40 + 3×30); with `completion_min_chough: 10` the chough-10 row also completes and xp is 125 (2×40 + 3×15).
- Provenance: `review_accuracy` cites exactly the three reviewer rows as `scorecard:<file>:1:2026-11-20 20:30`, `…:2:2026-11-20 21:10`, `…:7:2026-11-21 01:25`; `tasks_completed` cites exactly `scorecard:<file>:8:2026-11-21 10:05`; a synthetic store whose rows carry `test_pass_rate` computes the 0–1 mean (two decimals) and cites those rows; the committed extract still computes test_pass_rate null with `[]`; every null stat carries `[]`.
- Front matter: a profile front matter with hand-written keys (including unstructured values) plus full `character:` and `character_config:` blocks parses; re-emit is byte-stable idempotent (canonical text re-emits byte-identical); a malformed block (duplicate or typo'd key) is a plain error; stored v0 JSON blocks without the new fields still decode (lenient defaults).


### REQ-core-27

The seats config SHALL be `~/.config/tob/tob.toml` (`TOB_SEATS` override): the
change removes `seats.toml`, SeatsConfig's second parser and the duplicate seat
type; seats SHALL accept an optional `role` field; `tob seat`, `tob harness run`,
`tob agent` and `tob party` SHALL read the same seats. A leftover `seats.toml`
SHALL be refused with a plain migration hint, never silently ignored. All tob path
resolution SHALL honour `$HOME`. The empty-roster status pointer SHALL name the
seats path actually resolved — the `TOB_SEATS` override, else `tob.toml` under
the `TOB_CONFIG_HOME` config home, else the conventional default — the same
resolution the roster load itself uses, never a hardcoded default while an
override is in effect (dogfood Finding 1, 2026-12-11). The roster SHALL contain
no built-in names: `seatFillsRole`, `preferredCharacter`, `isValidWorker`, the
glyph table, the panel party line and `Character.seated` SHALL be removed; a
subquest worker SHALL be any configured seat; a role SHALL come from the config
and SHALL NOT be guessed from a name; cast SHALL respect the shape and SHALL
refuse duplicate and unknown roles.

Acceptance Criteria:

- The seats config is `~/.config/tob/tob.toml` (`TOB_SEATS` override); `seats.toml`
  is removed with SeatsConfig's second parser and the duplicate seat type; seats gain
  an optional `role` field; `tob seat`, `tob harness run`, `tob agent` and `tob party`
  read the same seats.
- A leftover `seats.toml` is refused with a plain migration hint, never silently
  ignored; all path resolution honours `$HOME` (empty-HOME run renders an empty
  roster, prints the pointer, exits 0).
- The empty-roster pointer names the seats path actually resolved: with `TOB_SEATS`
  set to an empty or missing roster file, `tob agent status` exits 0 and its message
  names the override path, not the default; `TOB_CONFIG_HOME` moves the named
  directory the same way; with no override the message names the conventional
  default as before (real-path test through the command handler).
- The roster has zero built-in names: `seatFillsRole`, `preferredCharacter`,
  `isValidWorker`, the glyph table, the panel party line and `Character.seated` are
  removed; a subquest worker is any configured seat; a role comes from the config and
  is never guessed from a name; cast respects the shape and refuses duplicate and
  unknown roles.

### REQ-core-28

`tob vault read <path>` SHALL print an agent-vault note's contents given a
vault-relative path (a leading `agents/` is accepted, as in `tob vault
new`). `TobKit.readVaultNote` SHALL return a typed result — contents,
missing, or refused — and SHALL refuse any note whose resolved path lies
outside the resolved `agents/` directory of the vault root: a `people` or
`..` component, or a symlink (or symlinked parent folder) resolving
outside. Because the check-then-open sequence is not atomic,
`TobKit.readVaultNote` SHALL re-resolve the note's path and re-check
containment in the resolved `agents/` prefix immediately before opening
the file: a symlink whose outside target materializes between the
existence check and the open is refused, not followed. On a refused path
the command SHALL exit 1 with a plain message saying the path was refused
(agent notes only) and SHALL NOT suggest creating the note; on a missing
note it SHALL exit 1 with the create-the-note next action. Reading a
regular note inside `agents/`, with or without the leading `agents/`
component, is unchanged. Satisfies TOB-2 and TOB-6, and enforces
REQ-vault-5 in code for `tob vault read`.

Acceptance Criteria:

- A note inside `agents/` (with or without the leading `agents/`
  component) prints its contents and exits 0.
- A note that is, or sits under, a symlink resolving outside the resolved
  `agents/` directory (e.g. into `people/`) exits 1, prints a refusal
  line, prints no note contents and no create-the-note suggestion.
- A missing note inside `agents/` exits 1 with the create-the-note next
  action.
- The existing read tests (present note, missing note, `people` path) pass
  against the typed result, same inputs and same behaviour.
- The re-check logic is exercised by a unit-level test directly: the
  resolve-and-contain decision returns refused for an escaping symlink
  (target present) and the resolved in-vault path for a regular note or a
  dangling symlink (whose target is absent); an escaping symlink whose
  outside target is created after the note first reported missing is
  refused by a later read, never read as contents.

### REQ-core-29

`tob` command failure lines SHALL go to the terminal's stderr so stdout
carries data only. `tob vault read` SHALL write its `✗` failure line (note
not readable) to stderr and exit 1, with empty stdout on failure; a
successful read prints the note body on stdout. `tob image 3d` SHALL write
the `ComfyUI isn't running at <base url>; start it in the comfyui terminal`
line to stderr and exit 1. `tob image generate --backend comfyui` and
`tob image status` SHALL write the same isn't-running line to stderr and
exit 1 when the server is unreachable. Success output of these commands is
unchanged. Satisfies TOB-2 and TOB-6.

Acceptance Criteria:
- `tob vault read <missing note>`: exit 1, the `✗` line on stderr, stdout
  empty (pinned by a real-path test on the command handler with a temp
  `TOB_VAULT` root).
- `tob image 3d <img>` against an unreachable server: exit 1, the
  isn't-running line on stderr and not on stdout (pinned by a real-path
  test with a dead `--server` port and a real temp image).
- A successful `tob vault read` prints the note body on stdout unchanged.
- `tob vault read` of a path that resolves outside `agents/` (refused):
  exit 1, the `✗` line on stderr, stdout empty.
- `tob image generate --backend comfyui` and `tob image status` against an
  unreachable server: exit 1, the isn't-running line on stderr, not stdout.

### REQ-core-30

`tob image 3d <img> --restyle "<desc>"` SHALL probe the ComfyUI server
(`GET /system_stats`, honouring `--server`) before starting the restyle
render. When the server is unreachable the command SHALL exit 1 with the
existing `ComfyUI isn't running at <base url>; start it in the comfyui
terminal` line, without spawning the restyle `image generate` subprocess and
without creating its temp directory. The restyle subprocess SHALL run this
binary's own executable as resolved by `Bundle.main.executableURL` (falling
back to the invocation string only where the bundle carries no executable),
never the raw `CommandLine.arguments[0]`. Runs without `--restyle` and the
upload → queue → poll → download flow against a reachable server are
unchanged. Satisfies TOB-2, TOB-6 and TOB-9.

Acceptance Criteria:
- With `--restyle` and a dead `--server` port, the command exits 1 with the
  isn't-running line, prints no `restyled:` line, and creates no
  `tob-restyle-*` temp directory (real-path test on the command handler).
- The executable used for the restyle subprocess equals
  `Bundle.main.executableURL` (unit test on the resolution helper the
  command uses).
- `image 3d` without `--restyle` against a dead server still exits 1 with
  the isn't-running line (existing behaviour pinned).

### REQ-core-31

`tob agent status` SHALL render a party DPS line equal to the combined generation tok/s of the party's live seats, plus per-character average tok/s (session + lifetime), aggregated from the omlx usage sampler and the live agent sampler, with a matching `dps` object in `--json`.

Acceptance Criteria:
- `tob agent status --json` reports a `dps` object with per-seat generation tok/s, per-character averages and the party DPS figure.
- `tob agent status` prints the party-DPS line.

### REQ-core-32

The omlx sampler SHALL decode per-model generation_tps / prefill_tps / requests / prompt_tokens / completion_tokens from `tob omlx status --json`.

Acceptance Criteria:
- A real-path test decodes a `tob omlx status --json` usage payload into the sampler.
### REQ-core-33

`tob image generate` (diffusers backend) SHALL forward SIGTERM and SIGINT
to the Python child it spawns while the child is running, so a cancel that
reaches the command stops the generation. A SIGTERM or SIGINT delivered to
the command while the child runs SHALL be delivered to the child's process,
and the command SHALL then exit with 128 plus the signal number (130 for
SIGINT, 143 for SIGTERM) after printing one plain stderr line naming the
signal. A child that exits on its own SHALL keep the existing behaviour:
exit 0 on success, and for a non-zero child exit the existing plain line
and the child's own status. The child's stdout and stderr SHALL remain
inherited by the child (streaming unchanged). Satisfies TOB-2, TOB-6 and
TOB-9.

Acceptance Criteria:
- A unit test drives the spawn-and-forward helper with a fake child (a
  shell script that traps the signal, records it, and exits 128+signum) and
  a real signal to the command process; the child's record shows it
  received the signal and the exit code is 143 (SIGTERM) or 130 (SIGINT).
- A real-path test runs the built `tob image generate` with a fake
  `image-gen` script under `TOB_WORKSPACE`, sends SIGTERM and SIGINT from
  outside, and asserts the child observed the signal and the exit codes
  143 / 130.
- Old input: a child that exits on its own (0 and non-zero) keeps today's
  exit behaviour.

### REQ-core-34

The shared kit SHALL provide a signal-watch primitive (`SignalWatch`)
that arms SIGTERM and SIGINT handlers recording the first received
signal, and forwards it to a registered child process pid while armed.
The handler SHALL be async-signal-safe (record the signum and signal the
registered pid; nothing else), the recorded signum SHALL be readable from
any thread, a later signal SHALL NOT overwrite the first, and disarming
SHALL restore the previous signal dispositions. The 128-plus-signum exit
convention (130 for SIGINT, 143 for SIGTERM) established for a
signalled command SHALL be used by every command that adopts the
primitive. Satisfies TOB-2 and TOB-6.

Acceptance Criteria:
- A unit test arms the watch, sends a real SIGTERM to the test process,
  and reads signum 15; a follow-up SIGINT does not overwrite it; disarming
  restores the default dispositions.

### REQ-core-35

The ComfyUI-backed image commands (`image generate --backend comfyui` and
`image 3d`) SHALL stop the ComfyUI job they queued when their wait ends in
a timeout or the command is cancelled by SIGTERM or SIGINT, using the
stop methods of REQ-image-10 addressed to their own prompt_id. On a
cancelled wait the command SHALL print one plain stderr line naming the
signal and the stop outcome and SHALL exit with 128 plus the signal
number (130 for SIGINT, 143 for SIGTERM). On a timeout the command SHALL
keep its existing plain line and exit 1, with the stop outcome folded
into that line. A stop that fails to reach the server SHALL NOT mask the
timeout or cancellation: the line SHALL say the job may still be running
and how to cancel it in ComfyUI. `image 3d`'s restyle subprocess SHALL
receive the forwarded signal while it runs, and the command SHALL
propagate the child's 128-plus-signum exit. A job that finishes normally
SHALL be unaffected. Satisfies TOB-2, TOB-6 and TOB-9.

Acceptance Criteria:
- Stubbed-transport tests assert the stop requests name only the command's
  own prompt_id (fixtures include a foreign client's running and pending
  jobs).
- `waitForPrompt` sends the stop before throwing on timeout, and on a
  `shouldStop` flip throws the cancelled error after the stop attempt; the
  normal-completion path sends no stop request.
- Live acceptance (explicitly deferred, Leif to schedule the runs): with a
  foreign job queued on the real ComfyUI, a SIGTERM or `--timeout` SHALL
  stop only the command's own job; the foreign job completes. The real-run
  record is not yet made; the behavior is pinned by the fake-server tests
  above until then.

### REQ-core-36

Agent driving SHALL be scoped, honest and name-first. (1) The command shape is
name-first: `tob agent <name> status|send|stop|do quest`; the verb-first forms
SHALL be refused with a usage line naming the documented shape, and the README
and help SHALL show one shape only. (2) The advisor poll SHALL resolve a seat's
live session through one lookup that matches only the tob-owned spawn name
(`tob-<seat>`); a hand-launched terminal whose template collides SHALL never be
adopted, and a seat without its tob-owned session SHALL be spawned, never
hijacked. (3) A poll verdict SHALL be the reply to the convening turn, never
the first line of the whole transcript; a session whose reply turn cannot be
identified SHALL honestly report no verdict. (4) On a fresh machine the roster
SHALL resolve first: `tob agent status` SHALL print the roster and exit 0 with
no default scorecard and no ledger, a missing default scorecard being an empty
state. (5) The panel SHALL verify the ledger the same way `tob ledger verify`
does and show an honest verified/unverified marker; the docs SHALL describe the
head file as a tripwire beside the ledger, not an anchor an agent cannot
rewrite.

Acceptance Criteria:
- A test invokes each name-first form; verb-first is refused with a usage line.
- A hand-launched template-named terminal is not adopted (test); spawn-if-needed never hijacks.
- A transcript whose first line is not the verdict still yields the right verdict (test).
- On an isolated empty HOME, `tob agent status` exits 0 printing the roster (test).
- The panel's marker matches `tob ledger verify`'s result (test).

### REQ-core-37

`HerdrHarness.wait` SHALL contact `hc` and honour its timeout, so the advisor
poll's shared round deadline SHALL bound the whole round. The poll SHALL send the
question once per advisor, SHALL take verdicts from the reply to that advisor's
turn, SHALL isolate one advisor's error from answers already collected, SHALL
report errors as errors and timeouts as timeouts, SHALL treat blocked/no-turn as
not a verdict, and SHALL exit non-zero when the round fails. Help text and docs
SHALL name it an advisor poll; there SHALL be no lead turn and no decision.

Acceptance Criteria:
- `HerdrHarness.wait` contacts `hc` and honours its timeout; blocking is not buried
  inside `send`; the poll's shared round deadline bounds the whole round.
- Tests drive the real `HerdrHarness` against a fake `hc` executable for the
  launch-handle and deadline paths.
- The poll sends the question once per advisor; verdicts come from the reply to that
  advisor's turn, never the transcript's first line; one advisor's error preserves
  answers already collected; errors report as errors and timeouts as timeouts;
  blocked/no-turn is not a verdict; a failed round exits non-zero.
- Help text and docs name it an advisor poll; no lead turn, no decision.

### REQ-core-38

The ledger SHALL be written by tob alone: `tob ledger add` SHALL be removed and `tob ledger verify` SHALL check the stored head hash against last-row edits, truncation, forged appends and file replacement. Events SHALL carry an explicit work-item field with dedup on (beneficiary, kind, work item); lines SHALL be hashed as written; a torn final line SHALL be reported and repaired without silent rewrite. Award sizes SHALL ship as binary defaults (completion 40, review-verdict 15) and the panel SHALL use them as the full-confidence award values; the operator-tweakable weights live in `~/.config/tob/xp.toml` (`TOB_CONFIG_HOME` honored; a missing file means the shipped defaults; an unknown `[sources.<name>]` table is a plain error naming the name): `[sources.requests]` (`xp_per` 1, `daily_cap` 200), `[sources.tokens_per_second]` (`xp_per_10` 1, `cap_per_turn` 20), `[sources.confidence]` (`floor` 0.25, `full_at` 0.90), `[sources.tob_use]` (`xp_per_command` 2, `daily_cap` 0 = no daily cap — Leif, 2026-12-11), and `[names]` (an alias → seat map applied when reading the ledger and the scorecard files — the shipped defaults alias `qwen38 → qwen4` and `flint → bonsai`; an explicit `[names]` table replaces the map, an empty one means today's names only; history files are read through the map, never rewritten). Requests SHALL count only when the session or the ledger names that seat — a model total shared by several seats (for example bonsai and bonsai-review on one model) pays none of them — and SHALL pay at most `daily_cap` paid requests per UTC day at `xp_per` each. Tokens-per-second SHALL pay only the seat's own session rate (the panel's own-session sampler); a rate borrowed from another terminal pays nothing, and a rate that is null is null, not a zero invented. A ledger event MAY record the change's confidence (0–1); an event without one keeps the full award — history is never repriced — and a witnessed change award (completion, review_verdict) with a recorded confidence SHALL scale by the multiplier `clamp(floor + (1 − floor) * min(confidence / full_at, 1), 0, 1)` of the full award: confidence 0 on a witnessed real attempt pays the floor, confidence at `full_at` pays the full award, and a bare done with no work (unwitnessed) pays 0 regardless. The panel SHALL show, per character, the level, the XP into the next threshold, and four source bars (requests, tokens-per-second, confidence, tob-use) still naming where each number came from. Binding digests (including `template`) SHALL be compared before every spawn with both bindings named on refusal. XP SHALL stay display-only, and a test SHALL fail if casting ever reads character state.

Acceptance Criteria:
- `tob ledger add` is removed; only tob writes ledger rows for events it witnesses; `tob ledger verify` checks the stored head hash and catches last-row edits, truncation, forged appends and file replacement.
- Events carry an explicit work-item field; dedup keys on (beneficiary, kind, work item); lines are hashed as written; a torn final line is reported and repaired without silent rewrite and must not brick `tob agent status`.
- `xp.toml` is optional: without the file the shipped defaults load; every table's values drive the weights; an unknown source name refuses with a plain error naming the name; the `[names]` map resolves ledger actors and scorecard filenames to their target seats (a `qwen38` ledger row and a `flint-scores.jsonl` file pay qwen4 and bonsai respectively through the shipped aliases; an explicit `[names]` table replaces the map, it never merges).
- Requests: a usage report whose model id maps to exactly one roster seat pays that seat `min(requests, daily_cap) * xp_per`; the same model id claimed by two roster seats pays neither; oMLX unreachable degrades honestly (the source bar says so), never a fabricated zero.
- Tokens-per-second: a party seat whose own session rate is 30 tok/s pays `floor(30/10) * xp_per_10` capped at `cap_per_turn`; a seat whose rate was borrowed from another terminal pays nothing; a null rate pays nothing.
- Confidence: an event with confidence 0.0 that is unwitnessed pays 0; a witnessed completion with recorded confidence 0.0 pays the floor (`floor * 40`); a witnessed completion with recorded confidence 0.90 (`full_at`) pays the full 40; an event with no recorded confidence keeps 40 (history never repriced), and a legacy row's stored line and hash are byte-identical to today's.
- The panel shows the four source bars with provenance and XP into the next threshold; award sizes for completion and review stay the binary defaults the confidence multiplier scales.
- Binding digests (including `template`) are compared before every spawn; refusal names the cast-time and current bindings.
- XP stays display-only; a test fails if casting ever reads character state.


### REQ-core-40

Tob SHALL ship a live end-to-end suite runnable by one command
(`scripts/live-suite.sh`) that drives real agent sessions through whatever
harness the run configuration names, and SHALL be safe on the real machine by
deriving unique run-tagged session names (`tob-live-<runid>-*`) and redirecting
`TOB_QUESTS`, `TOB_PARTIES`, `TOB_CONFIG_HOME` and the ledger into a temporary
root so the user's real quests, parties and ledger are never touched. The
suite SHALL cover, at minimum: cast a party, send to a seat with an observed
settled turn, do a quest with a settle, an advisor poll returning honest
verdicts or honest timeouts, a stop that removes only its own run-tagged
sessions, a roster render, and a ledger verify over the temporary ledger. It
SHALL exit non-zero naming the failing step, and the same suite SHALL prove
each backend as backends are added (herdr today, rune when it exists).

Acceptance Criteria:
- One command runs all steps; each step prints a pass/fail line.
- The suite's temp-root overrides keep the real quests/parties/ledger untouched (test: run with a sentinel in the real paths' place and assert untouched).
- A stop removes only run-tagged sessions, named, with counts before/after.
- Poll steps report honest verdicts or honest timeouts, never invented ones.
- Non-zero exit names the failing step; README documents running and reading it.

### REQ-core-39

Tob SHALL write ledger rows itself at the moment it witnesses an event; the
four sources SHALL pay in the fixed binary values with one award per
(beneficiary, kind, work item): (1) a settled `tob agent <name> do quest <id>`
turn records a completion for that seat with the quest id as work item;
(2) quest/subquest done pays only when tob witnessed that seat's settled turn
on that quest (Leif's confirmed witnessed-turn rule) and a bare done records a
0-XP unwitnessed row plainly marked; (3) a review verdict pays the reviewer
seat only for witnessed settled review turns on work by a different seat, with
the turn-to-work mapping recorded in the row's work item; (4) CI results shell
out to the already-authenticated `gh` CLI (no new token, no secret printed) and
pay green runs with new tests, an unavailable gh being honest n/a. Source 4 is
tightened: the sync SHALL read the run's changed files through `gh` and pay the
authoring seat only when the run's delivered work added tests; the `--author
<seat>` value SHALL be matched against the configured roster, an unknown name
running the sync but refusing the award on stderr with nothing recorded; the
dedup SHALL consult the ledger itself (not only the in-run `seen` set), so a
second sync yields exactly one row per (beneficiary, kind, work item) across
runs. XP SHALL stay display-only.

Acceptance Criteria:
- Each source pays exactly once per (beneficiary, kind, work item).
- A bare sub-done with no witnessed turn records 0 XP marked unwitnessed.
- A seat reviewing its own work earns nothing.
- gh unavailable or unauthenticated renders n/a, never an invented award.
- The panel and `tob ledger list` distinguish witnessed vs unwitnessed rows.
- A green run whose work added tests pays the authoring seat once; a green run
  with no test additions records an honest n/a line, no row.
- `--author nobody` (unconfigured name) runs the sync, refuses the award on
  stderr, records nothing.
- Running ci-sync twice appends no duplicate row (test).

### REQ-core-41

Tob SHALL pay agent characters for correct tob usage (XP source 5, Leif's 2026-11-28 interview): a tob command that WRITES and exits 0 SHALL record one witnessed usage ledger row for the character named by the `--as <seat>` root flag or the `TOB_AS` environment variable, valued the configured `xp_per_command` (default 2); read-only commands (status, list, help, verify and their kin) SHALL never pay; an invocation without `--as`/`TOB_AS` (a human, or an unnamed agent) SHALL earn nothing and record nothing; a name that does not match a configured character SHALL run the command normally and refuse the XP honestly. Tob SHALL award one usage row per (beneficiary, kind=usage, work item) where the work item keys the verb and its target (`usage:<verb>:<target>`); the verb and target SHALL be derived from the parsed ArgumentParser command structure at the paying entry point — never from re-scanning argv or string heuristics — so boolean and value-taking flags in any position cannot change the keyed work item; and repeating the same write pays once. Tob SHALL record usage beyond the configured `daily_cap` paid rows per character per UTC day (default 0 = NO daily cap — Leif, 2026-12-11: "unlock it… why would we lock it at a certain amount to discourage its use?" — an operator may still set one) as honest 0-XP capped rows plainly marked in the panel and `tob ledger list`. XP SHALL stay display-only.

Acceptance Criteria:
- `tob --as flint quest log q-20 "line"` records one witnessed usage row for flint, work item `usage:quest-log:q-20`, award 2 (the default `xp_per_command`).
- A read (`tob --as flint agent status`, `tob --as flint quest list`) records nothing.
- No `--as`/`TOB_AS` records nothing (human invocations stay invisible).
- `TOB_AS=qwen38 tob quest done q-3-1` pays qwen38 once; a second identical paid write is deduped (same work item), a distinct target pays again.
- Flag position cannot change the key: with `--as` set, boolean flags before or after the target (e.g. `agent --json status` vs `agent status --json`) key the SAME work item; unit tests cover flag-before-target, flag-after-target and boolean positions across agent/image/omlx verbs.
- With the shipped default there is NO cap: every distinct write in a UTC day pays. A configured positive `daily_cap` (e.g. 3) moves the cap and row cap+1 records 0 XP, marked capped; the panel and `tob ledger list` distinguish capped rows.
- `--as nobody` (unconfigured name) runs the command and refuses the XP with an honest stderr line.
- The award and cap come from `xp.toml` (binary defaults 2 and 0 = no cap — Leif, 2026-12-11: "unlock it"); XP never affects command behavior.


### REQ-core-45

Advisor characters SHALL be real characters: each active advisor seat SHALL
have (a) a persona advisor template carrying its identity, review philosophy
and voice, used at every council round so the advisor knows who it is; (b) a
human-reviewed profile in the model-team format (agents/<name>/profile.md,
model-authored, Leif-approved); (c) a council memory file that the convening
prompt loads and the collected verdict appends, so round N's prompt includes
round N-1's verdict lines — capped at the last N rounds with an honest rollup
line; (d) a character panel whose log line, XP and skills render from the
advisor's real verdict rows in the ledger — never "no recorded activity" for a
seat with delivered verdicts. Persona text SHALL be written by the model
itself and human-reviewed by Leif before adoption; memory files are readable
and never the XP source of truth — the witness chain stays the source of
truth. XP SHALL stay display-only. The active advisor seats as of 2026-12-04
are the local seats plus grok (xAI subscription): astra (GPT) and fable
(Claude) are RETIRED as of 2026-12-04 per Leif's decision — their cloud auth
was not ready and the council runs local + grok; their agents/<name>/ rows
stay as history, marked retired (each seat was backed by the subscription
while its profile was authored by the local model that stood in during the
auth gap).

Acceptance Criteria:
- The advisor's own name and philosophy appear in the system prompt of every
  council round it is convened for.
- A two-round council: round 2's convening prompt contains round 1's verdict
  lines for that advisor.
- After a delivered verdict, the advisor's panel log line shows it and XP
  accrues from the real ledger row.
- Memory files cap at the last N rounds with an honest rollup line.
- Profiles carry the human_review field and land only after Leif's review.

### REQ-core-43

Tob SHALL provide `tob onboard` (Sources/tob/Onboard.swift) that takes a
fresh Apple Silicon Mac with a local model server (oMLX first; any
OpenAI-compatible endpoint the user configures second; never a silent cloud
default, TOB-5) to a working seated party in under five minutes: doctor
checks (server reachable, a model listed, tob binaries found), a seats config
written with user approval (or `--yes` defaults), one real quest driven
through the real backend, the first witnessed XP row recorded in the ledger,
and `tob ledger verify` passing — ending with a printed summary of what was
proven and where every artifact lives. Every onboard step that cannot be
completed SHALL stop with a plain named reason (TOB-6), leaving no
half-written config; a re-run starts clean.

Acceptance Criteria:
- On a temp HOME with the live oMLX server, `tob onboard` completes inside
  five minutes, ends with `tob ledger verify` green, and prints the summary.
- With the server unreachable, onboard stops at the doctor step with a plain
  reason and writes no seats config.
- With the user declining the seats write, onboard stops cleanly; a re-run
  starts from scratch without stale state.
- The first witnessed XP row is visible in `tob ledger list` and the character
  panel after onboard.

### REQ-core-44

Tob SHALL generate help text, usage strings, error hints and the README
command table from the same source as the registered ArgumentParser command
definitions, so the documented surface cannot drift from behavior (the drift
class that produced review findings F3/F12/F13). A test SHALL assert the
rendered help tree matches the registered surface; golden panels regenerated
from the same source SHALL stay byte-stable; hand-editing rendered help text
SHALL be a review-blocking finding (recorded in docs/DEVELOPERS.md).

Acceptance Criteria:
- The rendered help tree equals the registered command surface (test).
- Every error hint that suggests a command names a command that exists in the
  registered surface (test over all hints).
- Existing golden panels stay byte-stable after regeneration, or their
  fixture updates are noted in the commit that regenerates them.

### REQ-core-42

Tob SHALL provide a rune harness backend — the Swift port of the rune Ruby
source's session core (`pty_runner`, `session`, `parsers`, `result`) per the
approved design `docs/DESIGN-rune-swift-port.md` (agent_review pass, Leif
approved 2026-11-24) — satisfying the `Harness` trait
(`DESIGN-harness-layer.md`): `spawn` (run-tagged names honored), `send`,
`read` (bounded transcript), `wait` (recorded outcomes; a later wait re-reads
without resending; unobserved turns honest), `ls`, `kill` (idempotent). When
no Herdr install is present tob SHALL select the rune backend by default; a
seat's session resolution SHALL match only tob-owned spawn names; the live
end-to-end suite SHALL prove the backend when the run configuration names it.

Acceptance Criteria:
- A `RuneHarness` type compiles against the `Harness` trait with the Ruby
  parity checklist from the design (each parity row tested where testable).
- `spawn/send/read/wait/ls/kill` behave with Ruby parity: bounded transcripts,
  prompt detection, UTF-8 stream decoding, output limiting.
- `tob agent <name> status` works through the rune backend when Herdr is
  absent (no default-backend hard failure).
- The live suite runs green with the rune backend configured.
- The full suite stays green.

### REQ-core-46

Tob.swift SHALL stay under the 800-line ceiling with its verb families split
into Sources/tob/Commands/ — one file per family (Agent, AgentStatus, Quest,
VaultLedger, ImageVoice, Omlx, Harness, Dashboard, Show) — as pure code motion. The CLI surface
SHALL be unchanged: every verb, flag and help text identical to the pre-split
binary. No logic SHALL move or change beyond widening file-private helpers to
internal where a moved struct needs them, and the tools/lint_limits.py
allowlist entry for Tob.swift SHALL be deleted in the same change.

#### Acceptance Criteria

- python3 tools/lint_limits.py exits 0 with no Tob.swift line and no
  removable-entry warning for Tob.swift.
- Every file under Sources/tob/ (root and Commands/) is at or under 800 lines.
- The delta's design amendment (AgentStatus and Show as their own files,
  QuestAwardRecorder in Quest) is recorded in the change's design.md.
- Full swift test: 484/0 or better, with no test file edited except imports.
- tob --help and every subcommand's --help byte-identical to the pre-split
  binary.

### REQ-core-47

ComfyUI.swift SHALL be split by responsibility into focused TobKit files: the
embedded workflow template JSON in its own file, then workflow builders, image
helpers, history, status/queue, and client. Every resulting file SHALL sit at
or under the 800-line ceiling except the embedded template file, which SHALL be
exempt as embedded data — a file that is one embedded data blob is
single-responsibility even past the ceiling; the exemption SHALL be named in
tools/lint_limits.py and docs/DEVELOPERS.md. The ComfyUI allowlist entry SHALL
be deleted in the same change. All public symbols, behavior, and the CLI
surface SHALL be unchanged.

#### Acceptance Criteria

- python3 tools/lint_limits.py exits 0 with no ComfyUI.swift line and no
  removable-entry warning for ComfyUI.
- Full swift test: 484/0 or better, twice.
- tob image --help and tob image 3d --help byte-identical to the pre-split
  binary.

### REQ-core-48

Character.swift SHALL be split by responsibility into three TobKit files:
core types (error, sources, skills/stats, config, state, panel JSON, stored
block, Character) stay in Character.swift; scorecard confidence/scores/rows,
evidence, math, and computation move to CharacterScorecard.swift; profile
front matter, its parser, the party line, and panel rendering move to
CharacterProfile.swift. Every resulting file SHALL sit at or under the
800-line ceiling, the Character allowlist entry SHALL be deleted in the same
change, and all public symbols, behavior, and the CLI surface SHALL be
unchanged.

#### Acceptance Criteria

- python3 tools/lint_limits.py exits 0 with no Character.swift line and no
  removable-entry warning for Character.
- Full swift test: 484/0 or better, twice.
- tob agent status --help and the character-panel invocations byte-identical
  to the pre-split binary.

### REQ-core-49

RuneParsers.swift SHALL be split by responsibility into four TobKit files —
RuneParsersText.swift (text sanitizer + ANSI scanning), RuneScreen.swift
(screen cells + renderer), RuneParsersDetect.swift (character width + prompt
detector), RuneTables.swift (table + key-value parsers) — and RuneSession.swift
SHALL split into RuneSession.swift (the session class) plus
RuneSessionPending.swift (send outcome, pending send, echo handling, prompt
scanner). Every file in the repository SHALL then sit at or under the 800-line
ceiling; the last two KNOWN_BREACHES entries SHALL be deleted in the same
change, leaving the allowlist empty; and all public symbols, behavior, and the
CLI surface SHALL be unchanged.

#### Acceptance Criteria

- python3 tools/lint_limits.py exits 0 with no KNOWN_BREACHES lines at all and
  no removable-entry warnings.
- Full swift test: 484/0 or better, twice.
- No behavior change; rune live legs stay green.

### REQ-core-50

Tob SHALL provide the provider-registry slice 1 per docs/DESIGN-provider-layer.md
§12 (council round 2026-12-04): `ProviderRegistry` reads and validates
`~/.config/tob/providers.toml` (name/table-key agreement, duplicate refusal,
unknown-key refusal, origin-namespaced key-ref check, http(s) scheme with
plain-http only for loopback) and resolves profiles by explicit name only; the
CLI adds `tob providers list` (read-only over the config, never the Keychain)
and `tob providers test <name>` (probe per §6 with the council rules: 5-second
connect+read timeout, cross-origin redirects refused so a credential never
reaches another origin, the `/health` pre-probe only for the built-in omlx
profile, keyless profiles send no Authorization header, ok = 2xx plus every
profile model id present in the /models response, 401 bodies never printed).
The slice is additive: the shared Pi registry, `tob omlx status`, and all
Herdr templates stay authoritative and unchanged. Missing config, unknown
profile, unresolvable key ref, probe failure — every failure is a plain
message and non-zero exit (TOB-6). A missing or unparseable providers.toml is
never a silent built-in fallback.

#### Acceptance Criteria

- `tob providers list` on a valid providers.toml prints profiles with base
  URLs, key refs and model counts; `--json` shape stable; exit 0.
- `tob providers test omlx` against the live oMLX server exits 0 and reports
  reachability + model availability; against a dead port it fails in ≤ ~5s
  with a plain message and exit 1 (never hangs).
- Validation refusals are loud: unknown key, duplicate name, name/table-key
  mismatch, non-origin-namespaced ref, remote plain-http — each a plain
  message naming the problem, exit non-zero.
- A keyless profile probes with no Authorization header; a configured profile
  probes with its resolved key, never printed.
- URLProtocol-fake tests cover: ok, unreachable, unauthenticated, missing
  model id, cross-origin redirect refused, 5s timeout path, keyless no-auth;
  full swift test 0 failures; both live legs stay green.

### REQ-core-51

The rune session engine SHALL live in its own local SwiftPM package,
`Packages/RuneCore` (one library target, swift-tools 6.0, depending only on
Foundation/Darwin), holding the PTY runner, the session and pending-turn
state, the text and prompt-detect parsers, the screen renderer, the tables,
and the result types, moved byte-identical from Sources/TobKit. The TobKit
target SHALL consume the package by path (`.package(path:)`) and `RuneHarness`
SHALL stay in TobKit — it is the Harness-trait adapter that reads tob's seats
and templates configuration, symmetric with `HerdrHarness`. The extraction
SHALL change no public symbol, no behavior, and no CLI surface. (Leif,
2026-12-05: "make all of the internal rune stuff in Tob into like its own
separate package ... reusable packages internally".)

Acceptance Criteria:
- `swift build --package-path Packages/RuneCore` succeeds standalone.
- Full `swift test`: 0 failures (521-test baseline or better).
- `python3 tools/lint_limits.py` exits 0.
- `tob agent`/`tob harness` rune invocations are byte-identical to the
  pre-extraction binary's behavior.
- The core spec's files list names the moved files at their new paths and no
  longer lists the old Sources/TobKit rune session paths (the stale
  `Sources/TobKit/RuneParsers.swift` entry from before #80's split is dropped).

### REQ-core-52

**The model-team roster SHALL live in the tob config directory's team.toml;
product code SHALL NOT hardcode seat rows.** The shipped default team (written
by `tob onboard`, rendered when the file is absent) is
`GLM-5.3-Flash-oQ4e-mtp` (orchestrator · 2nd review, template
`glm53-orchestrator`), `Qwen4-35B-A3B-oQ6e-mtp` (general agent · reviewer ·
checker · default, templates `qwen4-*`), and `Ternary-Bonsai-2.5-27B-mlx-2bit`
(worker, template `bonsai-worker`; the full id — the short name 404s). Guide
and doc surfaces SHALL name exactly the roster the file carries, using the
ids the server publishes; a row naming an unserved model SHALL be rendered as
unseated, not silently dropped.

**Acceptance Criteria:**

1. `tob guide models` output is byte-derived from the loaded roster (test:
   edit the file, output follows).
2. No seat rows are hardcoded in Sources; grep for the served ids finds only
   the shipped default constant and tests.
3. swift test green including the new loader tests.

### REQ-core-53

The party conductor SHALL launch seats through `tob harness run`, so the
seat's `harness` binding is the backend that starts the seat; the conductor's
own path SHALL NOT shell out to `hc run` conventions. One command SHALL switch
the whole party between the herdr and rune backends and SHALL print which
backend is live, honoring each seat's binding and refusing a mixed round
honestly. Rune sessions the conductor starts SHALL be owned by the tob daemon:
they SHALL survive the tob process that requested the launch, and a later tob
process SHALL be able to read and stop them. One identical task SHALL be run
on each backend with party tok/s recorded from the same sampler `tob agent
status` uses (PartyDps).

Acceptance Criteria:
- The conductor's party launch path starts seats through `tob harness run`
  semantics with the seat's `harness` binding as the backend; no `hc run`
  call remains in the conductor's path.
- The switch command flips the party between herdr and rune, prints the live
  backend by name, and refuses a mixed party with a plain message naming the
  seats and their bindings.
- A rune session started by the conductor is still readable and stoppable by
  a tob process started after the requesting one exited (daemon-owned).
- One identical task runs on each backend; the party report records tok/s per
  live seat from the PartyDps sampler, per backend.
- The full test suite stays green.

### REQ-core-59

The harness bench SHALL run the same model, the same task and the same timeout
on each backend (herdr, then rune), one seat at a time from a temporary seats
file, and SHALL record per backend: done or not, elapsed seconds, tok/s taken
from that session itself, and whether any malformed tool call occurred. Rune
tok/s SHALL NOT come from oMLX's machine-wide counters or daily averages; if a
rune session exposes no per-session rate, the sampler SHALL be fixed so it
does before any comparison is reported. The real seats configuration SHALL NOT
be modified by the bench, and the bench report SHALL state where each rate
came from.

Acceptance Criteria:
- Both runs use one temporary seats file each with exactly one bench seat, the
  same model and task text, and the same timeout value.
- The report has one row per backend with done/elapsed/tok-s/malformed, and
  names the provenance of each tok/s (session-owned counter, not oMLX usage).
- If the rune session had no per-session rate at bench time, a sampler fix
  with a unit test exists in this change and the report says so.
- The real seats config is byte-identical before and after the bench.
- The report ends the change: no default switch happens inside it.

### REQ-core-54

The tob daemon SHALL own persistent rune sessions: a rune seat launched
through the daemon SHALL keep working after the launching tob process exits,
and SHALL be listed with its state by `tob agent status`. Any tob command that
needs the daemon SHALL start it on demand, idempotently: when the daemon is
already running a second start is a no-op, not an error.

Clarified by live finding (t1r9, the bench-kit worker dispatch): a herdr
template launch that lands blocked on pi's Trust-project-folder dialog SHALL
fail fast with an honest message naming the seat, the session id and the cwd
to trust - the seat is never left silently blocked with the task undelivered.
Once the dialog is answered the task SHALL reach the worker as its first user
turn (the delivery order the rune path already pins: template body, then
task). The trust dialog itself is never auto-answered by tob code.

Clarified by live finding (Grok dogfood round 3, MAJOR 2): the live refusal
shape is `hc run` exiting 0 with `first_message.sent: false` while the
terminal is already `blocked` on the permission dialog - hc refuses to type
into a dialog it must not answer. That shape SHALL surface as the `.blocked`
outcome (exit 9 with the seat, session id and cwd named), never as an error:
the exit-9 branch is the honest one, and the fake-client test SHALL replay
the live shape (`sent: false` + `state: blocked`), not an invented
`sent: true` + later blocked wait.

Clarified by live finding (Grok dogfood round 4, MAJOR B): the trust-blocked
terminal's live capture carries the nested program status, not the top-level
state - `hc get` reports top-level `state: "live"` while `status.state`
carries `"blocked"` with `first_message.sent: false`. The blocked mapping
SHALL key off either shape (top-level state `blocked`, or nested
`status.state` `blocked`), so the live capture settles as `.blocked` (exit
9); a refusal with NO blocked shape anywhere stays an error.

Clarified by live finding (party table, q-3 finding 3): a terminal that
runs no pi process (zsh, grok) has no pi session - its party row's tok/s is
the missing marker, never a rate borrowed from another terminal's session.
Among pi terminals sharing one cwd, each terminal's own `hc get` `created_ms`
anchor selects the session it drives: the session whose header start is
nearest the anchor within the 5-second clock-skew window wins, so a session
begun up to 5s before its terminal can still be its own (Grok dogfood round
5, q-8); the forward match has NO upper bound — beyond +5s the earliest
at-or-after session wins, because pi may launch long after the terminal was
created (corvid-agent, PR #123 round 2: a two-sided window dropped it back
to the borrowed newest-writer rate #115 removed). Newest-writer stays the
fallback (rune rows, old captures, no anchor).

Hardened by the Grok external audit (2026-12-07): the daemon rune socket
serves commands as the daemon's user, so a connection whose peer identity
CANNOT be determined (`getpeereid` fails) SHALL be closed unread, not served;
the socket file's `chmod(0o600)` failure SHALL be an error, never an ignored
result. The daemon-ownership acceptance criterion "keeps working after the
launching tob process exits" SHALL be pinned by a real second-process test:
one process spawns through the daemon socket, a different process reads the
session's status. All other REQ-core-54 acceptance criteria are unchanged.

Acceptance Criteria:

- A herdr template launch whose terminal is blocked on the trust dialog makes
  `tob harness run` exit non-zero fast with a message naming the seat, the
  session id and the cwd to trust (fake-client test replaying the live
  `sent: false` + `state: blocked` shape).
- The herdr path's task delivery order is pinned by a fake-client test:
  template body first, task second - the same order the rune path pins.
- A rune seat spawned via the daemon survives its caller: after the spawning
  process exits, the session still runs and answers, and `tob agent status`
  shows it with its state — pinned by a test where the spawn happens in one
  process and the status read in a different process.
- `tob daemon` start is idempotent: starting an already-running daemon is a
  no-op that exits 0; a stopped daemon is started transparently by the first
  command that needs it.
- `tob agent status` prints one row per live seat across both backends with
  columns: name, backend (rune or herdr), state, and tok/s. Herdr rows come
  from `hc ls` sampling; rune rows come from the daemon's rune sessions.
- Each row's tok/s comes from that session itself (PiSessionUsageSampler over
  the driven pi session JSONL), never from oMLX machine-wide counters; a
  session with no rate yet prints a missing marker, not a guess.
- A terminal whose agent kind is not `pi` (zsh, grok) prints the missing
  marker even when its cwd holds a live session (test pin); two pi terminals
  sharing one cwd each print their own session's rate (test pin).
- A rune launch with a template delivers the template body as the agent's
  first message, matching herdr's dispatch behavior; a test pins it.
- The daemon socket peer-check: a connection whose peer identity cannot be
  determined is closed unread (unit test); a chmod failure on the socket file
  refuses the bind with a plain error (unit test).
- The real seats configuration is not modified by this change, and `hc`'s
  behavior is unchanged.

### REQ-core-56

One writer per checkout: `tob harness run` SHALL refuse a cwd whose git
directory is already held by the orchestrator or another live agent session
(checked from the git directory's state — holder records scoped by pid and
boot id with stale entries ignored — not from a lock file an agent may
skip); the refusal names the holder. Each worker gets its own worktree.

Acceptance Criteria:

- A second `tob harness run` into a checkout whose git dir is held is refused
  with a message naming the holder (test).
- A stale holder record (dead pid or previous boot) does not refuse (test).
- The writer's own holder record does not refuse itself on a retry within the
  same process (test).

### REQ-core-57

A recorded human approval SHALL bind to exactly one change by digest: the
record carries the change id, the approved delta digests at approval time,
the approver's words verbatim, where the words were spoken (session id,
message, time), and who recorded them. A quotation that cannot be resolved
to the approver's own message in that place SHALL be treated as a fabricated
approval: the record is void and is a gate violation.

- Scope words ("yes", "go ahead", "approved") close only the gates the
  question named; a scope approval does not close a review gate, and a review
  verdict does not close a scope gate.
- An agent SHALL NOT record, relay, or fill in any part of an approval the
  human did not state; recording an agent's own words as the approver's is a
  fabrication.
- Re-approval after a send-back binds to the new definition's digests; the
  prior approval's record stays in history, marked superseded.

Acceptance Criteria:

- A recorded approval row carries change id, delta digests, verbatim words,
  place and recorder (chough gate record round-trip test or recorded-evidence
  inspection).
- An approval quotation that does not resolve to the approver's own message in
  the named place is rejected, and the change is sent back.

### REQ-core-58

A verification claim SHALL store, with the change that makes it: the raw
summary line of the test runner (e.g. `Executed N tests, with M failures`),
the exit code, the working-tree SHA the run ran at, and the command line that
produced it. A claim that cannot produce these fields is `not-run`, never
`passed`. A suite-level claim (`swift test` green) SHALL come from a full
run, not a filtered subset, and the recorded SHA must be an ancestor-reachable
state of the tree the evidence describes.

- A review verdict recorded against artifacts other than the code under
  review (e.g. an evidence line recorded against a docs commit instead of the
  reviewed HEAD) SHALL be rejected as misbound evidence.
- Filtered or targeted test runs MAY be recorded as supporting observations,
  but never as the suite-level gate evidence.

Acceptance Criteria:

- A verification evidence row carries the raw summary line, exit code, SHA and
  command; a row missing any of them is `not-run` (recorded-evidence
  inspection of this change's own testing.md).
- The suite-level evidence line in this change's testing.md comes from a full
  unfiltered `swift test` run at the recorded SHA.

### REQ-core-60

(NEW) `tob up` SHALL be the one-command boot for the self-driving Mac: it
SHALL start the resident daemon under a launchd keepalive (so a blank day
cannot recur — the daemon must survive reboot and crash), install or refresh
the dashboard LaunchAgent, and print a one-screen readiness summary naming
the daemon state, the dashboard URL, the live seats and the scheduled jobs.

Acceptance Criteria:

- `tob up` is idempotent: running it twice does not duplicate agents,
  LaunchAgents or daemon instances (the daemon lock still holds).
- The daemon runs under a LaunchAgent with KeepAlive, starting at login;
  `tob up` installs it when missing and reports already-installed when
  present.
- The dashboard LaunchAgent is installed or refreshed by `tob up`.
- The readiness summary exits 0 when everything is up and non-zero with a
  plain message (TOB-6) naming what failed to start.
- `tob up` never prints a secret (TOB-4).
- The command is one tob command per TOB-8; a test exercises the real
  handler (TOB-9), pinning idempotence and the readiness output.

### REQ-core-61

The `tob agent status` roster provenance line SHALL name a seated character that
really has a scorecard, with that file's path and row count, or SHALL say
`scorecard: none` and name the directory the per-seat defaults were looked for;
it SHALL never print an empty scorecard path or a row count for a source it did
not read. The scorecard and the ledger SHALL be separate clauses on that line.
The line SHALL count the ledger rows whose actor is not on the roster and name
those actors with their counts, because XP is awarded only where a row's actor
equals a roster id and such rows otherwise pay nothing in silence. The default
scorecard SHALL be one file per seated character,
`<tob workspace>/docs/evidence/<seat>-scores.jsonl`; the legacy single default
`docs/evidence/qwen4-scores.jsonl` SHALL remain one of those paths. A default
scorecard that names no file SHALL be skipped silently, and an explicitly passed
`--scorecard` that is unreadable SHALL still fail the command. The `--json`
payload's `sources` shape SHALL be unchanged. (q-3 finding 4, from the
2026-12-08 facts roll-up: the line printed `computed from  (0 rows)` beside a
33-row ledger because it was built from the first roster character's empty
source.)

Acceptance Criteria:
- `swift test`: 0 failures (654-test baseline or better).
- `python3 tools/lint_limits.py` exits 0.
- The real command, run with the clone as its workspace, names a seated character
  with a real scorecard row count, keeps the ledger clause separate, and reports
  the off-roster rows; no blank path and no `computed from` remain.
- `AgentDefaultScorecardTests` pins the blank-source defect, the clause split,
  the off-roster count and the legacy default's continued readability.

### REQ-core-62

The control plane's operational view SHALL be `tob agents`: it SHALL list the
live agents from the two independent sources — the daemon's rune sessions
(the daemon seam's `status` op) and herdr terminals (`hc ls --json`) — one
row per agent naming its state and source. Each source SHALL degrade
independently and honestly: a source that cannot be asked SHALL render a
plain reason line and SHALL never silently disappear the other source's rows
or hang. The global concurrency cap SHALL live in the tob config's `[agents]
max_live`; unset or absent SHALL mean no cap (the current behavior), and an
unparseable value SHALL be refused with a plain message, never guessed. When
a cap is set, the report SHALL name the cap, the live count and the headroom;
when none is set it SHALL say so. `tob harness run` SHALL refuse when the
live count is at or over the cap, with a plain message naming the cap, the
live count and the live holders, and the refusal SHALL happen before the
checkout writer guard is claimed. The cap SHALL fail closed: when a cap is
set and either source cannot be asked, the live count is UNKNOWN and the
harness run SHALL refuse naming the cap and each unavailable source's reason
(a down source must never zero the count and let every run slip past the
cap). A quoted `max_live = "N"` SHALL be accepted as the number N. The
refusal SHALL be pinned at the real command level — the binary exits
non-zero and claims no writer-guard record (the #119 reachable lesson). (Control-plane FRD FR-1 + FR-2; the queue
and daemon drain are FR-3 + FR-4, a later slice. Satisfies TOB-12.)

Acceptance Criteria:
- `tob agents` renders one row per live agent with state and source, plus a
  reason line per unavailable source, plus the cap/headroom line (or the
  no-cap line).
- `AgentsLive.maxLive` reads `max_live` from the `[agents]` table: set, empty,
  absent and garbage-covered by pins; garbage refuses as
  `SeatsError.invalidAgentsCap`.
- `tob harness run` at the cap exits non-zero naming `N of M`, every live
  holder with its source, and `max_live`.
- The `agents` command is pinned on the registered surface.

### REQ-core-board-1

tob's quest list SHALL render through the shared board renderer with tree characters for
nested rows (non-last child `├──`, last child `└──`, continuation `│   `) and one status
glyph per quest status (done ✅, active 🟢, waiting ⬜, blocked ⛔); the text label SHALL
always accompany the glyph so meaning never depends on color.


### Acceptance Criteria

- AC1: a quest-list fixture with nested subquests renders `├──` for every row except the
  last child of its parent, which renders `└──`; continuation lines use `│   `.
- AC2: each status renders exactly its glyph (done ✅, active 🟢, waiting ⬜, blocked ⛔)
  next to the quest's text label.
- AC3: with color disabled, the output contains no ANSI escape bytes; with color enabled,
  the same render plus color codes — glyphs and tree identical.
- AC4: rendering the same rows twice yields byte-identical output.

### Source

TOB-18 (Leif, pi chat 01a26571 line 1156, merged via #135): the orchestrator's
hand-rendered quest board — tree characters, status glyphs, glanceable, rebuilt fresh
from the ledger — is the bar for tob's own terminal output.

### Acceptance Criteria

- AC1: a quest-list fixture with nested subquests renders `├──` for every row except the
  last child of its parent, which renders `└──`; continuation lines use `│   `.
- AC2: each status renders exactly its glyph (done ✅, active 🟢, waiting ⬜, blocked ⛔)
  next to the quest's text label.
- AC3: with color disabled, the output contains no ANSI escape bytes; with color enabled,
  the same render plus color codes — glyphs and tree identical.
- AC4: rendering the same rows twice yields byte-identical output.

### Source

TOB-18 (Leif, pi chat 01a26571 line 1156, merged via #135): the orchestrator's
hand-rendered quest board — tree characters, status glyphs, glanceable, rebuilt fresh
from the ledger — is the bar for tob's own terminal output.

### Acceptance Criteria

- AC1: a quest-list fixture with nested subquests renders `├──` for every row except the
  last child of its parent, which renders `└──`; continuation lines use `│   `.
- AC2: each status renders exactly its glyph (done ✅, active 🟢, waiting ⬜, blocked ⛔)
  next to the quest's text label.
- AC3: with color disabled, the output contains no ANSI escape bytes; with color enabled,
  the same render plus color codes — glyphs and tree identical.
- AC4: rendering the same rows twice yields byte-identical output.

### Source

TOB-18 (Leif, pi chat 01a26571 line 1156, merged via #135): the orchestrator's
hand-rendered quest board — tree characters, status glyphs, glanceable, rebuilt fresh
from the ledger — is the bar for tob's own terminal output.

### Acceptance Criteria

- AC1: a quest-list fixture with nested subquests renders `├──` for every row except the
  last child of its parent, which renders `└──`; continuation lines use `│   `.
- AC2: each status renders exactly its glyph (done ✅, active 🟢, waiting ⬜, blocked ⛔)
  next to the quest's text label.
- AC3: with color disabled, the output contains no ANSI escape bytes; with color enabled,
  the same render plus color codes — glyphs and tree identical.
- AC4: rendering the same rows twice yields byte-identical output.

### Source

TOB-18 (Leif, pi chat 01a26571 line 1156, merged via #135): the orchestrator's
hand-rendered quest board — tree characters, status glyphs, glanceable, rebuilt fresh
from the ledger — is the bar for tob's own terminal output.

### Acceptance Criteria

- AC1: a quest-list fixture with nested subquests renders `├──` for every row except the
  last child of its parent, which renders `└──`; continuation lines use `│   `.
- AC2: each status renders exactly its glyph (done ✅, active 🟢, waiting ⬜, blocked ⛔)
  next to the quest's text label.
- AC3: with color disabled, the output contains no ANSI escape bytes; with color enabled,
  the same render plus color codes — glyphs and tree identical.
- AC4: rendering the same rows twice yields byte-identical output.

### Source

TOB-18 (Leif, pi chat 01a26571 line 1156, merged via #135): the orchestrator's
hand-rendered quest board — tree characters, status glyphs, glanceable, rebuilt fresh
from the ledger — is the bar for tob's own terminal output.

### Acceptance Criteria

- AC1: a quest-list fixture with nested subquests renders `├──` for every row except the
  last child of its parent, which renders `└──`; continuation lines use `│   `.
- AC2: each status renders exactly its glyph (done ✅, active 🟢, waiting ⬜, blocked ⛔)
  next to the quest's text label.
- AC3: with color disabled, the output contains no ANSI escape bytes; with color enabled,
  the same render plus color codes — glyphs and tree identical.
- AC4: rendering the same rows twice yields byte-identical output.

### Source

TOB-18 (Leif, pi chat 01a26571 line 1156, merged via #135): the orchestrator's
hand-rendered quest board — tree characters, status glyphs, glanceable, rebuilt fresh
from the ledger — is the bar for tob's own terminal output.

### Acceptance Criteria

- AC1: a quest-list fixture with nested subquests renders `├──` for every row except the
  last child of its parent, which renders `└──`; continuation lines use `│   `.
- AC2: each status renders exactly its glyph (done ✅, active 🟢, waiting ⬜, blocked ⛔)
  next to the quest's text label.
- AC3: with color disabled, the output contains no ANSI escape bytes; with color enabled,
  the same render plus color codes — glyphs and tree identical.
- AC4: rendering the same rows twice yields byte-identical output.

### Source

TOB-18 (Leif, pi chat 01a26571 line 1156, merged via #135): the orchestrator's
hand-rendered quest board — tree characters, status glyphs, glanceable, rebuilt fresh
from the ledger — is the bar for tob's own terminal output.

### Acceptance Criteria

- AC1: a quest-list fixture with nested subquests renders `├──` for every row except the
  last child of its parent, which renders `└──`; continuation lines use `│   `.
- AC2: each status renders exactly its glyph (done ✅, active 🟢, waiting ⬜, blocked ⛔)
  next to the quest's text label.
- AC3: with color disabled, the output contains no ANSI escape bytes; with color enabled,
  the same render plus color codes — glyphs and tree identical.
- AC4: rendering the same rows twice yields byte-identical output.

### Source

TOB-18 (Leif, pi chat 01a26571 line 1156, merged via #135): the orchestrator's
hand-rendered quest board — tree characters, status glyphs, glanceable, rebuilt fresh
from the ledger — is the bar for tob's own terminal output.

### Acceptance Criteria

- AC1: a quest-list fixture with nested subquests renders `├──` for every row except the
  last child of its parent, which renders `└──`; continuation lines use `│   `.
- AC2: each status renders exactly its glyph (done ✅, active 🟢, waiting ⬜, blocked ⛔)
  next to the quest's text label.
- AC3: with color disabled, the output contains no ANSI escape bytes; with color enabled,
  the same render plus color codes — glyphs and tree identical.
- AC4: rendering the same rows twice yields byte-identical output.

### Source

TOB-18 (Leif, pi chat 01a26571 line 1156, merged via #135): the orchestrator's
hand-rendered quest board — tree characters, status glyphs, glanceable, rebuilt fresh
from the ledger — is the bar for tob's own terminal output.

### Acceptance Criteria

- AC1: a quest-list fixture with nested subquests renders `├──` for every row except the
  last child of its parent, which renders `└──`; continuation lines use `│   `.
- AC2: each status renders exactly its glyph (done ✅, active 🟢, waiting ⬜, blocked ⛔)
  next to the quest's text label.
- AC3: with color disabled, the output contains no ANSI escape bytes; with color enabled,
  the same render plus color codes — glyphs and tree identical.
- AC4: rendering the same rows twice yields byte-identical output.

### Source

TOB-18 (Leif, pi chat 01a26571 line 1156, merged via #135): the orchestrator's
hand-rendered quest board — tree characters, status glyphs, glanceable, rebuilt fresh
from the ledger — is the bar for tob's own terminal output.

### Acceptance Criteria

- AC1: a quest-list fixture with nested subquests renders `├──` for every row except the
  last child of its parent, which renders `└──`; continuation lines use `│   `.
- AC2: each status renders exactly its glyph (done ✅, active 🟢, waiting ⬜, blocked ⛔)
  next to the quest's text label.
- AC3: with color disabled, the output contains no ANSI escape bytes; with color enabled,
  the same render plus color codes — glyphs and tree identical.
- AC4: rendering the same rows twice yields byte-identical output.

### Source

TOB-18 (Leif, pi chat 01a26571 line 1156, merged via #135): the orchestrator's
hand-rendered quest board — tree characters, status glyphs, glanceable, rebuilt fresh
from the ledger — is the bar for tob's own terminal output.

### Acceptance Criteria

- AC1: a quest-list fixture with nested subquests renders `├──` for every row except the
  last child of its parent, which renders `└──`; continuation lines use `│   `.
- AC2: each status renders exactly its glyph (done ✅, active 🟢, waiting ⬜, blocked ⛔)
  next to the quest's text label.
- AC3: with color disabled, the output contains no ANSI escape bytes; with color enabled,
  the same render plus color codes — glyphs and tree identical.
- AC4: rendering the same rows twice yields byte-identical output.

### Source

TOB-18 (Leif, pi chat 01a26571 line 1156, merged via #135): the orchestrator's
hand-rendered quest board — tree characters, status glyphs, glanceable, rebuilt fresh
from the ledger — is the bar for tob's own terminal output.

### Acceptance Criteria

- AC1: a quest-list fixture with nested subquests renders `├──` for every row except the
  last child of its parent, which renders `└──`; continuation lines use `│   `.
- AC2: each status renders exactly its glyph (done ✅, active 🟢, waiting ⬜, blocked ⛔)
  next to the quest's text label.
- AC3: with color disabled, the output contains no ANSI escape bytes; with color enabled,
  the same render plus color codes — glyphs and tree identical.
- AC4: rendering the same rows twice yields byte-identical output.

### Source

TOB-18 (Leif, pi chat 01a26571 line 1156, merged via #135): the orchestrator's
hand-rendered quest board — tree characters, status glyphs, glanceable, rebuilt fresh
from the ledger — is the bar for tob's own terminal output.

### Acceptance Criteria

- AC1: a quest-list fixture with nested subquests renders `├──` for every row except the
  last child of its parent, which renders `└──`; continuation lines use `│   `.
- AC2: each status renders exactly its glyph (done ✅, active 🟢, waiting ⬜, blocked ⛔)
  next to the quest's text label.
- AC3: with color disabled, the output contains no ANSI escape bytes; with color enabled,
  the same render plus color codes — glyphs and tree identical.
- AC4: rendering the same rows twice yields byte-identical output.

### Source

TOB-18 (Leif, pi chat 01a26571 line 1156, merged via #135): the orchestrator's
hand-rendered quest board — tree characters, status glyphs, glanceable, rebuilt fresh
from the ledger — is the bar for tob's own terminal output.

### Acceptance Criteria

- AC1: a quest-list fixture with nested subquests renders `├──` for every row except the
  last child of its parent, which renders `└──`; continuation lines use `│   `.
- AC2: each status renders exactly its glyph (done ✅, active 🟢, waiting ⬜, blocked ⛔)
  next to the quest's text label.
- AC3: with color disabled, the output contains no ANSI escape bytes; with color enabled,
  the same render plus color codes — glyphs and tree identical.
- AC4: rendering the same rows twice yields byte-identical output.

### Source

TOB-18 (Leif, pi chat 01a26571 line 1156, merged via #135): the orchestrator's
hand-rendered quest board — tree characters, status glyphs, glanceable, rebuilt fresh
from the ledger — is the bar for tob's own terminal output.

### Acceptance Criteria

- AC1: a quest-list fixture with nested subquests renders `├──` for every row except the
  last child of its parent, which renders `└──`; continuation lines use `│   `.
- AC2: each status renders exactly its glyph (done ✅, active 🟢, waiting ⬜, blocked ⛔)
  next to the quest's text label.
- AC3: with color disabled, the output contains no ANSI escape bytes; with color enabled,
  the same render plus color codes — glyphs and tree identical.
- AC4: rendering the same rows twice yields byte-identical output.

### Source

TOB-18 (Leif, pi chat 01a26571 line 1156, merged via #135): the orchestrator's
hand-rendered quest board — tree characters, status glyphs, glanceable, rebuilt fresh
from the ledger — is the bar for tob's own terminal output.

### REQ-core-board-2

The renderer SHALL emit ANSI color only when the caller requests it; the no-color render
SHALL keep the same glyphs and tree structure with no escape sequences.


### Acceptance Criteria

- AC1: the no-color render of any fixture contains zero ANSI escape bytes and the color render of the same fixture differs only by escape codes.
- AC2: each status renders exactly its glyph (done ✅, active 🟢, waiting ⬜, blocked ⛔)
  next to the quest's text label.
- AC3: with color disabled, the output contains no ANSI escape bytes; with color enabled,
  the same render plus color codes — glyphs and tree identical.
- AC4: rendering the same rows twice yields byte-identical output.

### Source

House rule from the board-UI work: never color-only; a plain terminal loses decoration,
not meaning.

### Acceptance Criteria

- AC1: the no-color render of any fixture contains zero ANSI escape bytes and the color render of the same fixture differs only by escape codes.
- AC2: each status renders exactly its glyph (done ✅, active 🟢, waiting ⬜, blocked ⛔)
  next to the quest's text label.
- AC3: with color disabled, the output contains no ANSI escape bytes; with color enabled,
  the same render plus color codes — glyphs and tree identical.
- AC4: rendering the same rows twice yields byte-identical output.

### Source

House rule from the board-UI work: never color-only; a plain terminal loses decoration,
not meaning.

### Acceptance Criteria

- AC1: the no-color render of any fixture contains zero ANSI escape bytes and the color render of the same fixture differs only by escape codes.
- AC2: each status renders exactly its glyph (done ✅, active 🟢, waiting ⬜, blocked ⛔)
  next to the quest's text label.
- AC3: with color disabled, the output contains no ANSI escape bytes; with color enabled,
  the same render plus color codes — glyphs and tree identical.
- AC4: rendering the same rows twice yields byte-identical output.

### Source

House rule from the board-UI work: never color-only; a plain terminal loses decoration,
not meaning.

### Acceptance Criteria

- AC1: the no-color render of any fixture contains zero ANSI escape bytes and the color render of the same fixture differs only by escape codes.
- AC2: each status renders exactly its glyph (done ✅, active 🟢, waiting ⬜, blocked ⛔)
  next to the quest's text label.
- AC3: with color disabled, the output contains no ANSI escape bytes; with color enabled,
  the same render plus color codes — glyphs and tree identical.
- AC4: rendering the same rows twice yields byte-identical output.

### Source

House rule from the board-UI work: never color-only; a plain terminal loses decoration,
not meaning.

### Acceptance Criteria

- AC1: the no-color render of any fixture contains zero ANSI escape bytes and the color render of the same fixture differs only by escape codes.
- AC2: each status renders exactly its glyph (done ✅, active 🟢, waiting ⬜, blocked ⛔)
  next to the quest's text label.
- AC3: with color disabled, the output contains no ANSI escape bytes; with color enabled,
  the same render plus color codes — glyphs and tree identical.
- AC4: rendering the same rows twice yields byte-identical output.

### Source

House rule from the board-UI work: never color-only; a plain terminal loses decoration,
not meaning.

### Acceptance Criteria

- AC1: the no-color render of any fixture contains zero ANSI escape bytes and the color render of the same fixture differs only by escape codes.
- AC2: each status renders exactly its glyph (done ✅, active 🟢, waiting ⬜, blocked ⛔)
  next to the quest's text label.
- AC3: with color disabled, the output contains no ANSI escape bytes; with color enabled,
  the same render plus color codes — glyphs and tree identical.
- AC4: rendering the same rows twice yields byte-identical output.

### Source

House rule from the board-UI work: never color-only; a plain terminal loses decoration,
not meaning.

### Acceptance Criteria

- AC1: the no-color render of any fixture contains zero ANSI escape bytes and the color render of the same fixture differs only by escape codes.
- AC2: each status renders exactly its glyph (done ✅, active 🟢, waiting ⬜, blocked ⛔)
  next to the quest's text label.
- AC3: with color disabled, the output contains no ANSI escape bytes; with color enabled,
  the same render plus color codes — glyphs and tree identical.
- AC4: rendering the same rows twice yields byte-identical output.

### Source

House rule from the board-UI work: never color-only; a plain terminal loses decoration,
not meaning.

### Acceptance Criteria

- AC1: the no-color render of any fixture contains zero ANSI escape bytes and the color render of the same fixture differs only by escape codes.
- AC2: each status renders exactly its glyph (done ✅, active 🟢, waiting ⬜, blocked ⛔)
  next to the quest's text label.
- AC3: with color disabled, the output contains no ANSI escape bytes; with color enabled,
  the same render plus color codes — glyphs and tree identical.
- AC4: rendering the same rows twice yields byte-identical output.

### Source

House rule from the board-UI work: never color-only; a plain terminal loses decoration,
not meaning.

### Acceptance Criteria

- AC1: the no-color render of any fixture contains zero ANSI escape bytes and the color render of the same fixture differs only by escape codes.
- AC2: each status renders exactly its glyph (done ✅, active 🟢, waiting ⬜, blocked ⛔)
  next to the quest's text label.
- AC3: with color disabled, the output contains no ANSI escape bytes; with color enabled,
  the same render plus color codes — glyphs and tree identical.
- AC4: rendering the same rows twice yields byte-identical output.

### Source

House rule from the board-UI work: never color-only; a plain terminal loses decoration,
not meaning.

### Acceptance Criteria

- AC1: the no-color render of any fixture contains zero ANSI escape bytes and the color render of the same fixture differs only by escape codes.
- AC2: each status renders exactly its glyph (done ✅, active 🟢, waiting ⬜, blocked ⛔)
  next to the quest's text label.
- AC3: with color disabled, the output contains no ANSI escape bytes; with color enabled,
  the same render plus color codes — glyphs and tree identical.
- AC4: rendering the same rows twice yields byte-identical output.

### Source

House rule from the board-UI work: never color-only; a plain terminal loses decoration,
not meaning.

### Acceptance Criteria

- AC1: the no-color render of any fixture contains zero ANSI escape bytes and the color render of the same fixture differs only by escape codes.
- AC2: each status renders exactly its glyph (done ✅, active 🟢, waiting ⬜, blocked ⛔)
  next to the quest's text label.
- AC3: with color disabled, the output contains no ANSI escape bytes; with color enabled,
  the same render plus color codes — glyphs and tree identical.
- AC4: rendering the same rows twice yields byte-identical output.

### Source

House rule from the board-UI work: never color-only; a plain terminal loses decoration,
not meaning.

### Acceptance Criteria

- AC1: the no-color render of any fixture contains zero ANSI escape bytes and the color render of the same fixture differs only by escape codes.
- AC2: each status renders exactly its glyph (done ✅, active 🟢, waiting ⬜, blocked ⛔)
  next to the quest's text label.
- AC3: with color disabled, the output contains no ANSI escape bytes; with color enabled,
  the same render plus color codes — glyphs and tree identical.
- AC4: rendering the same rows twice yields byte-identical output.

### Source

House rule from the board-UI work: never color-only; a plain terminal loses decoration,
not meaning.

### Acceptance Criteria

- AC1: the no-color render of any fixture contains zero ANSI escape bytes and the color render of the same fixture differs only by escape codes.
- AC2: each status renders exactly its glyph (done ✅, active 🟢, waiting ⬜, blocked ⛔)
  next to the quest's text label.
- AC3: with color disabled, the output contains no ANSI escape bytes; with color enabled,
  the same render plus color codes — glyphs and tree identical.
- AC4: rendering the same rows twice yields byte-identical output.

### Source

House rule from the board-UI work: never color-only; a plain terminal loses decoration,
not meaning.

### Acceptance Criteria

- AC1: the no-color render of any fixture contains zero ANSI escape bytes and the color render of the same fixture differs only by escape codes.
- AC2: each status renders exactly its glyph (done ✅, active 🟢, waiting ⬜, blocked ⛔)
  next to the quest's text label.
- AC3: with color disabled, the output contains no ANSI escape bytes; with color enabled,
  the same render plus color codes — glyphs and tree identical.
- AC4: rendering the same rows twice yields byte-identical output.

### Source

House rule from the board-UI work: never color-only; a plain terminal loses decoration,
not meaning.

### Acceptance Criteria

- AC1: the no-color render of any fixture contains zero ANSI escape bytes and the color render of the same fixture differs only by escape codes.
- AC2: each status renders exactly its glyph (done ✅, active 🟢, waiting ⬜, blocked ⛔)
  next to the quest's text label.
- AC3: with color disabled, the output contains no ANSI escape bytes; with color enabled,
  the same render plus color codes — glyphs and tree identical.
- AC4: rendering the same rows twice yields byte-identical output.

### Source

House rule from the board-UI work: never color-only; a plain terminal loses decoration,
not meaning.

### Acceptance Criteria

- AC1: the no-color render of any fixture contains zero ANSI escape bytes and the color render of the same fixture differs only by escape codes.
- AC2: each status renders exactly its glyph (done ✅, active 🟢, waiting ⬜, blocked ⛔)
  next to the quest's text label.
- AC3: with color disabled, the output contains no ANSI escape bytes; with color enabled,
  the same render plus color codes — glyphs and tree identical.
- AC4: rendering the same rows twice yields byte-identical output.

### Source

House rule from the board-UI work: never color-only; a plain terminal loses decoration,
not meaning.

### REQ-core-board-3

The board renderer SHALL be a pure function over structured rows: identical input SHALL
produce identical output bytes, and it SHALL perform no file, environment, or terminal
I/O.

### Acceptance Criteria

- AC1: rendering the same rows twice yields byte-identical output.
- AC2: the renderer module references no file handles, environment lookups, or terminal
  state (code-review check on Sources/TobKit/BoardRenderer.swift).

### Source

Renderer shared by quest list, agent status and the dashboard quests card (q-18 line);
purity is what makes one vocabulary safe to reuse.

### Acceptance Criteria

- AC1: rendering the same rows twice yields byte-identical output.
- AC2: the renderer module references no file handles, environment lookups, or terminal
  state (code-review check on Sources/TobKit/BoardRenderer.swift).

### Source

Renderer shared by quest list, agent status and the dashboard quests card (q-18 line);
purity is what makes one vocabulary safe to reuse.

### Acceptance Criteria

- AC1: rendering the same rows twice yields byte-identical output.
- AC2: the renderer module references no file handles, environment lookups, or terminal
  state (code-review check on Sources/TobKit/BoardRenderer.swift).

### Source

Renderer shared by quest list, agent status and the dashboard quests card (q-18 line);
purity is what makes one vocabulary safe to reuse.

### Acceptance Criteria

- AC1: rendering the same rows twice yields byte-identical output.
- AC2: the renderer module references no file handles, environment lookups, or terminal
  state (code-review check on Sources/TobKit/BoardRenderer.swift).

### Source

Renderer shared by quest list, agent status and the dashboard quests card (q-18 line);
purity is what makes one vocabulary safe to reuse.

### Acceptance Criteria

- AC1: rendering the same rows twice yields byte-identical output.
- AC2: the renderer module references no file handles, environment lookups, or terminal
  state (code-review check on Sources/TobKit/BoardRenderer.swift).

### Source

Renderer shared by quest list, agent status and the dashboard quests card (q-18 line);
purity is what makes one vocabulary safe to reuse.

### Acceptance Criteria

- AC1: rendering the same rows twice yields byte-identical output.
- AC2: the renderer module references no file handles, environment lookups, or terminal
  state (code-review check on Sources/TobKit/BoardRenderer.swift).

### Source

Renderer shared by quest list, agent status and the dashboard quests card (q-18 line);
purity is what makes one vocabulary safe to reuse.

### Acceptance Criteria

- AC1: rendering the same rows twice yields byte-identical output.
- AC2: the renderer module references no file handles, environment lookups, or terminal
  state (code-review check on Sources/TobKit/BoardRenderer.swift).

### Source

Renderer shared by quest list, agent status and the dashboard quests card (q-18 line);
purity is what makes one vocabulary safe to reuse.

### Acceptance Criteria

- AC1: rendering the same rows twice yields byte-identical output.
- AC2: the renderer module references no file handles, environment lookups, or terminal
  state (code-review check on Sources/TobKit/BoardRenderer.swift).

### Source

Renderer shared by quest list, agent status and the dashboard quests card (q-18 line);
purity is what makes one vocabulary safe to reuse.

### Acceptance Criteria

- AC1: rendering the same rows twice yields byte-identical output.
- AC2: the renderer module references no file handles, environment lookups, or terminal
  state (code-review check on Sources/TobKit/BoardRenderer.swift).

### Source

Renderer shared by quest list, agent status and the dashboard quests card (q-18 line);
purity is what makes one vocabulary safe to reuse.

### Acceptance Criteria

- AC1: rendering the same rows twice yields byte-identical output.
- AC2: the renderer module references no file handles, environment lookups, or terminal
  state (code-review check on Sources/TobKit/BoardRenderer.swift).

### Source

Renderer shared by quest list, agent status and the dashboard quests card (q-18 line);
purity is what makes one vocabulary safe to reuse.

### Acceptance Criteria

- AC1: rendering the same rows twice yields byte-identical output.
- AC2: the renderer module references no file handles, environment lookups, or terminal
  state (code-review check on Sources/TobKit/BoardRenderer.swift).

### Source

Renderer shared by quest list, agent status and the dashboard quests card (q-18 line);
purity is what makes one vocabulary safe to reuse.

### Acceptance Criteria

- AC1: rendering the same rows twice yields byte-identical output.
- AC2: the renderer module references no file handles, environment lookups, or terminal
  state (code-review check on Sources/TobKit/BoardRenderer.swift).

### Source

Renderer shared by quest list, agent status and the dashboard quests card (q-18 line);
purity is what makes one vocabulary safe to reuse.

### Acceptance Criteria

- AC1: rendering the same rows twice yields byte-identical output.
- AC2: the renderer module references no file handles, environment lookups, or terminal
  state (code-review check on Sources/TobKit/BoardRenderer.swift).

### Source

Renderer shared by quest list, agent status and the dashboard quests card (q-18 line);
purity is what makes one vocabulary safe to reuse.

### Acceptance Criteria

- AC1: rendering the same rows twice yields byte-identical output.
- AC2: the renderer module references no file handles, environment lookups, or terminal
  state (code-review check on Sources/TobKit/BoardRenderer.swift).

### Source

Renderer shared by quest list, agent status and the dashboard quests card (q-18 line);
purity is what makes one vocabulary safe to reuse.

### Acceptance Criteria

- AC1: rendering the same rows twice yields byte-identical output.
- AC2: the renderer module references no file handles, environment lookups, or terminal
  state (code-review check on Sources/TobKit/BoardRenderer.swift).

### Source

Renderer shared by quest list, agent status and the dashboard quests card (q-18 line);
purity is what makes one vocabulary safe to reuse.

### Acceptance Criteria

- AC1: rendering the same rows twice yields byte-identical output.
- AC2: the renderer module references no file handles, environment lookups, or terminal
  state (code-review check on Sources/TobKit/BoardRenderer.swift).

### Source

Renderer shared by quest list, agent status and the dashboard quests card (q-18 line);
purity is what makes one vocabulary safe to reuse.

