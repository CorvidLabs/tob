# 🐦 tob — the local-first agent toolkit

`tob` is one Swift binary: seated local-model agents with witnessed
XP, quests, durable per-domain memory, local image generation and
text-to-speech, and provider profiles for any OpenAI-compatible endpoint —
oMLX, Ollama, llama.cpp, or one explicitly configured cloud host.

The published release is macOS 15 on Apple Silicon. Linux builds from source,
and CI runs the suite on Ubuntu. Speaking aloud and the launchd agents stay
on macOS.

Built for people who run AI agents locally and want one tool that keeps the
notes, the tasks, and the media generation on their own machine. tob does not
send those notes anywhere you did not configure. Image and voice models are
downloaded on first use. A cloud model is used only when a seat is explicitly
pointed at one.

## Why tob exists (kaizen)

CorvidLabs runs on kaizen — small, honest, continuous improvements that
compound. tob is that philosophy made executable:

- **Every file is under its ceiling.** An 800-line file limit and a
  cyclomatic-15 function limit are enforced by CI, and the breach allowlist is
  empty — any regression fails the build. Big files get split by responsibility
  before they rot.
- **Every claim is witnessed.** Agent XP comes from a hash-chained ledger of
  real verdicts; "a worker said done" is never proof — diffs are read and
  checks re-run.
- **Every failure speaks.** Plain messages that say what to do next (TOB-6);
  nothing fails silently, nothing hangs past its probe timeout, and a secret
  never reaches output (TOB-4).
- **Records outlive sessions.** SpecSync keeps contracts, implementation and
  verification evidence in sync; chough keeps intent, decisions and gates
  resumable. A stranger can pick up any piece of work from the records alone.

The stranger test is the bar: someone who has never seen this machine should
be able to install tob, use the standalone verbs below, and check those
claims against the repository's own records. Seating a party needs a local
model server. [Herdr](https://herdr.dev/) ([herdr-core on GitHub](https://github.com/herdrdev/herdr-core)) (`hc`) is a separate download, not
part of this repository. When `hc` is not installed, tob uses the rune
backend shipped here.

**Works standalone:** `tob quest`, `tob vault`, `tob context`, `tob voice
speak`, `tob env`, `tob projects`, `tob log`. **Needs the rest of the stack**
(and says so in a plain message when it's missing): image generation wants a
local ComfyUI or diffusers install, agent orchestration uses
[Herdr](https://herdr.dev/) or the rune backend in this repo (the daemon is
the exception — scheduled jobs always use Herdr), plus the
[chough](https://github.com/CorvidLabs/chough) workflow binaries, the
dashboard wants a local oMLX server.

**Version 0.7.0.** See [CHANGELOG.md](CHANGELOG.md).

## Install

Requirements: Swift 6.2 or newer (the pinned swift-log 1.17.2 dependency requires it) and `git`. The release binary is Apple Silicon macOS 15. Intel Macs and Linux build from source. CI runs the suite on `macos-15` and on `ubuntu-24.04`. Voice uses macOS `say`, and the dashboard service is a launchd agent.

```sh
git clone https://github.com/CorvidLabs/tob.git
cd tob
fledge run install        # release build, install to ~/.local/bin, copy the Pi extensions; restarts the macOS dashboard agent if it is already installed
tob --version
```

No fledge? Build and install by hand:

```sh
swift build -c release
mkdir -p ~/.local/bin
install -m 755 .build/release/tob ~/.local/bin/tob
```

### One-line install (releases)

Each release tag attaches a ready-made Apple Silicon binary:

```sh
curl -fLSs https://raw.githubusercontent.com/CorvidLabs/tob/main/scripts/install.sh | bash
```

> The installer downloads the Apple Silicon release. It refuses Intel Macs and
> Linux. Both build from source with `swift build -c release`.

Make sure `~/.local/bin` is on your `PATH`. Then:

```sh
tob env                   # print this machine's tooling summary
```

## Quickstart

**Standalone, no model server:** `tob quest`, `tob vault`, `tob context`,
`tob env`, `tob projects`, and `tob log`.

**A seated party** needs an [oMLX](docs/OMLX.md) server reachable at
`http://127.0.0.1:8000` (any OpenAI-compatible local server works for the
provider check; the seat defaults assume oMLX model ids). Install
[Herdr](https://herdr.dev/) if you want the `hc` harness. Without `hc`, tob
uses rune. The seats `tob onboard` writes reference oMLX model
ids (`GLM-5.3-Flash-oQ4e-mtp`, `Qwen4-35B-A3B-oQ6e-mtp`, `Ternary-Bonsai-2.5-27B-mlx-2bit`) with
harness `herdr`. Edit `~/.config/tob/tob.toml` to match your own models and
harness. Without a running model server — or without `hc` (onboard's doctor
still requires Herdr today) — `tob onboard` cannot finish.

With nothing but the binary, try the standalone verbs first — no oMLX, no hc:

```sh
tob vault init                     # create the agent vault (~/Vault, or $TOB_VAULT)
tob vault new inbox "first note"   # write a note into agents/inbox
tob vault find 'first note'        # regex search over agents/
tob quest new "learn tob"          # open a quest — one goal, subquests beside it
```

When those two prerequisites are already installed, `tob onboard` runs the
doctor, writes the seat template, drives one real quest through the real
backend, records the witnessed XP row, and verifies the ledger. The command
prints the elapsed time against a five-minute budget. It does not install
oMLX or Herdr for you.

```sh
tob onboard            # doctor → seats write → first quest → witnessed XP row → ledger verify
```

Flags:

```sh
tob onboard --yes                 # take the fresh-Mac seats defaults without asking
tob onboard --omlx-url http://127.0.0.1:8000 --quest <id> --timeout 600
```

The run ends with a printed summary — what was proven, where every artifact
lives (the seats file, the quest id, the ledger path) and the elapsed time
against the five-minute budget.

## Setup (optional, per feature)

`tob` works out of the box for `env`, `projects`, `status`, `doctor`, `guide`,
`up` and `log`. The other commands light up when their piece is present:

| Feature | Needs | Command |
|---|---|---|
| Agent vault | a vault root (default `~/Vault`, override with `TOB_VAULT`) | `tob vault init` |
| Durable memory | nothing — it creates `.tob/context/` on first use | `tob context remember "…"` |
| Quests | nothing | `tob quest new "…"` |
| Agent terminals | [Herdr](https://herdr.dev/) (`hc` on your PATH) | `tob agents` |
| Image generation | the Python backend in `tools/image-gen.py` (models download on first use) | `tob image list-models` |
| Image → 3D | a local [ComfyUI](docs/COMFYUI.md) server on `:8188` | `tob image 3d <file>` |
| Daemon | a configured seat; scheduled jobs run through [Herdr](https://herdr.dev/) (`hc` on your PATH). The daemon also hosts conductor rune sessions | `tob daemon status` |
| Voice | macOS `say` (built in); Kokoro-82M for `generate` | `tob voice speak "hi"` |
| oMLX status | a local oMLX server on `127.0.0.1:8000` | `tob omlx status` |
| Live dashboard | same server; keeps a page rebuilt every minute | `tob dashboard install` |

### The agent roster: `~/.config/tob/team.toml` and `~/.config/tob/tob.toml`

The model team — the seats `tob guide models`, the dashboard roster and
`tob onboard` render — lives in `team.toml` in the tob config directory
(`TOB_CONFIG_HOME` override; a missing file renders the shipped default). Seat
swaps are config edits, never code changes. `tob onboard` generates the seats
file from that one roster. The character seats live in the seats file
(`tob.toml`; `tob agent status` reads its character roster from there,
agent-safety-1 scope 2: the one seats file):

- **Path:** `~/.config/tob/tob.toml`; the `TOB_SEATS` environment variable
  overrides it (tests and local runs pin it to a temp file).
- **Shape:** one `[seats.<name>]` table per character seat with `runtime`,
  `model`, `provider` and `harness` (all four required to bind a harness run),
  plus the optional `template` and `role` (`lead | reviewer | worker | advisor`).
- **Missing or empty file:** an honest empty roster — no built-in example roster,
  no sample scorecard. The panel renders no characters until a roster is
  configured, and a configured seat with no evidence renders an empty sheet at
  level 0 with `n/a` stats. A leftover `seats.toml` is refused with a plain
  migration hint, never silently ignored.

The served team — the shipped default `team.toml` (`tob onboard` writes it on
a fresh Mac; the optional `[meta]` table's `retired` line is what
`tob guide models` prints under the seats):

```toml
[[member]]
key = "glm"
label = "GLM-5.3-Flash"
modelID = "GLM-5.3-Flash-oQ4e-mtp"
seat = "orchestrator · 2nd review"
template = "glm53-orchestrator"
role = "orchestrator"

[[member]]
key = "qwen"
label = "Qwen4-35B-A3B"
modelID = "Qwen4-35B-A3B-oQ6e-mtp"
seat = "general agent · reviewer · checker · default"
template = "qwen4-worker"
role = "reviewer"

[[member]]
key = "bonsai"
label = "Ternary-Bonsai-2.5-27B"
modelID = "Ternary-Bonsai-2.5-27B-mlx-2bit"
seat = "worker"
template = "bonsai-worker"
role = "worker"
```

## Everyday commands

```sh
tob status                # chough + specsync state across known projects
tob doctor                # both in one combined report
tob projects              # list known local projects

tob vault find 'raven'    # full-text search of the agent vault
tob vault new inbox "…"   # write a new note
tob vault sync            # rebuild the index and commit inside agents/ (never pushes; `tob vault push` is a separate command)

tob context               # today's cross-project briefing
tob context remember "… " # remember a fact (per-domain .md memory)

tob quest new "Ship X"    # one goal per quest; subquests for worker resets
tob quest handoff q-1     # print goal, status, open subquests, handoff note

tob image generate "a raven on a branch" --model flux-schnell
tob image 3d input.png --restyle "a shaded 3D-toy render of a baby bird"
tob voice speak "hello world"

tob omlx status --json    # local model server: memory, usage, live requests
tob agent qwen4 status --json     # party DPS: combined generation tok/s of live seats + per-character averages (agent status flags are name-first)
tob dashboard open        # the live HTML status page
tob guide                 # copy-pasteable reference for chough/specsync/hi/models
tob harness run <seat> "<task>" --cwd <checkout>   # a seat from tob.toml (tob seat list); the raw hc passthrough is retired
```

### Command reference

| Command | What it does |
|---|---|
| `tob env` | Print the machine's local tooling environment summary |
| `tob projects` | List known local projects with kind and tags |
| `tob status` | Workspace dashboard across projects with chough/specsync records |
| `tob doctor` | `chough status` + `specsync check` in one report |
| `tob onboard` | One command from doctor checks → seats write → first witnessed quest → ledger verify, ending with a printed summary (proven, artifact locations, elapsed vs the 5-minute budget). The help/usage/error surface itself is generated from the registered command tree (`Sources/tob/Surface.swift`), so the documented commands cannot drift from the binary. Needs a reachable oMLX server and a local agent CLI (`hc`); the quickstart below covers both. |
| `tob vault <init\|add\|new\|find\|read\|ls\|index\|sync\|push\|path>` | The one agent vault — see [docs/VAULT.md](docs/VAULT.md) |
| `tob context [show\|remember\|recall\|list-domains]` | Durable per-domain memory + briefing |
| `tob quest <new\|side\|sub\|list\|handoff\|loop\|log\|done\|sub-done\|block>` | Tob quests — `tob quest list` prints the quest board: tree characters (`├──`/`└──`) over the subquests, a status glyph per status (done ✅ / active 🟢 / waiting ⬜ / blocked ⛔) beside the status word and goal, the blocked reason under its own row, and ANSI color only on a terminal (`NO_COLOR` turns it off) — see [docs/QUEST.md](docs/QUEST.md) |
| `tob agent status` (roster, text) and `tob agent <seat> status [--json] [--ascii] [--scorecard <path>] [--profile <path>]` (per-seat panel; flags bind to the name-first form — bare `tob agent status --json` refuses: the token is taken as a seat name) | Character panels from the user seats roster (`~/.config/tob/tob.toml`, `TOB_SEATS`; missing/empty → honest empty roster), scorecard + quest evidence, live agent seats, and the party DPS (combined generation tok/s of live seats + per-character averages; read-only, XP display-only; `--profile` reads the `character_config:` level-curve config from a profile's front matter (award sizes are fixed in the binary); when the ledger is the award source the panel says unverified until evidence is cross-checked against artifacts) |
| `tob harness run <seat> "<task>"` | Run one task on a configured seat through a harness backend (herdr or the Swift rune backend); refused with a plain message when the `[agents] max_live` concurrency cap is set and the live count is at or over it |
| `tob agents` | List the live agents from the daemon's rune sessions and herdr terminals (each source degrades honestly and independently), plus the `[agents] max_live` cap and headroom when set |
| `tob agent <name> send "<text>"` | Send one turn to a seated agent through the harness trait (spawn-if-needed, text sent once, `--timeout` default 600s; unknown names refuse naming the seats file) |
| `tob agent <name> stop` | Stop only that seat's live session (other seats' sessions survive) |
| `tob agent <name> do quest <id>` | Drive the quest's assigned worker seat through the quest goal (unknown quests print why; spawn-if-needed) |
| `tob council party <party> "<message>"` | Advisor poll: fan the message out to the party's advisor seats in turn under one shared deadline (`--deadline`, default 600s), verdict files + disagreement line; a round with no verdict fails (exit 1) — no lead turn, no decision. `tob agent party` and `tob agent council` are not commands (they refuse and point here) |
| `tob ledger <list\|verify\|ci-sync>` | The evidence ledger: list rows; verify re-walks the hash chain against the stored head hash; ci-sync reads green CI runs through `gh` and pays the authoring seat once per delivered work item. Only tob writes the ledger (no `add`) |
| `tob providers <list\|key\|test>` | Provider profiles from `providers.toml`: list (config-only, stable `--json`), key (store one profile's API key in its Keychain item, read from stdin — the key never touches argv), test one (5s probe: /health pre-probe on oMLX, model list, key never printed; cross-origin redirects refused) |
| `tob seat <list\|show>` | Configured seats from `~/.config/tob/tob.toml` (explicit-only resolution) |
| `tob image <generate\|list-models\|status\|3d>` | Local image generation and image→3D |
| `tob voice <speak\|list-voices\|download\|generate>` | Text-to-speech (`say`, Kokoro-82M) |
| `tob hc …` | Retired (TOB-15): refuses plainly and points at `tob agent` / `tob task` / `tob harness run`; nothing is forwarded — the `hc` binary stays for the surfaces that remain on it |
| `tob omlx status [--range <r>] [--json]` | Local oMLX server report (no secrets) |
| `tob omlx usage [--range <r>] [--json]` | Record one idempotent JSON row per (day, model) into the daily usage history (`$TOB_USAGE` overrides the directory) |
| `tob dashboard <install\|open\|run\|uninstall>` | The live one-screen HTML status page |
| `tob guide [topic]` | Copy-pasteable reference (hi, specsync, chough, models) |
| `tob up [status]` | Boot the self-driving Mac: daemon under a launchd keepalive, dashboard agent, one-screen readiness summary. Idempotent; `status` prints the summary without starting anything |
| `tob update [--force]` | Update tob from the latest GitHub release (SHA-256 verified, explicit network only). Installs into `~/.local/bin` only after the checksum matches; `--force` is an intentional downgrade. The daily hint on `tob --version` and `tob status` never installs by itself |
| `tob morning-lessons` | Print the 'process lessons in force' block for the morning facts (open process bugs + the week's learned posts) |
### Award sources and the unverified marker

`tob agent status` computes XP from evidence: scorecard rows and the
append-only ledger at `~/.local/share/tob/ledger/events.jsonl` (`tob ledger
list`, `tob ledger verify`). Award sizes ship as binary defaults (completion
40xp, review verdict 15xp, scorecard sample 0, usage 2xp) and the
operator-tweakable weights live in `~/.config/tob/xp.toml` (see below). The
panel itself runs the same hash-chain verify `tob ledger
verify` runs and shows whether the chain held (`hash chain verified` /
`unverified`); a verify pass proves the rows were not tampered with since tob
wrote them — it is a tripwire beside the ledger, not an anchor an agent
cannot rewrite. The stored head hash sits in the same directory as the ledger
with the same access; `tob ledger verify` re-walks the hash chain against it
and catches last-row edits, truncation, forged appends and whole-file
replacement.

### Agent XP: the classic curve and the four weighted sources

Leif, 2026-12-10: the XP becomes "a mixture of requests, tokens per second,
and confidence of the change, and also using Tob itself", tweakable, with
big leveling curves so hard-working agents level up. The level curve
defaults to the **classic** big curve (RPG-style exponential thresholds, cap
99, level 1 at 0 xp); `curve: sqrt` (v0's `floor(sqrt(xp/100))`) stays valid
via a profile's `character_config:`. The four weights live in
`~/.config/tob/xp.toml` — a missing file means these shipped defaults:

```toml
[sources.requests]        # oMLX requests attributed through the roster's
xp_per = 1                # unique model ids; a model shared by two seats
daily_cap = 200           # (e.g. bonsai + bonsai-review) pays nobody

[sources.tokens_per_second]  # the seat's OWN session rate only; a borrowed
xp_per_10 = 1             # rate pays nothing; a null rate is null, not zero
cap_per_turn = 20

[sources.confidence]      # scales a witnessed change award from the floor
floor = 0.25              # (a real attempt) to the full award (40/15),
full_at = 0.90            # reaching full at confidence 0.90; an event with
                          # no recorded confidence keeps the full award

[sources.tob_use]         # the usage award and its UTC-day cap
xp_per_command = 2
daily_cap = 0   # 0 = no daily cap (Leif, 2026-12-11: "unlock it")

[names]                   # aliases old evidence names to current seats;
qwen38 = "qwen4"          # an explicit [names] table replaces this map
flint = "bonsai"
```

An unknown `[sources.<name>]` table is a plain error naming the name. The
panel shows the four source bars (requests, tok/s, confidence, tob-use),
each still naming where its number came from. XP stays display-only: a level
never changes what a command does.

### Usage XP (source 5): agents earn by correct tob usage

An agent character earns 2xp per witnessed correct tob usage:

```
tob --as qwen quest log q-20 "..."    # one witnessed usage row for qwen
TOB_AS=bonsai tob quest done q-3-1    # same via the environment variable
```

- **Writes only pay** — `quest new/side/sub/done/log/sub-done`, `party cast`,
  `ledger ci-sync`, `image generate/3d`, `voice speak/generate/download`,
  `vault init/add/new/index/sync/push`, `agent send/stop/do`. Reads never pay:
  `status`, `list`, `help`, `verify`, `quest handoff/loop` (they only print),
  `omlx`, `dashboard`, and everything else outside the fixed paying map.
- **Humans and unnamed agents record nothing** — omit `--as`/`TOB_AS` and the
  invocation is invisible to the ledger.
- **Unknown names refuse the XP** — the name must match a configured
  character (`~/.config/tob/tob.toml` roster); a mistyped seat earns nothing.
- **One award per (seat, verb, target)** — repeating the same write pays
  once; a distinct target pays again.
- **No daily cap by default** (Leif, 2026-12-11: "unlock it" — a 24/7 agent
  is not to be discouraged); a positive `daily_cap` in xp.toml still records
  the honest 0-XP row past it, marked **capped** in `tob ledger list`
  and the panel; XP stays display-only.
| `tob log [--level <level>] <message>` | Emit a Scribe log line |

> `chough`, `specsync` and `hi` are separate binaries and are **not** forwarded
> by `tob` — run them directly.

## Daemon

`tob daemon` is the resident process that owns scheduled jobs (TOB-11). Jobs
are config in the seats file (`~/.config/tob/tob.toml`), not scripts:

```toml
[daemon]
tick_seconds = 30

[[daemon.jobs]]
name = "notion-delta"
seat = "vault-librarian"
schedule = "daily@10:00"
cwd = "~/work/notes-intake"
task = "file the deltas; never trash"
```

- `tob daemon` — resident loop; drives each job's seat through the harness
  trait at its `daily@HH:MM` time (local).
- `tob daemon --once` — evaluate due jobs once and exit (non-zero if a job
  failed).
- `tob daemon status` — the job table with each job's last run and outcome.
- `tob up` — one-command boot: this daemon under a launchd keepalive, the dashboard agent, and a one-screen readiness summary. Running it twice starts nothing twice. `tob up status` prints the summary without starting anything.

Guarantees: one instance at a time (`~/.local/state/tob/daemon.lock`,
PID-checked, 24h stale reclaim); a daily job whose time passed while the
daemon was down runs exactly once on the next start; every job and its seat
is validated before anything is spawned (one plain message per problem);
one log line per run — timestamp, job, seat, schedule, outcome, fixed reason class — never task text,
cwd, or secrets; a per-job wait timeout so a hung seat cannot block the loop.
State and log live in `~/.local/state/tob/` (`daemon-state.json`,
`daemon.log`), overridable via `[daemon] state_directory`. Config values are
taken literally: surrounding quotes are stripped, but inline comments (`#`)
and escaped quotes inside values are not interpreted — keep values simple.
The resident process reads its config at start; restart it to pick up job
changes.

## Image generation

Seven local models: sd15, sdxl, sdxl-turbo, flux-schnell, flux-dev,
qwen-image, qwen-image-2.1. The larger checkpoints are multi-gigabyte
downloads. Outputs go to `~/Pictures/TOB/image/`. Two backends: `--backend
diffusers` (default) and `--backend comfyui` for sd15/sdxl/sdxl-turbo through
a local ComfyUI server.

Sample outputs (committed under `docs/images/`):

| Model | Prompt | Output |
|---|---|---|
| sd15 | "a cat" | ![sd15 cat](docs/images/sd15-cat.png) |
| sdxl | "a cat" | ![sdxl cat](docs/images/sdxl-cat.png) |
| sdxl-turbo | "a cat" | ![sdxl-turbo cat](docs/images/sdxl-turbo-cat.png) |
| flux-schnell | "a raven on a branch" | ![flux-schnell raven](docs/images/flux-schnell-raven.png) |
| flux-dev | "a raven on a branch" | ![flux-dev raven](docs/images/flux-dev-raven.png) |
| qwen-image | "a raven on a branch" | ![qwen-image raven](docs/images/qwen-image-raven.png) |

> qwen-image loads in `float32` on Apple Silicon (MPS) — `float16` produced
> corrupt output. Use `float16` only on non-MPS hardware.

`tob image 3d <image>` turns a picture into a `.glb` model through ComfyUI
(Pixal3D / TRELLIS 2). Flat art (pixel art, icons, logos) should restyle
first: `--restyle "<description>"` renders a shaded 3D-toy image with
qwen-image-2.1 and feeds that to the 3D step — measured depth went from 4–12%
to 53–77%. See [docs/COMFYUI.md](docs/COMFYUI.md).

## The model orchestra

A local oMLX server, by default `http://127.0.0.1:8000/v1`. The example roster
is three model families (GLM-5.3-Flash, Qwen4-35B-A3B, Ternary-Bonsai-2.5-27B)
used as orchestrator, reviewers, checker, and worker. The roster is the config
file `team.toml` in the tob config directory —
seat swaps are config edits; `tob guide models` and `tob omlx status` print the
current team, the inventory and measured context windows are in
[docs/MODELS.md](docs/MODELS.md), and the oMLX service itself (keys, SSD cache,
logs) is in [docs/OMLX.md](docs/OMLX.md).

## Rune backend

`tob` drives a seated agent through a harness backend: the `herdr` backend (a
shell-out to the native `hc` agent loop) or the **rune backend** — the Swift port
of the rune Ruby session core (`pty_runner`, `session`, `parsers`, `result`), the
local-PTY session engine behind agent seats.

A seat binds the backend through its `harness` field in the seats config
(`~/.config/tob/tob.toml`):

```toml
[seats.bonsai]
harness = "rune"   # or "rune-shell"
```

When [Herdr](https://herdr.dev/) is not installed, `tob agent <seat> …` selects
the rune backend by default and drives the seat through a local shell session.

The conductor-side wait is bounded by `--timeout` on the driving verbs
(`tob agent <seat> send … --timeout <seconds>`, `tob agent <seat> do quest … --timeout <seconds>`), default 600 s when `--timeout` is omitted; a requested
`--timeout` is honored as-is (passed through at the requested value, with no
upper clamp; the 600 s is the default, not a ceiling). (The rune backend's own per-send wait, `RuneSession.defaultTimeoutMs` = 120 000 ms, is a separate, backend-level bound.)

## Pi integration

Pi extensions that shell out to `tob` install with `fledge run install`:

- `/tob <args…>` — run any tob command, with tab completions
- `/image [prompt]` — generate an image from a prompt with a local model
- `/voice [text]` — speak text aloud with a picked voice
- `/omlx` — the live oMLX dashboard in a Pi overlay

(`/context` is not tob's — pi-context-view is the single `/context` provider;
tob's extension for it was removed in #148.)

See [docs/AGENTS.md](docs/AGENTS.md) for the agent-side details.

## Built versus designed

What party-cast-1 + agent-safety-1 landed, against the design docs they implement
(the design stays the contract; the rows say which half is now real code):

| Capability | Design | Built | Still designed |
|---|---|---|---|
| Character roster from user config | party + character layers: user seats config only, honest empty roster | **built**: one seats file `~/.config/tob/tob.toml` (`TOB_SEATS`), no built-in roster, empty roster → level 0 / `n/a`, leftover `seats.toml` refused with a migration hint | — |
| Evidence ledger | character layer §6: append-only hash-chained award events, tob-only writer | **built**: `events.jsonl` + stored head hash, `tob ledger verify` (catches last-row edits, truncation, forged appends, file replacement), work-item dedup, award sizes in the binary; panel says **unverified** until evidence is cross-checked | evidence-vs-artifact cross-check; XP sources 3–4 (review verdicts from witnessed turns, CI results) |
| Party file + cast | party layer §6: roles bound to configured seats, refusals name what's missing | **built**: `tob party cast` from the seats roster (declared roles first), role-coverage refusals, binding digests (incl. template) checked before every spawn; review-independence enforcement removed (deferred) | affinity/memory/budget until provider measured profiles |
| Agent driving | party layer §9.2: name-first commands through the harness trait | **built**: `tob agent <name> send\|stop\|do quest\|status` and `tob harness run <seat>` — spawn-if-needed, text once, seat-scoped stop, backend from the seat's `harness` field (`herdr` or the Swift rune backend, both spellings `rune`/`rune-shell`), `.unobserved` exits non-zero | PlainPTY backend |
| Advisor poll (§9.3 stand-in) | party layer §9.3: advisor seats in turn, verdict files, disagreement line | **built**: `tob council party` — one shared real deadline, per-advisor error isolation, honest error/timeout outcomes, non-zero exit on a failed round; no lead turn, no decision | the quest-board council, lead turns, decisions |
| XP award sources | character layer §4: quests done, settled turns, review verdicts, CI results | **built**: source 1 partially (settled agent turns recorded by tob at settle time — wiring in progress); scorecard backfill remains | subquest-done rule (proposed, awaiting Leif), review-verdict turns, CI check runs |

## Learn more

| Doc | Contents |
|---|---|
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | The stack, harness/provider/character layers, rook and CorvidLabs diagrams |
| [docs/VAULT.md](docs/VAULT.md) | Vault layout, the agent rule, git scope |
| [docs/QUEST.md](docs/QUEST.md) | Quest concepts and commands |
| [docs/COMFYUI.md](docs/COMFYUI.md) | ComfyUI workflows: image, image→3D, restyle |
| [docs/OMLX.md](docs/OMLX.md) | Running oMLX: service, keys, cache, logs |
| [docs/MODELS.md](docs/MODELS.md) | Model inventory and measured context windows |
| [docs/AGENTS.md](docs/AGENTS.md) | Agents and the orchestra: templates, reviews, orchestration |
| [CONTRIBUTING.md](CONTRIBUTING.md) | Ground rules, the specsync lifecycle, PR expectations |
| [SECURITY.md](SECURITY.md) | Reporting vulnerabilities privately; what matters in tob |
| [docs/DEVELOPERS.md](docs/DEVELOPERS.md) | Building, testing, project layout, dependencies, CI |
| [docs/LESSONS.md](docs/LESSONS.md) | Dated lessons from running local agents |
| [agents/INDEX.md](agents/INDEX.md) | Each local model's profile, blog and knowledge |
