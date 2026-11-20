# LocalTools — the `tob` CLI

Swift package for Tob's local agent/CLI toolkit on this Mac (M5 Ultra, 512 GB RAM,
macOS 27.2). Built in Swift 6 with strict concurrency.

## What it dogfoods

| Tool | Source | How it's used |
|---|---|---|
| **AppState** | `../AppState` (tag `3.1.0`) | Linked into `TobKit` (state/property-wrapper library) |
| **Scribe** | `../CorvidLabs/scribe-swift6` (tag `3.0.0`) | Leveled logging via `TobLogger` |
| **Plugin** | `../CorvidLabs/plugin-swift6` (tag `3.0.0`) | Linked into `TobKit` |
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
(shell-out to `tools/image-gen.py`). Models: sd15, sdxl, flux-schnell, flux-dev, sdxl-turbo.

```
swift run tob image list-models
swift run tob image generate "a cyberpunk cat" --model sd15
swift run tob image generate "a dog" --model sdxl --out ~/Pictures/TOB/image
```

**`tob voice <speak|list-voices|download|generate>`** — Voice/speech. `speak` uses macOS
built-in `say` (works now, no install). `generate` shells out to a TTS engine:

- `--engine kokoro` (default engine is `piper`): Kokoro-82M via the Python 3.12 venv at
  `~/venvs/kokoro`. Weights (`models/voice/kokoro-v1_0.pth` + `af_heart.pt`) are downloaded.
  Works now: `tob voice generate "hello" --engine kokoro --out out.wav`
- `--engine piper`: Piper TTS `.onnx` voice. Blocked on this machine until `onnxruntime`
  ships Python 3.15 wheels (`brew install piper-tts` has no formula; PyPI needs onnxruntime).
  A Piper English voice (`en_US-lessac-medium.onnx`, ~63 MB) is pre-staged at
  `voices/en_US-lessac-medium.onnx`.

```
swift run tob voice speak "hello world"
swift run tob voice list-voices
swift run tob voice download       # opens System Settings → Accessibility → Voices
swift run tob voice generate "hello" --engine kokoro --out out.wav
swift run tob voice generate "hello" --model voices/en_US-lessac-medium.onnx --out out.wav
   # requires: brew install piper-tts (not yet installable on Python 3.15)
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
