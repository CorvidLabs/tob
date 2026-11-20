# LocalTools — the `tob` CLI

Swift package for Tob's local agent/CLI toolkit on this Mac (M5 Ultra, 512 GB RAM,
macOS 27.2). Built in Swift 6 with strict concurrency.

## What it dogfoods

| Tool | Source | How it's used |
|---|---|---|
| **AppState** | local path `../AppState` (tag `3.1.0` available) | Linked into `TobKit` (state/property-wrapper library) |
| **Scribe** | local path `../CorvidLabs/scribe-swift6` (tag `3.0.0` available) | Leveled logging via `TobLogger` |
| **Plugin** | local path `../CorvidLabs/plugin-swift6` (tag `3.0.0` available) | Linked into `TobKit` |
| **chough** | `~/.local/bin/chough` (Rust binary) | Shell-out passthrough |
| **specsync** | `/opt/homebrew/bin/specsync` | Shell-out passthrough |
| **Human Intent (HI)** | `*/hi/` markdown files | Direct read/write of criterion files |
| **Obsidian vault** | `~/Life/_notes` | Direct list/read/append/search of markdown notes |
| **Local image gen** | `tools/image-gen.py` (Python/diffusers) | Shell-out image generation (sd15, sdxl, sdxl-turbo, flux-*) |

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

**`tob chough [--root <path>] <args…>`** — Forward args to the native `chough` binary
(default root: `~/Development/CorvidLabs/chough`). Output and exit code pass through
unchanged.

```
swift run tob chough status
swift run tob chough next
swift run tob chough session list
```

**`tob specsync [--root <path>] <args…>`** — Forward args to the native `specsync`
binary (default root: the chough project).

```
swift run tob specsync check
swift run tob specsync status
swift run tob specsync coverage
```

**`tob hi [--directory <path>] <list|read|write> …`** — Read/write Human Intent
markdown criterion files (default directory: `CorvidLabs/chough/hi`).

```
swift run tob hi list
swift run tob hi read gate.md
swift run tob hi write scratch.md "criterion text here"
```

**`tob notes <list|read|append> …`** — Read/append notes in the Obsidian vault
(`~/Life/_notes`).

```
swift run tob notes list
swift run tob notes read README.md
swift run tob notes append "scratch/idea.md" "Title" "Body of the note"
```

**`tob context <show|remember|recall|list-domains|search> …`** — TOB's durable memory
and cross-project briefing. Memory is organized into domains (per-topic `.md` files
under `.tob/context/`), default domain `general`. Also searches the Obsidian vault.

```
swift run tob context                                   # show full briefing
swift run tob context remember "Mom says hi"            # remember to general domain
swift run tob context remember "buy milk" --domain todo # remember to a domain
swift run tob context recall                            # recall general domain
swift run tob context recall --domain todo              # recall a domain
swift run tob context list-domains                      # list all memory domains
swift run tob context search AppState                   # full-text vault search
```

**`tob image <generate|list-models>`** — Local image generation via Python/diffusers
(shell-out to `tools/image-gen.py`). Models: sd15, sdxl, sdxl-turbo, flux-schnell,
flux-dev, qwen-image.

```
swift run tob image list-models
swift run tob image generate "a cyberpunk cat" --model sd15
swift run tob image generate "a dog" --model sdxl --out ~/Pictures/TOB/image
swift run tob image generate "a raven on a Mac Studio" --model qwen-image
```

### Image generation gallery

All models generate to `~/Pictures/TOB/image/` (gitignored, per-machine runtime output;
these large binaries are not committed to the repo). Sample outputs already produced
on this Mac, shown inline below:

| Model | Prompt | Output |
|---|---|---|
| sd15 | "a cat" | ![sd15 cat](~/Pictures/TOB/image/20261120-074205-a-cat-sd15.png) |
| sdxl | "a cat" | ![sdxl cat](~/Pictures/TOB/image/20261120-074541-a-cat-sdxl.png) |
| sdxl-turbo | "a cat" | ![sdxl-turbo cat](~/Pictures/TOB/image/20261120-074909-a-cat-sdxl-turbo.png) |
| flux-schnell | "a raven on a Mac Studio" | ![flux-schnell raven](~/Pictures/TOB/image/20261120-110323-a-raven-on-a-mac-studio-flux-schnell.png) |
| flux-dev | "a raven on a Mac Studio" | ![flux-dev raven](~/Pictures/TOB/image/20261120-111435-a-raven-on-a-mac-studio-flux-dev.png) |
| qwen-image | "a raven on a Mac Studio" | ![qwen-image raven](~/Pictures/TOB/image/20261120-115023-a-raven-on-a-mac-studio-qwen-image.png) |

> These image paths are local to this Mac (`~/Pictures/TOB/image/`). They render inline
> when you open this README locally, but are not committed to the repo (they're large
> binaries and gitignored). Regenerate any of them with `tob image generate <prompt>
> --model <name>`.



> Note: qwen-image loads in `float32` on Apple Silicon (MPS) — `float16` produced
> corrupt 3 KB output. Use `float16` only on non-MPS hardware.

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

**`tob guide <topic>`** — Practical, copy-pasteable guidance for the tools TOB wraps
(hi, specsync, chough). Run without a topic to list available topics.

```
swift run tob guide
swift run tob guide hi
swift run tob guide specsync
swift run tob guide chough
```

**`tob hc <args…>`** — Drive Herdr Core (`hc`) terminals natively from TOB.
Forwards args to `/Users/tob/.local/bin/hc`.

```
swift run tob hc ls
swift run tob hc run --bg --name w-issue --cwd . flint-worker "add feature"
swift run tob hc read w-issue
swift run tob hc send w-issue "ping"
```


## Model Orchestra — locally-hosted Ollama models on this Mac

Nine models are installed. Three are seated. Scores are from `swiftc` and `rustc`
on the files the models wrote (2026-11-20), not from the models' own ratings.
`tob env` and `tob guide models` print the same seats. Detail is in
`research/orchestra-recommendation.md`.

Ollama has 4 GPU slots. `flint:40b` is the same family as `flint-128k`.
`qwen3.8:27b` is the same family as `qwen3.8-128k`. Use the `128k` tags.

| Role | Model | Size | Why |
|---|---|---|---|
| **Default** (everyday chat) | `qwen3.8-128k` | 18 GB | Fastest model whose one-shot Swift and Rust compiled (~72 tok/s). Refused to invent Chough. |
| **Primary worker** | `flint-128k` | 22 GB | Pi session followed the Swift and Rust spec and both compiled. ~76 tok/s with thinking off. Template `flint-worker`. |
| **Correctness / complex work** | `nemotron-super-128k` | 79 GB | The other Pi session that followed the spec and compiled (~66 tok/s once loaded). One seat, two jobs. |
| **Primary reviewer** | `nemotron-super-128k` | 79 GB | Template `nemotron-reviewer`. An empty final message is a failed review. |
| **Deep reviewer** | `flint-128k` | 22 GB | Template `flint-reviewer`. Does not review a diff Flint wrote. |
| **Fast second check** | `qwen3.8-128k` | 18 GB | Template `qwen38-reviewer`. Never the only review. |
| **Council** | nemotron-super, flint, qwen3.8 | 79/22/18 GB | Put the house rules in the prompt. |

Not seated: `glm4:9b` (illegal Swift), `glm-4.7-flash` (neither language compiled), `qwen2.5-coder:32b` (Rust failed, and a Herdr launch with `:off` wrote nothing), `nemotron-3.5-super` (private Rust API; do not load it beside super).

### How `tob` uses the orchestra

- **Default chat:** Pi's default model is `qwen3.8-128k`.
- **Coding:** `tob hc run --bg --name w-<issue> --cwd <checkout> flint-worker "<task>"`.
- **Review:** `nemotron-reviewer` on the diff, then `flint-reviewer` only when Flint did not write it. `qwen38-reviewer` is a second check.
- **Complex turn:** `nemotron-orchestrator`. Let that 79 GB model expire when the turn is over.
- **Chough:** no local model remembers it. `chough checkpoint` is a gate. Native status decides it.
- **Durable memory:** per-domain `.md` files under `.tob/context/`; full-text Obsidian vault search via `tob context search`.

## Project layout

```
Package.swift
README.md
.github/workflows/ci.yml       (self-hosted runner, Swift 6.4.2)
tools/
  image-gen.py                 (Python/diffusers image generation backend)
Sources/
  TobKit/
    TobKit.swift        (machine info, paths, binary locations)
    Shell.swift         (process runner for chough/specsync passthrough)
    Chough.swift        (chough binary client)
    SpecSync.swift      (specsync binary client)
    HumanIntent.swift   (HI criterion file read/write)
    Obsidian.swift      (Obsidian vault note list/read/append/search)
    Logging.swift       (Scribe-backed TobLogger)
  tob/
    main.swift          (argument-parser CLI with subcommands)
```

## Durable memory

TOB's own memory lives in `.tob/context/` (gitignored, per-machine runtime state),
organized into per-domain `.md` files (default `general`). This is separate from
the Obsidian vault at `~/Life/_notes`, which TOB can also read/append/search.

## CI

Uses a self-hosted GitHub Actions runner with Swift 6.4.2. Register the runner in
`0xLeif/local-tools` repo settings (Actions → Runners) with labels matching `self-hosted`.
