# Ollama Models — LocalTools model inventory & capability map

This document catalogs the Ollama models available on Tob's Mac Studio (M5 Ultra,
512 GB RAM, macOS 27.2) and how each one maps onto the `tob` / `TobKit` toolchain:
Chough, SpecSync, Human Intent (HI), Obsidian vault, image gen, voice, and the
Swift CLI subcommands.

## 1. Installed models (as of this writing)

| Model | Size | Context | Best for | Chough/SpecSync | HI | Obsidian | Image | Voice | Token speed (est.) |
|---|---|---|---|---|---|---|---|---|---|
| **flint-128k** | 22 GB | 128k | Writing code + tests for one scoped task; worker; deep review | ✅ (worker) | ✅ | ✅ | — | — | ~40–60 tok/s |
| **flint:40b** | 22 GB | 128k | Same as above (40B variant) | ✅ (worker) | ✅ | ✅ | — | — | ~40–60 tok/s |
| **nemotron-super-128k** | 79 GB | 128k | Planning, Chough process, orchestrator, review (template `nemotron-reviewer`) | ✅ (orchestrator) | ✅ | ✅ | — | — | ~15–30 tok/s |
| **nemotron-3.5-super:120b-a12b-nvfp4** | 79 GB | — | Heavy planning / review (NFP4 quant) | ✅ | ✅ | ✅ | — | — | ~10–20 tok/s |
| **qwen3.8-128k** | 18 GB | 128k | Fast second-check reviewer (template `qwen38-reviewer`), never sole reviewer | ⚠️ (second check only) | ✅ | ✅ | — | — | ~50–80 tok/s |
| **qwen3.8:27b** | 18 GB | — | General text, lighter-weight Qwen variant | ⚠️ | ✅ | ✅ | — | — | ~50–80 tok/s |
| **qwen2.5-coder:32b** | 19 GB | — | Coding / tool use / orchestration; strong Swift + tool-calling | ✅ | ✅ | ✅ | — | — | ~40–70 tok/s |
| **glm4:9b** | 5.5 GB | — | Lightweight general assistant; good Swift doc-comment output | ✅ | ✅ | ✅ | — | — | ~60–100 tok/s |

*Token speeds are rough Ollama measurements on this M5 Ultra; actual throughput
depends on prompt length, concurrent model slots (4-model GPU limit), and
whether the model is already loaded. Measure your own with the benchmark in §6.*

> **Note:** There is **no image model** and **no voice (TTS/STT) model** installed
> in Ollama. Image generation in `tob` goes through `tools/image-gen.py`
> (diffusers on MPS — sd15/sdxl/sdxl-turbo; flux-* blocked on HF auth). Voice
> uses macOS `say` (speak) and a Piper placeholder (generate). See the README's
> `image` and `voice` subcommand sections.

## 2. Capability map (Mermaid)

```mermaid
flowchart TD
    %% Models
    F[flint-128k / flint:40b]
    N[nemotron-super-128k]
    Q[qwen3.8-128k / qwen3.8:27b]
    QC[qwen2.5-coder:32b]
    G[glm4:9b]

    %% Tools / capabilities
    C[Chough — native binary shell-out]
    S[SpecSync — spec change ledger]
    H[Human Intent — hi/ criterion files]
    O[Obsidian vault — ~/Private/notes]
    I[Image gen — diffusers/MPS]
    V[Voice — say / Piper]
    T[tob CLI subcommands]

    %% Model → tool edges (strong = works well, light = secondary)
    F --- |worker / code / tests| C
    F --- |deep review| S
    F --- |read/write| H
    F --- |read/write| O
    N --- |orchestrator / plan| C
    N --- |reviewer template| S
    N --- |read/write| H
    N --- |read/write| O
    QC --- |coding / tool use| C
    QC --- |Swift edits| S
    QC --- |read/write| H
    QC --- |read/write| O
    Q --- |fast second-check review| S
    Q --- |read/write| H
    Q --- |read/write| O
    G --- |lightweight general| C
    G --- |read/write| H
    G --- |read/write| O

    C --> T
    S --> T
    H --> T
    O --> T
    I --> T
    V --> T
```

## 3. What each model is for

### flint-128k / flint:40b — Worker
- **Role:** Best local coder. Writes product code and tests for one scoped task.
- **Chough/SpecSync:** Used as `flint-worker` in Herdr terminals (`hc run --bg --name w-<issue> --cwd <dir> flint-worker "<task>"`).
- **HI / Obsidian:** Read/write supported.
- **Image / Voice:** Not applicable (text-only).
- **Constraint:** Never reviews its own code. Keep session key and change id short; end every file with a newline; do not approve anything.

### nemotron-super-128k — Orchestrator / Reviewer
- **Role:** Planning, Chough process (session, change, deltas, interview answers), starting and checking workers, gate handling.
- **Reviewer:** `nemotron-reviewer` template — read-only review of a diff before Leif's review. Fast (6–25 min), right verdicts, no false findings on retest, but shallower than flint.
- **Constraint:** Must not run `specsync change approve` or `chough checkpoint --close-gate`. Stops for Leif.

### qwen3.8-128k / qwen3.8:27b — Fast second check
- **Role:** Fast second-check reviewer (template `qwen38-reviewer`), **never the sole reviewer**. Called a real bug cosmetic on one review — treat as a sanity check, not a gate.
- **Chough/SpecSync:** Secondary review only.

### qwen2.5-coder:32b — Coding / tool use / orchestration
- **Role:** Strong general coding and tool-calling model. Good candidate for Swift edits, Chough workflow steps, and SpecSync change authoring.
- **Chough/SpecSync:** Compatible — can author change deltas and run specsync checks.
- **HI / Obsidian:** Read/write supported.

### glm4:9b — Lightweight general assistant
- **Role:** Fast, small general-purpose model. Good for quick answers, drafting doc comments, and lightweight tasks where a 20–80 GB model is overkill.
- **Chough/SpecSync:** Compatible for lighter workflow steps.
- **HI / Obsidian:** Read/write supported.

## 4. Tool compatibility matrix

| Capability | flint | nemotron | qwen3.8 | qwen-coder | glm4 |
|---|---|---|---|---|---|
| `tob chough` passthrough | ✅ | ✅ | ✅ | ✅ | ✅ |
| `tob specsync check` | ✅ | ✅ | ✅ | ✅ | ✅ |
| `tob hi` (criterion files) | ✅ | ✅ | ✅ | ✅ | ✅ |
| `tob context` (domains/briefing) | ✅ | ✅ | ✅ | ✅ | ✅ |
| `tob obsidian` vault search | ✅ | ✅ | ✅ | ✅ | ✅ |
| `tob image` (diffusers) | — | — | — | — | — |
| `tob voice` (say / Piper) | — | — | — | — | — |
| Chough worker template | ✅ | — | — | ✅ | ✅ |
| Reviewer template | ✅ (deep) | ✅ (fast) | ⚠️ (second check) | — | — |
| Orchestrator | — | ✅ | — | ✅ | — |

"✅" = text model can drive the tool via shell-out / direct file I/O. "—" = not applicable (image/voice are native binary or Python, not LLM-driven).

## 5. How to add / pull a model

```bash
# List what's installed
ollama list

# Pull a new model (examples)
ollama pull glm4:9b
ollama pull qwen2.5-coder:32b
ollama pull deepseek-coder
ollama pull codellama

# Remove a model
ollama rm glm4:9b

# Run a quick prompt
echo 'Your prompt here' | ollama run <model>
```

Available in Ollama's library (spot-checked): `codellama`, `deepseek-coder`,
`mistral-small`, `phi-4`, `qwen2.5-coder`, `glm4`. Search `ollama.com/library`
for more. Note: Ollama models run through Ollama's own GGUF runtime — raw
Hugging Face models do **not** run through Ollama unless someone has converted
and published them to the Ollama library.

## 6. Measure your own token speed

```bash
# Time a fixed prompt end-to-end
(time (echo 'Count to 100, one number per line, no other text.' | ollama run glm4:9b > /dev/null)) 2>&1 | grep real
```

Divide output tokens by seconds for tok/s. Record results here so the table
stays accurate as you add models.

## 7. How this ties into `tob`

- `tob context` — per-domain memory under `.tob/context/`; any model can read/write these.
- `tob chough` / `tob specsync` — shell out to the native binaries; models author the args/deltas.
- `tob hi` / `tob notes` — direct HI criterion and Obsidian note I/O.
- `tob image` / `tob voice` — native binary / Python shell-out (not LLM-driven).
- `tob hc` — Herdr Core passthrough for launching worker/reviewer subagents.

---

*Keep this doc current when you pull, remove, or reassign a model. A model that's
not listed here is effectively invisible to the `tob` workflow.*
