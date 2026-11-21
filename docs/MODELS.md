# Ollama Models — LocalTools model inventory & capability map

This document catalogs the Ollama models on Tob's Mac Studio (M5 Ultra, 512 GB RAM,
macOS 27.2) and the seats `tob` actually uses. Scores are from the 2026-11-20
compile check in `research/orchestra-recommendation.md`. `tob guide models` prints
the same seats.

No local model remembers Chough. `chough checkpoint` is a gate. Native status
decides it. It is not a save point you can roll back. Put the house rules in the
prompt.

## 1. Seated models

Ollama has 4 GPU slots. Keep `qwen3.8-128k` and `flint-128k` warm. Load
`nemotron-super-128k` for a complex turn or a review, then let it expire. Do not
load `nemotron-3.5-super` beside it.

| Model | Size | Context | Seat | Template | Eval tok/s |
|---|---|---|---|---|---|
| **qwen3.8-128k** | 18 GB | 128k (`num_ctx` pinned) | Everyday chat. Fast second check, never the only review. | `qwen38-reviewer` | ~72 |
| **flint-128k** | 22 GB | 128k (`num_ctx` pinned) | Primary worker. Deep reviewer of diffs Flint did not write. | `flint-worker`, `flint-reviewer` | ~76 thinking off, ~50 thinking on |
| **nemotron-super-128k** | 79 GB | 128k (`num_ctx` pinned) | Correctness pass, complex work, orchestrator, primary reviewer. | `nemotron-orchestrator`, `nemotron-reviewer` | ~66 |

`flint:40b` is the same Flint family without the pinned context. `qwen3.8:27b` is
the same Qwen3.5 family. They are not extra seats. Pi's default model is
`qwen3.8-128k`. Herdr templates pin their own models.

## 2. Removed and kept-fallback

Removed from Ollama on 2026-11-20 (the 2026-11-20 compile check):

| Model | Size | Why removed |
|---|---|---|
| **qwen2.5-coder:32b** | 19 GB | Context 32k. Rust did not compile. Herdr launch `ollama/qwen2.5-coder:32b:off` wrote nothing. Do not append `:off`. |
| **glm-4.7-flash** | 19 GB | Swift and Rust did not compile. Thinking often returns an empty answer. |
| **glm4:9b** | 5.5 GB | Fastest decode, but Swift used illegal `async func` and mutated a `let`. |
| **flint:40b** | 22 GB | Same family as `flint-128k` (the seated one). Redundant. |
| **qwen3.8:27b** | 18 GB | Same family as `qwen3.8-128k` (the seated one). Redundant. |

Kept on disk as a heavy fallback: **nemotron-3.5-super:120b-a12b-nvfp4** (79 GB).
Its Herdr Rust types and methods were private, and it is a second 79 GB model, so
do not load it beside `nemotron-super-128k` (4 GPU slots).

Image and voice are not Ollama models. `tob image` uses diffusers. `tob voice`
uses macOS `say` and Kokoro weights under `models/voice/`.

*Token speeds are rough Ollama measurements on this M5 Ultra; actual throughput
depends on prompt length, concurrent model slots (4-model GPU limit), and
whether the model is already loaded. Measure your own with the benchmark in §6.*

> **Note:** There is **no image model** and **no voice (TTS/STT) model** installed
> in Ollama. Image generation in `tob` goes through `tools/image-gen.py`
> (diffusers on MPS — sd15/sdxl/sdxl-turbo; flux-* blocked on HF auth). Voice
> uses macOS `say` (speak) and a Piper placeholder (generate). See the README's
> `image` and `voice` subcommand sections.

## 3. What each seated model is for

### qwen3.8-128k — chat and fast second check
- **Role:** Pi's default model. Template `qwen38-reviewer`.
- **Compile check:** one-shot Swift and Rust compiled and matched the spec. The Herdr sample compiled and dropped `UUID` and `async` while describing the methods as async. That is why it is never the only review.
- **Chough:** asked cold, it said it does not know Chough or SpecSync and stopped. That is the right failure.

### flint-128k — worker and deep reviewer
- **Role:** `hc run --bg --name w-<issue> --cwd <dir> flint-worker "<task>"`. `flint-reviewer` only for a diff Flint did not write.
- **Compile check:** the Pi session's Swift and Rust followed the spec and compiled.
- **Constraint:** skips Chough paperwork unless the prompt contains the rules. Does not approve anything.

### nemotron-super-128k — orchestrator, correctness, primary review
- **Role:** `nemotron-orchestrator` and `nemotron-reviewer`.
- **Compile check:** the Pi session's Swift and Rust followed the spec and compiled. Rust `toggle` takes `u32`.
- **Constraint:** must not run `specsync change approve` or `chough checkpoint --close-gate`. Stops for Leif. A short prompt with thinking on can return an empty message. An empty review is a failed review.

## 4. Tool matrix

Any seated model can shell out to `chough`, `specsync`, and `hi` as the real binaries, and to `tob context`, `tob notes`, and `tob hc`. `tob` does not forward chough, specsync, or hi. Image and voice are not model seats.

| Seat | Template |
|---|---|
| Worker | `flint-worker` |
| Deep review | `flint-reviewer` |
| Orchestrator | `nemotron-orchestrator` |
| Primary review | `nemotron-reviewer` |
| Fast second check | `qwen38-reviewer` |

There is no worker template for GLM or Qwen 2.5.

## 5. How to add / pull a model

```bash
ollama list
echo 'Your prompt here' | ollama run qwen3.8-128k
```

Ollama models run through Ollama's GGUF runtime. A raw Hugging Face weight does
not run through Ollama until someone publishes a converted model.

## 6. Token speed

The numbers in the tables are `eval_count / eval_duration` from `/api/chat` on
one shared prompt, 2026-11-20. Thinking tokens count. A wall-clock `time ollama run`
of a tiny model is not comparable.

## 7. How this ties into `tob`

- `tob env` and `tob guide models` print the seats.
- `tob context` — per-domain memory under `.tob/context/`.
- `chough`, `specsync`, and `hi` — run the real binaries. `tob` does not forward them.
- `tob notes` — Obsidian note I/O.
- `tob image` / `tob voice` — Python and `say`, not an Ollama seat.
- `tob hc` — forwards to Herdr Core. `hc` with the same arguments is the same command.

## 8. Herdr templates

Live templates are `~/.config/herdr-core/templates/`. The repo copies are
`herdr-templates/`. Seated templates: `flint-worker`, `flint-reviewer`,
`nemotron-orchestrator`, `nemotron-reviewer`, `qwen38-reviewer`.
`claude-checker` and `fable-reviewer` stay as the frontier checkers.

```sh
tob hc run --bg --name w-issue --cwd . flint-worker "add the feature"
```

`glm-worker`, `glm-flash-worker`, and `qwen-coder-worker` are removed. Do not
recreate them. When a thinking model returns an empty message, the run failed.

## 11. Hugging Face model candidates (image & voice)

These are open-weight models you can download from HF and run locally (diffusers / ONNX / etc.). None are installed yet.

### Image generation (text-to-image)
| Model | Repo | Size | Notes |
|---|---|---|---|
| **FLUX.1-schnell** | `black-forest-labs/FLUX.1-schnell` | ~12B | Apache-2.0, fast (1-4 steps); **blocked on HF auth** — needs `huggingface-cli login` + accepted FLUX terms |
| **FLUX.1-dev** | `black-forest-labs/FLUX.1-dev` | ~12B | Higher quality, non-commercial license; also HF-gated |
| **SDXL** | `stabilityai/stable-diffusion-xl-base-1.0` | ~3.5B | Already used by `tob image`; works on MPS |
| **SD1.5** | `runwayml/stable-diffusion-v1-5` | ~1B | Already used by `tob image`; fast, low VRAM |
| **Stable Diffusion 3 Medium** | `stabilityai/stable-diffusion-3-medium` | 2B | Better typography/prompt understanding; community license |

### Voice / TTS
| Model | Repo | Size | Notes |
|---|---|---|---|
| **Kokoro-82M** | `hexgrad/Kokoro-82M` | 82M params / 326 MB | Apache-2.0, StyleTTS2-based, 8 languages, ONNX, real-time on CPU |
| **Piper** | `rhasspy/piper-voices` | 16M–28M per voice | VITS, one ONNX per voice, many languages, per-sentence streaming |
| **MeloTTS** | `myshell-ai/MeloTTS-English` | — | VITS2+BERT, English/Spanish/French/Chinese/Japanese |

### How HF models differ from Ollama
- Ollama models run through Ollama's GGUF runtime (`ollama run`, `ollama pull`).
- HF models are raw weights (safetensors/ONNX/GGUF) you run with your own inference stack (diffusers for image, Piper/ONNXRuntime for voice, llama.cpp/MLX for text). They do **not** run through Ollama unless someone converted and published them to the Ollama library.

### To unblock flux images
Run `huggingface-cli login`, accept the FLUX terms on HF, then re-run `tob image generate --model flux-schnell` (10 more images were blocked).

