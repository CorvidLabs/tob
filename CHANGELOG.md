# Changelog

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the versions follow [Semantic Versioning](https://semver.org/).

## [Unreleased]

## [0.7.0] - 2026-12-18

### Removed
- **the raw `hc` passthrough — `tob hc` is gone** (TOB-15, #158). The side
  door forwarded every argument to the `hc` binary: unrecorded, uncapped and
  ungated. The q-14-2 native verbs now cover the seat loop, the report channel
  and the task family, so `struct Hc` and its registration are gone: `hc` no
  longer renders in `tob --help` and the registered tree no longer parses it.
  An invocation that still names `hc` — including `tob hc -- --help` and a
  seat claim before it — is answered at the entry point with one plain line on
  stderr pointing at the verb family that replaced it (`tob agent`, `tob
  task`, `tob harness run`) and exit 1; stdout stays clean, nothing is
  forwarded, and no XP is paid. The refusal is the migration path while docs,
  scripts and house tooling outside this repo still cite `tob hc`. The `hc`
  binary stays installed: it drives tob's herdr backend (the default harness),
  and the surfaces that remain on it — `hc attach` (human takeover), `hc keys`
  (trust dialogs), the remote and admin surfaces — run on `hc` directly, never
  through tob. `tob guide models` teaches `tob harness run <seat>` per roster
  member plus the retirement line. README, docs/AGENTS.md, docs/MODELS.md,
  the harness and party design docs and the orchestrator template moved off
  `tob hc`; declared residue (`scripts/live-suite.sh`'s herdr leg, fledge.toml's
  `[tasks.hc]` lane) is named for the orchestrator. Specs: REQ-core-11
  removed; REQ-core-1/9/14 modified — applied by SpecSync on approval, never
  by hand.
- **the duplicate `/context` Pi extension** (TOB-22) — `pi-extensions/
  context-usage.ts` is gone and `fledge run install` now copies only `tob.ts`
  and `omlx-status.ts` into `~/.pi/agent/extensions/`. Pi's `/context` comes
  from the user-installed `pi-context-view` package; the repo no longer ships
  a second one (REQ-pi-7 removed from the `pi` spec).
- **the `chars/4` token estimate in the benchmark tools** (#144) — a server
  that reports no usage now prints `usage: not reported by server` and the
  tool exits 1 instead of printing a number it invented (REQ-omlx-11, TOB-4).
- **the unused `AppState` dependency** (#147).

### Added
- **`tob update` — self-update with SHA-256 verification** (q-19, TOB-19,
  #154). Downloads the release asset from the tag-pinned channel, verifies its
  SHA-256, checks the payload is a regular arm64 Mach-O file, and installs
  into the user's local bin directory, keeping the outgoing binary as
  `tob.prev` so a bad release is survivable. An update must be strictly newer:
  a retracted or rolled-back release refuses with a plain message naming both
  versions, and `--force` is the one way past. A passive daily check reads a
  cached stamp (a fresh stamp means no network call at all) and rides a
  non-blocking hint on stderr only on a confirmed newer release; the hint
  never self-installs. `tob guide chough` and `tob onboard` now teach the
  chough-first session rule, so a machine that only installed the CLI learns
  the cycle from it.
- **Native verbs for seat observation and control** (q-14-2, TOB-15, #157):
  `tob agent <name> read [--lines N]`, `wait [--timeout S]`, `interrupt` and
  `rm`, plus `tob agent <name> send --address <t>` — the report channel: one
  send and settle against a named live session, never the spawn-if-needed leg,
  so a report can no longer duplicate the seat's session. The `tob task`
  family (`run`, `read`, `wait`, `stop`, `rm`) covers the one-off non-seat
  command runs that used to go through the raw passthrough; `task run` honors
  the same `[agents] max_live` cap (fail closed, refused before the writer
  guard is claimed) and the same one-writer-per-checkout guard as `tob harness
  run`. XP hooks pay for task-run/task-stop/agent-interrupt/agent-rm and
  `usage:harness-run:<seat>`. Rune-bound seats refuse the turn-level verbs
  plainly and name the daemon surface that answers.
- **The board renderer and the board vocabulary** (TOB-18): `BoardRenderer`
  (#148) is a pure function over structured rows — the same rows always render
  to the same bytes — with one status glyph per status (done ✅, active 🟢,
  waiting ⬜, blocked ⛔) and tree alignment. `tob quest list` renders the
  quest ledger through it (#148), the agent surfaces adopt the same glyph +
  label vocabulary (#150, REQ-core-board-4), and the dashboard grows a Quests
  card rendering the same ledger through the same seam (#152, REQ-dashboard-6,
  absent when the ledger is empty). Every row keeps its status word beside the
  glyph — the glyph decorates the status, it does not replace it — and ANSI
  color is decoration only, on a terminal, with `NO_COLOR` turning it off.
- **Dashboard cards**: Throughput — the day's total completion tokens and
  weighted average generation speed per recorded day, newest 14 (#132,
  REQ-dashboard-4, q-13-2; weighting the day's summed tokens over summed
  generation seconds, so a short intern row cannot outvote a long orchestrator
  row); Party — each seated character's level and XP toward the next level
  beside every model's completion tokens and generation tok/s, from the same
  `CharacterCompute` sources as the agent-status panel, with no second XP
  formula (#141, REQ-dashboard-5, q-13-4); Daemon runs — the bounded run
  history (#121, q-9). Each degrades like every other source: a missing or
  unreadable input means no card, never an error, and every number is text —
  nothing is conveyed by color alone.
- **`tob omlx usage`** (q-13-1, REQ-omlx-10, #130) — records the local oMLX
  usage report as daily history: one JSON row per (day, model) in
  `~/.local/share/tob/usage/daily.jsonl` (`$TOB_USAGE` overrides). Idempotent
  per day, integer counts, a field the server omits recorded as `0` never
  invented, and it never calls the credential-bearing `/admin/api/stats`.
- **`tob up`** (REQ-core-60, TOB-11/TOB-13, #113) — the one-command boot for
  the self-driving Mac: the daemon's launchd keepalive, the dashboard
  LaunchAgent and a readiness summary. Idempotent plist writes; the dry-run is
  hermetic (it skips the real installs); the second run reports both agents
  "already installed" and rewrites nothing (#119).
- **Control plane slice 1** (q-12, REQ-core-62, #122) — `tob agents` live
  view (daemon rune sessions + herdr terminals, independent honest
  degradation) and the `[agents] max_live` concurrency cap enforced at
  `tob harness run`, failing closed: an unavailable source makes the live
  count unknown and the run refuses, naming the cap and each dead source.
- **Morning lessons** (q-20, TOB-20, #155) — the morning sweep emits a
  "process lessons in force" block: one rule line per open
  process-classification bug (symptom and expected behavior — the detection
  rule, not the story) and one line per `learned` journal post from the
  trailing week. Malformed inputs are skipped, never a crash; absent inputs
  mean an absent block.
- **Leif's XP change** (#124, REQ-core-26/38/41) — the classic big level
  curve (RPG-style exponential thresholds, cap 99) by default, four weighted
  XP sources in `xp.toml` (requests, tokens-per-second, confidence, tob-use),
  confidence-scaled change awards that never reprice history, and the shipped
  seat name map.
- **Daemon depth**: real run times, slot records and in-flight visibility
  (#114, q-3 finding 1); the job terminal is killed after the run settles so
  jobs become repeatable (#126, REQ-daemon-8); a bounded run history (cap 50)
  in `daemon-state.json` with `tob daemon status` rendering the five newest
  (#120, q-10) — a state file with no `history` key decodes as empty history
  rather than classifying corrupt, because a corrupt state re-fires every
  daily job.
- **Party session selector**: picks the nearest start within the 5s skew
  window instead of an arbitrary one (#123, q-8, Grok round 5 fix).
- **CI**: the suite runs on a hosted Ubuntu runner (#145) beside the Mac job,
  and CI runs on a hosted Mac (#142).

### Changed
- **CLI latency at the floor** (TOB-23, #149, the autoresearch arc) —
  `tob omlx status` gathers run concurrently (`async let`); `serviceState`
  uses `launchctl print` instead of `brew services list`; the oMLX client
  lazy-memoizes its API key and warms one transport; live clients use a
  minimal `URLSessionConfiguration` (no cache/cookies) and a raw POSIX-socket
  HTTP GET for plain-http oMLX calls; EINTR retries and honest throws replace
  the fatalError. In the latency harness `tob omlx status` went from ~777 ms
  to ~26 ms and the help/guide/env/vault paths sit at the ~11 ms floor; every
  step kept the suite green.
- **Docs accuracy** — README command-surface fixes from a triple-check
  (#153); Herdr is named as a download at herdr.dev with rune the fallback
  (#146); a stranger-facing note on what a clone can and cannot do (#140);
  this machine's name and hardware fingerprint removed from the tip (#137);
  the README says plainly that main is macOS and Linux is not on this branch
  (#143).
- **The benchmark tools run against oMLX and report the server's numbers**
  (#144, REQ-omlx-11, issue #18, q-17) — `tools/bench_cli.py`,
  `bench_models.py` and `bench_tok.py` moved off the retired Ollama API to
  oMLX's OpenAI-compatible endpoint with `--base-url`/`--api-key-env`
  overrides. `bench_cli.py` used to throw the parsed `usage` block away (no
  tokens, no tok/s at all); the tok/s was completion tokens over the whole
  request including connect and queueing; the model list was a hardcoded name.
  Now the task and speed lines print the server's own measurement (labelled
  `server`, with the client's first-content-delta interval as the labelled
  `measured` fallback), `--all` benches what `GET /v1/models` reports, and a
  stream that carries no content is a failure with the cause named. Measured
  against the live server this matters: a client-side interval read 4100 tok/s
  for GLM's 75-token reply where the server reported 72.67 tok/s.
- **`tob agent status` provenance and XP honesty** (q-5, q-3 finding 4,
  #116) — the roster provenance line names a seated character that really has
  a scorecard (or says none does, naming the path it looked for) instead of
  printing `computed from  (0 rows)` beside a real ledger; scorecard and
  ledger are separate clauses, so one source's row count can no longer be read
  as the other's; ledger rows whose actor is off the roster are counted and
  named instead of dropped silently; the default scorecard is one file per
  seated character under `docs/evidence/`.
- **The empty-roster pointer names the seats path actually resolved**
  (REQ-core-27, #127) — with `TOB_SEATS`/`TOB_CONFIG_HOME` overriding the
  path, the pointer used to name the hard-coded default while the roster load
  read the overridden file; it now names the resolved path, and degrades to
  ASCII under a non-UTF-8 terminal or `--ascii` (the #129 leak fix made the
  empty case real).
- **Grok external-audit follow-ups** — the runner-policy guard is YAML-real
  two-phase (#111); remote reusable calls fail closed and nested trust blocks
  (#112); the trust dialog's live shape exits 9 with REQ-core-54 restored and
  unknown seats refused (#109); the docs seat sweep landed with a resolvable
  default scorecard (#110); quest worker wording names any configured
  seats-config seat (REQ-core-18, #118); party tok/s is per terminal, never a
  borrowed newest-file rate (q-3 finding 3, #115).
- **specs**: the `omlx` spec owns the Omlx command and client sources; the
  duplicate ownership that made unscoped `specsync check` fail is gone (#151).

### Fixed
- **daemon: a seat's still-live session is reaped under its spawn name before
  spawning** (REQ-daemon-reap-1, DAEMON-9/DAEMON-10, #156) — the fixed spawn
  name `tob-<seat>` collided with a still-live prior session (`name_taken`),
  so every later scheduled slot for that seat errored spawn-failed (the
  bonsai/weekly-facts errors since 2026-12-10). The daemon now reaps its
  seat's stale live session before spawning; a reap failure settles the slot
  as error with the sanitized reason.
- **single-owner child reaping — `swift test` exits promptly** (#158, the
  Linux CI wedge) — the defers now reap through `terminateAndReap` (SIGTERM,
  then SIGKILL +5s), never an `isRunning` poll: Foundation's `Process` waiting
  is itself a trap (`isRunning` polls `waitpid(WNOHANG)` and can reap the
  child out from under the record read), and on Linux corelibs Foundation the
  spawn monitor races our `waitpid`, so the ECHILD branch settles before
  reading Foundation's record. A zombie child holding a pipe write-end no
  longer leaves the suite's log silent for 12.5 minutes after the last test.
  `testTerminateAndReapLeavesNoOrphanChild` is red against the bare
  `terminate()` the old defers used and green with the reap.
- **`tob up` is registered and the dashboard agent is idempotent** (#119) —
  #113 built `UpCommand` but never added it to Tob's subcommands, so `tob up`
  died with "Unexpected argument" while all 674 tests called `UpRun.boot()`
  directly; the live second run re-bootstrapped the dashboard every time.
  Surface pin: `TobSurface` must expose `up`.
- **Test isolation: `withEnv` restores the exact prior environment** (#129) —
  the `[String: String?]` helper dropped unset names, leaking every test's
  `TOB_SEATS`/`TOB_CONFIG_HOME`/`LC_ALL` into every later test; the suite
  passed only on a lucky key order. All five copies now remember the names
  that were unset and remove them on the way out; two pins are red against the
  old helper.
- **The release workflow creates the release object when missing** (#108,
  REQ-ci-3) — a tag push alone now publishes: the workflow creates the GitHub
  release when absent (the v0.6.0 run failed exactly there with "release not
  found"), then uploads the tar.gz and its SHA-256; an already-uploaded asset
  still fails visibly rather than silently overwriting.

## [0.6.0] - 2026-12-09

### Added
- **team-roster-as-config** — the model team roster lives in `team.toml` in
  the tob config directory (shipped default: GLM-5.3-Flash-oQ4e-mtp,
  Qwen4-35B-A3B-oQ6e-mtp, Ternary-Bonsai-2.5-27B-mlx-2bit). `tob guide
  models`, `tob env`, the dashboard and `tob onboard` render from the loaded
  roster; a missing file renders the shipped default, a malformed file
  refuses loudly, and an unserved model renders marked `(unseated)`. Seat
  swaps are config edits, never code changes. `herdr-templates/` mirrors the
  machine's live template set. (REQ-core-52/54, REQ-dashboard-1, REQ-quest-1;
  approved and shipped through the SpecSync lifecycle, Bonsai-reviewed.)

### Fixed
- **docs: front-door retired-seat sweep** — `README.md` and `docs/OMLX.md` no
  longer seat Flint, Qwen3.8, or DeepSeek in present tense: the quickstart ids,
  the roster example (now `team.toml` `[[member]]` format), the launch examples
  and the orchestra paragraph name the served team (GLM-5.3-Flash-oQ4e-mtp,
  Qwen4-35B-A3B-oQ6e-mtp, Ternary-Bonsai-2.5-27B-mlx-2bit). Found by Grok's
  read-only dogfood round 2.
- **docs: honest install note** — the README no longer claims the repo is
  public; the curl line is described as working once the repo goes public,
  with authenticated fetch / build-from-source named for the private interim.

## [0.5.1] - 2026-12-05

### Fixed
- **providers: inline-table model rows parse** — the natural TOML form
  `[providers.<key>.models]` with `"id" = { context_window = n, max_tokens = n }`
  rows (the form docs/DESIGN-provider-layer.md §3 and §8.1 already show, and
  the one a hand-written real config used) was refused by the slice-1 parser;
  both it and the `[providers.<key>.models."<id>"]` subtable form parse now.
  Duplicate model ids (inline/inline and inline/subtable) refuse loudly;
  repeated keys inside an inline row refuse (TOML error semantics); missing
  fields and unknown keys refuse naming the key (TOB-6). The v0.5.0 release
  binary's first real-world parse caught this. 34 provider cases, 518 total,
  0 failures.

## [0.5.0] - 2026-12-05

### Added
- **Provider registry slice 1** (REQ-core-50): `ProviderRegistry` reads and
  validates `~/.config/tob/providers.toml` (name/table-key agreement,
  duplicate refusal, unknown-key refusal, origin-namespaced key refs,
  loopback-only plain http) and resolves profiles by explicit name;
  `tob providers list` (config-only, never the Keychain, stable `--json`)
  and `tob providers test <name>` with the council-pinned probe rules —
  5-second timeout, cross-origin redirects refused (a credential never
  leaves its origin), the `/health` pre-probe only for the built-in omlx
  profile, keyless profiles send no Authorization header, ok = 2xx plus
  every profile model id present, 401 bodies never printed. 28
  URLProtocol-fake tests. Additive slice: the shared Pi registry, `tob omlx
  status` and every Herdr template stay authoritative.

### Changed
- **Council composition**: the advisor seats are the active ones (local
  seats + grok); astra (GPT) and fable (Claude) are retired as of
  2026-12-04 (REQ-core-45) — their templates and seats are removed, their
  character rows stay as history marked retired.
- **The file-split batch is complete** (REQ-core-46..49): Tob.swift →
  nine `Sources/tob/Commands/` files; ComfyUI.swift → six files; Character
  .swift → core + scorecard + profile; RuneParsers → four files;
  RuneSession → session + pending-send. The lint breach allowlist is
  **empty** — every file in the repo is under the 800-line / complexity-15
  ceilings and any new breach fails CI.
- **docs/DESIGN-provider-layer.md §12** amended per the 2026-12-04
  three-family council round (qwen38 + glm53 + grok, READY-WITH-CHANGES).

## [0.4.1] - 2026-12-03

### Added
- **`tob onboard` — the stranger-first surface** (REQ-core-43/44): a fresh
  Apple-silicon Mac with a local model server reaches a working seated party
  in under five minutes — doctor checks, seats config written with an
  interactive approval (a visible ask; `--yes` takes the defaults), a first
  real quest through the real backend, the first witnessed XP row proven by
  `tob ledger verify`, and an end-of-pass summary naming every artifact and
  the elapsed time. Live run proven: 60.5s against the 300s budget.
- **Help/usage/error hints generated from the registered command surface**
  (REQ-core-44): the help tree, per-command usage and every error hint derive
  from the ArgumentParser definitions, so documentation cannot drift from
  behavior; hand-editing rendered help text is a review-blocking finding.
- **Astra, Fable and Grok are real characters** (REQ-core-45): persona
  advisor templates (identity + review philosophy, model-authored,
  human-reviewed), profiles in the model team, and council memory — round
  two remembers round one, capped at 10 rounds with one honest accumulated
  rollup line; the advisor panel log shows their latest delivered verdict
  from the real ledger.
- **qwen38/glm53 scorecard backfill**: real graded evidence rows so their
  panels show earned skill bars.

### Fixed
- **The usage pay site derives the work item from the parsed
  ArgumentParser command structure** (REQ-core-41, fable's round-5 finding):
  verb and target come from the parse at the paying entry points, never from
  re-scanning argv; boolean/value flags in any position cannot change the
  keyed work item (flag-position matrix across agent/image/omlx verbs).
- The party-status sampler renders an active seat with a GPU-only scrape as
  `unknown`, never a false `idle`; `tok/s` parsing anchors on the unit
  ("retry in ~2m" is not 2 tok/s); the k multiplier applies to context
  tokens (19k = 19000).
- The onboard TTY check reads the isatty convention correctly (a real
  terminal gets the ask); an unknown `--quest` refuses naming the id; a
  launch-wait failure refuses honestly instead of escaping raw.

### Records
- Three SpecSync changes archived (characters, stranger-first surface,
  pay site), each scoped-review-passed with Leif's verbatim gates recorded.
- The rune Swift port stages 1-4b reviewed (astra + fable verdict READY;
  the council's maiden-round design catches implemented); landed for the
  next release.

## [0.4.0] - 2026-11-29

### Added
- **Agents earn XP for correct tob usage** (usage-xp-1): `tob --as <seat>` (or
  `TOB_AS`) pays the claimed character 2xp per witnessed writing command
  (`quest log/done/...`, `party cast`, `ledger ci-sync`, `image generate`,
  ...), one award per (seat, verb, target), 20 paid rows per UTC day — row 21
  records a plainly-marked capped 0-XP row. Reads never pay; humans and
  unknown names record nothing. XP stays display-only.
- **XP pays through the evidence ledger at witness time** (xp-sources-1): a settled
  `tob agent <name> do quest <id>` turn records a witnessed completion row; a bare
  quest/sub-done with no witnessed turn records a plainly-marked 0-XP unwitnessed row;
  advisor-poll verdicts pay the reviewer seat for cross-seat reviews only (self-review
  earns nothing); `tob ledger ci-sync` pays green CI runs once per run, shelling out to
  the already-authenticated `gh` CLI (no token config, honest n/a when unavailable).
  XP stays display-only.

### Changed
- **`tob agent` is name-first** (`tob agent <name> status | send | stop | do quest`):
  the documented shape parses; verb-first driving forms are refused with a usage line;
  bare `tob agent` / `tob agent status` renders the roster. The advisor poll moved to
  its documented parent: `tob council party <party> <message> [--deadline S]`.
- **Agent safety fixes from the external review**: the poll resolves seats through one
  tob-owned session lookup (never adopts a hand-launched terminal), a verdict is the
  reply to the convening turn (never an invented one), the roster resolves before any
  scorecard load (fresh machines render and exit 0), and the character panel runs the
  same ledger hash-chain verify `tob ledger verify` runs — a tampered ledger renders
  its rows next to an honest "unverified" marker.

### Changed
- **Agent sessions get tob-owned terminal names** (`tob-<seat>`): sessions launched by an
  older tob are named after the seat's template, so the first `tob agent <name> stop` after
  upgrading will not see them and `tob agent <name> send` will spawn a fresh session beside
  the old one. Stop the old session once by hand (`hc kill <address>`) or let it finish.

## [0.3.1] - 2026-11-23

### Fixed
- **`tob image generate --backend comfyui` works against the live server:** the graph now
  sends `model_path` (DiffusersLoader) and `batch_size: 1` (EmptyLatentImage), is tested
  against captured `/object_info` fixtures, and HTTP 400s print one line per node instead
  of a bare error. The history wait distinguishes timeout, unreachable and HTTP errors;
  `tob image status` decodes the real `system.comfyui_version` key, probes with a 5 s
  timeout, and an unparseable `--server` is a usage error.

### Changed
- **`tob image` has no default subcommand** (Leif, 2026-11-23): an unknown word after
  `tob image` (e.g. `tob image statsu`) is a usage error and can never start a generation
  with a typo as its prompt. Always name the subcommand.
- **Versions aligned:** the CLI and the TobKit library are both `0.3.1` (`tob env` no
  longer reports a two-release-old TobKit version).
- **Spec ownership deduped (q-5):** `TobKit.swift`/`Tob.swift` are owned by `specs/core`
  only, so the unscoped `specsync check` passes again.

## [0.3.0] - 2026-11-22

### Commands
- **`tob image generate --backend comfyui`:** draw with the local ComfyUI server at `127.0.0.1:8188`. Models: `sd15`, `sdxl`, `sdxl-turbo`. The default backend stays Diffusers.
- **`tob image status`:** report whether that ComfyUI server is up, as text or `--json`. If it is down, the command exits 1.

## [0.2.0] - 2026-11-22

### Commands
- **`tob vault`:** the one agent vault (`~/Vault`, override with `TOB_VAULT`): `agents/` holds the agent notes and is its own git repo; `people/<name>` holds human notes. Subcommands: `init`, `add`, `new`, `find`, `ls`, `index`, `sync`, `push`, `path`, `read`.
- **`tob notes` retired into `tob vault`.** `tob context search` went with it. `tob vault find` searches the agent notes.
- **`tob quest`:** quests, side quests, and subquests. Subcommands: `new`, `side`, `sub`, `list`, `handoff`, `loop`, `log`, `done`, `sub-done`. A side quest does not change another quest. `loop` prints the goal and does not start an agent. Records live under `TOB_QUESTS`, default `~/.tob/quests`.
- **`tob image 3d <image>`:** turn a picture into a `.glb` through the local ComfyUI image-to-3D workflow.
- **Failures:** `tob status`, `tob doctor`, and a missing vault note exit non-zero and print a plain next action.
- **Pi `/image`:** a progress card while a picture draws, Escape cancels it when the agent is idle, and the finished picture is shown without asking the model to reply. You can send a message while it draws.

## [0.1.0] - 2026-11-22

The first tagged release of `tob`, Tob's local agent and CLI toolkit for this Mac.

### Commands
- **`tob omlx status`:** a report on the local oMLX server.
  - Shows the server, memory, models, usage (`--range today|yesterday|7d|30d|90d|month`), live requests and the SSD cache. `--json` gives one combined object without secrets.
  - Reads the key from `OMLX_API_KEY` or the Keychain, never prints it, and never calls `/admin/api/stats`.
  - Comes with the repo's first test target, `TobKitTests` (10 tests). (#7, #21)
- **`tob image`:** `qwen-image-2.1` added next to sd15, sdxl, sdxl-turbo, flux-schnell, flux-dev and qwen-image. (#24)
- **`tob hc`** forwards to Herdr Core unchanged. The chough, specsync and hi passthroughs were removed: run those binaries directly. (#1)
- **Models, 2026-11-21:** GLM-5.3-Flash moves to 4-bit (oQ4e), which is 20% faster and 72 GB smaller with the same review score. Qwen3.8 27B stays 6-bit with DFlash speculative decoding. Measurements are in `docs/MODELS.md`. (#26, #23)
- **`tob guide models`** shows the three-model oMLX team: GLM-5.3-Flash (orchestrator and second reviewer), Qwen3.8 27B (checker, reviewer, default) and Flint (worker), each with a 256K window. Inkling-2-Mini, Inkling-2-Small, Ollama, Nemotron and Gemma are retired.
- **`tob dashboard`:** a live, single-screen HTML status page, rebuilt every minute. It shows oMLX, agents, downloads, context recall, ratings, notes, GitHub and one agent task named in `task.json`.
  - `tob dashboard install` keeps it running as a LaunchAgent; `open` and `uninstall` too. The tab shows a status icon and a live title.
  - A restarted download shows its current state, not an earlier failure, and its speed is averaged over 15 minutes. 12 tests.
- **`tob --version`.**
- **Pi commands:** `/tob` (Tab completion from `tob`'s help dump), `/image` and `/voice`, backed by the `tob` CLI. (#25)
- **`tob image list-models --json`** with installed detection. (#22)
- Also present: `context`, `notes`, `projects`, `status`, `doctor`, `env`, `state`, `log` and `voice` (system voices and Kokoro-82M).

### Agents and docs
- **`agents/`:** each local model's profile, first-day blog post and knowledge. Each file was reviewed by an agent of another model family; human review is pending. Start at `agents/INDEX.md`. (#8)
- **`docs/`:**
  - `OMLX.md`, `MODELS.md`, `ORCHESTRATION.md` and `REVIEWING.md` (#9–#12)
  - `LESSONS.md`: dated lessons from running local agents with Chough, SpecSync, oMLX, Herdr and Pi
  - `COMFYUI.md`: ComfyUI next to `tob image`
- **`docs/OMLX.md`** now documents:
  - the main key and the agents' sub key, both rotated 2026-11-21 (#4)
  - the per-model SSD cache cap (jundot/omlx#5497)
  - the Reload button
- **`herdr-templates/`** are synced with the live templates. `flint-worker` now forbids hand-editing requirement text that SpecSync manages.

### Install
- **`fledge run install`** now replaces `~/.local/bin/tob` instead of copying over it. Copying over a binary macOS had already run left a stale code signature, so the new binary was killed on launch (exit 137). The task now fails if the installed binary can't run, and it restarts the dashboard agent.
- **`fledge run install`** copies the three Pi extensions (`tob`, `omlx-status`, `context-usage`) into `~/.pi/agent/extensions/`, and **`fledge run test-pi`** runs their tests.

### Known issues
- `tob image list-models` says no model is installed, though all seven are. (#22)
- The bench tools in `tools/bench_*.py` still call Ollama. (#18)
