# Changelog

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the versions follow [Semantic Versioning](https://semver.org/).

## [Unreleased]

### Added
- **The live end-to-end suite is documented** (live-suite-1 doc restore): the
  README's "The live end-to-end suite" section — lost in the 0.4.0 merge wave —
  is restored, and the suite (`scripts/live-suite.sh`, REQ-core-40) now has its
  changelog entry.

### Fixed
- **Usage XP sums the ledger awards** (F1): the character panel's XP sum now
  folds the ledger's usage awards alongside the scorecard rows — the XP sum
  is the evidence sum, not a scorecard-only total.
- **Ledger writes refuse a tampered chain** (F2): the stored head hash is
  asserted against the recomputed chain before any append, so a tampered
  ledger is refused loudly instead of being adopted by the next pay.

- **Harness turn handles stop fabricating outcomes** (F4): a wait on a past turn
  no tob process waited on records and returns `.unobserved` for that exact turn
  instead of attributing the terminal's current state to it; a retried wait never
  resends the input.
- **Party casting keeps solo-machine independence** (F11): distinct weights are
  judged by weights, not level; a one-model machine takes the named degraded path;
  a same-weights reviewer seat is queued, never silently downgraded.
- **Provider keys store off argv and 401s mask the key** (F12): `tob providers key`
  reads the secret from stdin into an origin-namespaced Keychain item and verifies
  the read-back; `tob providers test` probes `/models` and reports only a masked
  key — no secret reaches output (TOB-4).
- **Wording drift fixed** (F14): the known-panel list is comma-separated again,
  the guide's launch block names the current seats, and harness/seat help examples
  name a real seat.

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
