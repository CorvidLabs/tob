# 🐦 tob — the local agent/CLI toolkit

Swift package for Tob's local agent/CLI toolkit on this Mac (M5 Ultra, 512 GB RAM,
macOS 27.2). Built in Swift 6 with strict concurrency.

**Version 0.3.1.** See [CHANGELOG.md](CHANGELOG.md). To install `tob` to `~/.local/bin`, run:

```
fledge run install
tob --version
```

## What it dogfoods

Every Swift dependency is fetched by `git@github.com:` SSH URL at an **exact tag**, never by a local path or a version range: AppState 3.1.0, Scribe 3.1.0, Plugin 3.0.0, swift-log 1.17.2 and Cache 2.1.3 (which come in through Scribe and AppState), and swift-argument-parser 1.8.2.

| Tool | Source | How it's used |
|---|---|---|
| **AppState** | `git@github.com:0xLeif/AppState.git` (exact 3.1.0) | Linked into `TobKit` (state/property-wrapper library) |
| **Scribe** | `git@github.com:0xLeif/Scribe.git` (exact 3.1.0) | Leveled logging via `TobLogger` |
| **Plugin** | `git@github.com:0xLeif/Plugin.git` (exact 3.0.0) | Linked into `TobKit` |
| **chough** | `~/.local/bin/chough` (Rust binary) | Used indirectly by `status`/`doctor` for the dashboard (no longer a passthrough) |
| **specsync** | `/opt/homebrew/bin/specsync` | Used indirectly by `status`/`doctor` (no longer a passthrough) |
| **Herdr Core (`hc`)** | `~/.local/bin/hc` | `tob hc` forwards to it unchanged (runs agents in live terminals) |
| **Agent vault** | `~/Vault` (override with `TOB_VAULT`) | The `tob vault` command tree: init/add/new/find/ls/index/sync/push/path over the agent notes and human notes |
| **Local image gen** | `tools/image-gen.py` (Python/diffusers) | Shell-out image generation (sd15, sdxl, sdxl-turbo, flux-*, qwen-image, qwen-image-2.1) |
| **ComfyUI** (optional) | `~/ComfyUI`, localhost `:8188` | A node-workflow UI that reuses the SD and SDXL downloads; see [docs/COMFYUI.md](docs/COMFYUI.md) |
| **Voice / TTS** | macOS `say` + Kokoro-82M (`tools/voice-kokoro.py`) | `tob voice speak` (system voices); `tob voice generate` (Kokoro) |

## Build

```
swift build
```

## Run

```
swift run tob <subcommand> [options] [args]
```

### Subcommands

**`tob env`** — Print this machine's local tooling environment summary.

**`tob hc …`** — Forwards every argument to Herdr Core (`hc`). `tob hc ls` and
`hc ls` are the same command. Flags go after `--`, as in `tob hc -- --help`.

**chough, specsync and hi are not forwarded.** Run `chough`, `specsync`, and
`hi` directly. `status` and `doctor` still shell out to chough and specsync
when they build the workspace dashboard.
**`tob vault <subcommand> …`** — The one agent vault: root `~/Vault` (override with
`TOB_VAULT`), `agents/` holding the agent notes (its own git repo), and `people/<name>`
holding human notes.

```
swift run tob vault init
swift run tob vault path
swift run tob vault add <name> [<path>]
swift run tob vault new <folder> "<title>"
swift run tob vault find '<regex>' [--all]
swift run tob vault ls [folder]
swift run tob vault index
swift run tob vault sync ["message"]
swift run tob vault push
```

See [docs/VAULT.md](docs/VAULT.md) for the layout, the agent rule and the git covering
`agents/` only.

**`tob context <show|remember|recall|list-domains> …`** — TOB's durable memory
and cross-project briefing. Memory is organized into domains (per-topic `.md` files
under `.tob/context/`), default domain `general`. The briefing's vault section lists the
five most recent agent-vault notes from the `~/Vault` `agents/` tree.

```
swift run tob context                                   # show full briefing
swift run tob context remember "Mom says hi"            # remember to general domain
swift run tob context remember "buy milk" --domain todo # remember to a domain
swift run tob context recall                            # recall general domain
swift run tob context recall --domain todo              # recall a domain
swift run tob context list-domains                      # list all memory domains
```

**`tob image <generate|list-models>`** — Local image generation via Python/diffusers
(shell-out to `tools/image-gen.py`). Models: sd15, sdxl, sdxl-turbo, flux-schnell,
flux-dev, qwen-image, qwen-image-2.1. The backend script is read from the `_tob` workspace,
honoring the `TOB_WORKSPACE` environment variable (default `~/Development/_tob`).
- All seven are downloaded on this Mac, in the Hugging Face cache (about 178 GB, diffusers format); `list-models` prints `installed: yes/no` per model.
- ComfyUI can use the same SD and SDXL files ([docs/COMFYUI.md](docs/COMFYUI.md)).
- Two backends: `--backend diffusers` (default) shell-outs to `tools/image-gen.py`; `--backend
  comfyui` drives the local ComfyUI server for text-to-image (#19). Only sd15, sdxl and
  sdxl-turbo are wired into the comfyui backend; the others print the supported list and exit 1.
- `tob image status [--server <url>] [--json]` probes the local ComfyUI server: up →
  `ComfyUI is up at <url>` plus version/device; down → the "isn't running" line and exit 1.

```
swift run tob image list-models
swift run tob image generate "a cyberpunk cat" --model sd15
swift run tob image generate "a dog" --model sdxl --out ~/Pictures/TOB/image
swift run tob image generate --backend comfyui "a cyberpunk cat" --model sd15 --out ~/Pictures/TOB/image
swift run tob image status
```

### Image generation gallery

All models generate to `~/Pictures/TOB/image/` on this Mac. Sample outputs are
committed to `docs/images/` and shown inline below:

| Model | Prompt | Output |
|---|---|---|
| sd15 | "a cat" | ![sd15 cat](docs/images/sd15-cat.png) |
| sdxl | "a cat" | ![sdxl cat](docs/images/sdxl-cat.png) |
| sdxl-turbo | "a cat" | ![sdxl-turbo cat](docs/images/sdxl-turbo-cat.png) |
| flux-schnell | "a raven on a Mac Studio" | ![flux-schnell raven](docs/images/flux-schnell-raven.png) |
| flux-dev | "a raven on a Mac Studio" | ![flux-dev raven](docs/images/flux-dev-raven.png) |
| qwen-image | "a raven on a Mac Studio" | ![qwen-image raven](docs/images/qwen-image-raven.png) |

> These images are stored in `docs/images/` and committed to the repo, so they render
> inline wherever this README is viewed. Regenerate any of them with `tob image
> generate <prompt> --model <name>` (outputs go to `~/Pictures/TOB/image/`).



> Note: qwen-image loads in `float32` on Apple Silicon (MPS) — `float16` produced
> corrupt 3 KB output. Use `float16` only on non-MPS hardware.

**`tob image 3d <image>`** — Turn a picture into a 3D model (`.glb`) with the local
ComfyUI image-to-3D workflow (Pixal3D / TRELLIS 2).

```
swift run tob image 3d ~/ComfyUI/input/cute_bear_3d.png --engine trellis2 --name flint_test
```

For flat art, restyle first (recommended):

```
swift run tob image 3d ~/ComfyUI/input/bird_pixel.png --restyle "a round chubby cream-colored baby bird wearing a ribbed maroon knit beanie, a fluffy purple scarf and a small black camera on a strap" --name bird_restyle_test
```

- `--engine pixal3d` (default) follows the picture closely; `--engine trellis2` invents a full 3D
  shape, an option to try. Measured today on flat pixel art: `trellis2` came out *flatter* than
  pixal3d — depth was 4% of width, versus 12% with pixal3d. What worked was restyling first: a shaded
  3D-toy render made with qwen-image-2.1, then pixal3d, gave 71% depth. Normal pictures give 53–77%
  depth with pixal3d.
- Flat art (pixel art, icons, logos) needs a shaded render before image-to-3D: pass
  `--restyle "<description>"`. It first runs this binary's own image command with the
  qwen-image-2.1 model, then feeds the shaded render into the 3D step. Describe the subject; the
  render is made from your description (the input picture is not used).
- Output goes to `~/Pictures/TOB/3d`; `--name` sets the model prefix, `--seed` the sampler
  seed, `--out` the output directory, `--server` the ComfyUI URL, `--timeout` the wait
  timeout, `--open` to open the saved file, `--restyle` the shaded render. An existing
  `<name>.glb` is never overwritten: a new run saves as `<name>-2.glb`, `<name>-3.glb`, and so on.
- See [docs/COMFYUI.md](docs/COMFYUI.md) for the workflow, the engine choice and the restyle.

**`tob voice <speak|list-voices|download|generate>`** — Voice/speech. `speak` uses macOS
built-in `say` (works now, no install). `generate` uses Kokoro-82M via the Python 3.12
venv at `~/venvs/kokoro` (kokoro + soundfile). Weights
(`models/voice/kokoro-v1_0.pth` + `af_heart.pt` from hexgrad/Kokoro-82M) are downloaded.

```
swift run tob voice speak "hello world"
swift run tob voice list-voices
swift run tob voice download       # opens System Settings → Accessibility → Voices
swift run tob voice generate "hello" --out out.wav
swift run tob voice generate "hello" --kokoro-model models/voice/kokoro-v1_0.pth \
    --kokoro-voice models/voice/af_heart.pt --speed 1.0 --out out.wav
```

**`tob quest <new|side|sub|list|handoff|loop|log|done|sub-done>`** — Tob quests:
one goal per quest, side quests beside it, and subquests that let one agent
reset its context and resume. Each subquest can name its worker; `handoff`
prints a quest's goal, status, open subquests and handoff note in one screen.

```
swift run tob quest new "Ship the vault sync fix"
swift run tob quest sub q-1 "review the diff" --worker qwen
swift run tob quest handoff q-1
swift run tob quest list
```

See [docs/QUEST.md](docs/QUEST.md) for the quest concepts and more on
these commands.

**`tob projects [--root <path>]`** — List known local projects on this Mac that TOB can reach into (AppState, augur, chough, plugin-swift6, scribe-swift6, starling, _tob, Life/_notes). Shows kind (swift-package / rust / obsidian-vault) and tags (SPM, chough, specsync).

**`tob status`** — Workspace dashboard: runs `chough status` and/or `specsync check` across known projects that have those records, so you can see the state of each project from one place.

**`tob doctor [--root <path>]`** — Run `chough status` and `specsync check` together in one combined report (default root: the chough project).

```
swift run tob doctor
```

**`tob state`** — Confirm AppState is wired into the toolkit.

**`tob log [--level <level>] <message>`** — Emit a log line through Scribe
(`TobKit`'s logger). Levels: info, warning, error, debug.

```
swift run tob log --level info "tob CLI is wired up"
```

**`tob guide <topic>`** — Copy-pasteable reference for the CorvidLabs tools
(chough, specsync, hi) and the model orchestra. Run without a topic to list.

```
swift run tob guide
swift run tob guide hi
swift run tob guide specsync
swift run tob guide chough
```

## Model Orchestra — locally-hosted oMLX models on this Mac

The current team is all on oMLX at http://127.0.0.1:8000/v1 (Pi provider `omlx`).
Ollama and Nemotron are retired; no Herdr template runs Claude. `tob env` and
`tob guide models` print the same seats. Detail is in `docs/MODELS.md`.

The current oMLX team: three models from three families, chosen by Leif on 2026-11-21 after the tests in #20, #23 and #26:

| Seat | Model | Template | Why |
|---|---|---|---|
| **Orchestrator** | `omlx/GLM-5.3-Flash-oQ4e-mtp` | `glm53-orchestrator` | Runs the Chough process, delegates code to Flint and review to Qwen3.8; `qwen38-checker` before every human gate. |
| **Second reviewer** (other family) | `omlx/GLM-5.3-Flash-oQ4e-mtp` | `glm53-reviewer` | An independent second review of a diff. 8/8 on the planted-bug review set. Start it only while no other GLM work runs. |
| **Default** (everyday chat / primary review) | `omlx/Qwen3.8-27B-oQ6e-mtp` | `qwen38-reviewer` | Primary reviewer; pair with `glm53-reviewer`. An empty final message is a failed review. |
| **Checker** | `omlx/Qwen3.8-27B-oQ6e-mtp` | `qwen38-checker` | Before every human gate. |
| **Worker** | `omlx/flint-oQ4e` | `flint-worker` | Implements one scoped coding task with a test. It never edits requirement text that SpecSync manages. |
| **Deep reviewer** | `omlx/flint-oQ4e` | `flint-reviewer` | Deep review of a diff Flint did not write; does not approve anything. |

Council: one model per family: GLM-5.3-Flash (Zhipu), Qwen3.8 27B (Alibaba), and Flint (Recursive). Each has a 256K window; see [docs/MODELS.md](docs/MODELS.md).

Retired: Inkling-2-Mini and Inkling-2-Small (2026-11-21); Ollama, Nemotron and Gemma (2026-11-20). Do not launch `ollama/` models or retired templates.

### How `tob` uses the orchestra

- **Default chat:** Pi's default chat model is `omlx/Qwen3.8-27B-oQ6e-mtp`.
- **Coding:** `tob hc run --bg --name w-<issue> --cwd <checkout> flint-worker "<task>"`. That is `hc run` with the same arguments.
- **Review:** `qwen38-reviewer` on the diff, then `glm53-reviewer` as the second family (`flint-reviewer` only when Flint did not write it); `qwen38-checker` before every human gate.
- **Complex turn:** `glm53-orchestrator`. oMLX serves GLM best one request at a time; do not start a second GLM agent.
- **Chough:** no local model remembers it. `chough checkpoint` is a gate. Native status decides it.
- **Durable memory:** per-domain `.md` files under `.tob/context/`; full-text agent-vault search via `tob vault find`.
- **Keys:**
  - Agents and Pi use the oMLX **sub key** in Keychain `omlx-agents`, which can't reach the admin API.
  - The main key in Keychain `omlx` is for Leif, the dashboard, and `tob omlx status` usage.
  - See "API keys" in [docs/OMLX.md](docs/OMLX.md).
- **Context windows:** measured per model in [docs/MODELS.md](docs/MODELS.md). The team went down to three models after the 2026-11-21 tests (#23).

### `tob omlx status` — local oMLX server report

`tob omlx status` reads the local oMLX server at `http://127.0.0.1:8000` (override
with `--url`) and prints a combined report: Server (version/uptime/models/kernels),
Memory (model memory used/max with a text bar), Models (aligned per-model table with
loaded markers), Usage (`--range`, default `today`; totals + per-model), Live
(active/waiting requests), and SSD cache (`~/.omlx/cache` vs `cache.ssd_cache_max_size`).
`--json` prints one combined JSON object (no secrets).

```
swift run tob omlx status
swift run tob omlx status --range 7d
swift run tob omlx status --json
```

### `tob dashboard`: a live status page

`tob dashboard` writes a single-screen HTML page and rebuilds it every minute. The page shows:
- headline numbers
- a live diagram of the team and the oMLX server
- today's tokens and speed by model
- model memory and requests over time
- model downloads and the current agent task
- context-recall and scorecard heatmaps
- now/next notes, and GitHub PRs and CI

It reads oMLX through the same client as `tob omlx status`, plus `hc`, `git` and `gh`. It never prints a key.

```
tob dashboard install                     # keep it running in the background (LaunchAgent, starts at login)
tob dashboard open                        # open the page
tob dashboard run --once                  # build once
tob dashboard uninstall                   # remove the background agent
```
The data folder (default `~/local-ai-bakeoff/dashboard`) holds three optional files:
- `downloads.json`: the model downloads to track.
- `notes.json`: the now/next/done lists.
- `task.json`: one agent task to follow, for example
  `{"title": "Pi commands", "issue": "#25", "clone": "~/Development/tob-pi-flint", "base": "main", "agent": "w-pi-tob3", "files": "pi-extensions"}`.
  The page lists the clone's commits after `base`, its uncommitted files, and the agent's latest Pi step.

## Pi commands

Pi extensions that shell out to the `tob` CLI live in `pi-extensions/` and are
copied into `~/.pi/agent/extensions/` by `fledge run install` (which copies an
explicit list — `tob.ts`, `omlx-status.ts`, `context-usage.ts` — and leaves the
rest, e.g. `tob.test.ts`, there alone):

- `/tob <args…>` — run a `tob` command (`env`, `projects`, `status`, `doctor`,
  `vault`, `state`, `log`, `context`, `guide`, `image`, `voice`, `hc`, `omlx`, …).
  With no arguments it shows a picker of the top-level commands. Completions come
  from `tob --experimental-dump-help`; the completion value is the full argument
  text being typed (finished tokens joined by single spaces, then the chosen
  token, plus a trailing space when more can follow), so `/tob omlx st` completes
  to `omlx status ` and `/tob image generate --model ` offers the model list.
- `/image [prompt]` — generate an image from a prompt with a local model (picks
  one via `tob image list-models --json` when no `--model` is given; model tokens
  never reach the prompt).
- `/voice [text]` — speak text aloud, picking a voice from `tob voice list-voices`.
- `/omlx` — the live oMLX dashboard in a Pi overlay (copied from
  `~/.pi/agent/extensions/omlx-status.ts` into `pi-extensions/`).
- context usage — `/context` and `/usage` show how much of the active model's
  context window this session uses (copied from
  `~/.pi/agent/extensions/context-usage.ts` into `pi-extensions/`).

`moshi-hooks.ts` is not copied into `pi-extensions/`; it belongs to moshi-hook.

### Pi extension checks

- `fledge run test-pi` — run the Pi extension tests (`node --test pi-extensions/tob.test.ts`).

### Pi dashboard

- `/tob dashboard open` opens the status page (the same page `tob dashboard open`
  builds and opens).

## Agents

Round 1 (2026-11-21) gave each local model its own folder, a first-day blog
post, reusable knowledge, and one shared doc — all reviewed by an agent of a
different model family, with `human_review` left for Leif:

- [agents/INDEX.md](agents/INDEX.md) — index of every file, its author, its
  review verdict and its review status
- [docs/ORCHESTRATION.md](docs/ORCHESTRATION.md) — how a round and a Chough
  ticket flow on this Mac (lead, workers, reviewers, checker, human gates)
- [docs/REVIEWING.md](docs/REVIEWING.md) — how reviews work (templates,
  cross-family rule, checks, the never-record-a-decision rule)
- [docs/OMLX.md](docs/OMLX.md) — running oMLX (service, logs, models, the main
  key and the agents' sub key, the per-model SSD cache, the Reload warning,
  `tob omlx status`)
- [docs/MODELS.md](docs/MODELS.md) — model inventory, measured context windows
  and thinking/effort
- [docs/LESSONS.md](docs/LESSONS.md) — dated lessons from running local agents
  with Chough, SpecSync, oMLX, Herdr and Pi
- [docs/COMFYUI.md](docs/COMFYUI.md) — ComfyUI next to `tob image`

## Project layout

```
Package.swift
README.md, CHANGELOG.md
fledge.toml                    (build, install, doctor, bench tasks)
.github/workflows/ci.yml       (self-hosted runner, Swift 6.4.2)
Sources/
  TobKit/
    TobKit.swift        (machine info, paths, binary locations)
    Shell.swift         (process runner)
    Chough.swift        (chough binary client, for status/doctor)
    SpecSync.swift      (specsync binary client, for status/doctor)
    Quest.swift         (tob quests: goals, side quests, subquests, handoff notes)
    ComfyUI.swift       (ComfyUI workflow client: image gen, image 3d, status)
    Dashboard.swift     (the live HTML status page)
    HumanIntent.swift   (HI criterion file read/write)
    Vault.swift         (agent vault: init/add/new/find/ls/index/sync/push/path)
    Logging.swift       (Scribe-backed TobLogger)
    Hc.swift            (Herdr Core forwarding)
    Omlx.swift          (oMLX status client: server, memory, models, usage, SSD cache)
  tob/
    main.swift          (argument-parser CLI with subcommands)
Tests/
  TobKitTests/          (XCTest: oMLX status parsing and formatting)
tools/
  image-gen.py          (Python/diffusers image generation backend)
  voice-kokoro.py       (Kokoro-82M speech)
  bench_*.py            (model benchmarks; still Ollama-only, #18)
herdr-templates/        (copies of the Herdr Core agent templates)
agents/                 (each local model's profile, blog and knowledge; see agents/INDEX.md)
docs/                   (OMLX, MODELS, ORCHESTRATION, REVIEWING, LESSONS, COMFYUI; images/)
research/               (notes on image, voice and other tools)
```

## Durable memory

TOB's own memory lives in `.tob/context/` (gitignored, per-machine runtime state),
organized into per-domain `.md` files (default `general`). This is separate from the
agent vault at `~/Vault` (via `tob vault`), which TOB can also read/search.

## CI

Uses a self-hosted GitHub Actions runner with Swift 6.4.2. Register the runner in
`0xLeif/tob` repo settings (Actions → Runners) with labels matching `self-hosted`.
