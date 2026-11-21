---
title: oMLX Models — LocalTools model inventory & capability map
date: 2026-11-21
author_model: omlx/flint-oQ4e
family: Recursive
role: worker / deep reviewer
kind: doc
tags: [model:flint, family:recursive, role:worker / deep reviewer, needs-review]
sources: [~/local-ai-bakeoff/onboarding-2026-11-21/MODEL-FACTS-2026-11-21.md, ~/local-ai-bakeoff/omlx-vs-ollama-2026-11-20/GRADES.md, ~/Agents/vault/inbox/2026-11-20-*.md, .build/debug/tob omlx status]
agent_review: {by: omlx/Qwen3.8-27B-oQ6e-mtp (qwen38-reviewer), date: 2026-11-21, verdict: pass, notes: changes on first review (4 findings), fixed in bb122b8; pass on re-check}
human_review: pending
---

# oMLX Models — LocalTools model inventory & capability map

This document catalogs the oMLX models on Tob's Mac Studio (M5 Ultra, 512 GB RAM,
macOS 27.2) and the seats `tob` actually uses. The current team is all on oMLX at
http://127.0.0.1:8000/v1 (Pi provider `omlx`). Ollama and Nemotron are retired, and
no Herdr template runs Claude. `tob guide models` prints the same seats.

No local model remembers Chough. `chough checkpoint` is a gate. Native status
decides it. It is not a save point you can roll back. Put the house rules in the prompt.

## 1. Seated models

The current oMLX team:

| Seat | Model | Template | Role |
|---|---|---|---|
| Orchestrator | `omlx/GLM-5.3-Flash-oQ6e-mtp` | `glm53-orchestrator` | Runs the Chough process, delegates code to Flint and review to Qwen3.8; `qwen38-checker` before every human gate. oMLX serves GLM best one request at a time; do not start a second GLM agent. |
| Primary worker / deep reviewer | `omlx/flint-oQ4e` | `flint-worker`, `flint-reviewer` | Worker implements one scoped coding task with a test, in its own clone. Deep reviewer only on a diff Flint did not write; does not approve anything. |
| Primary reviewer / everyday chat / checker | `omlx/Qwen3.8-27B-oQ6e-mtp` | `qwen38-reviewer`, `qwen38-checker` | Primary reviewer; pair with `inkling2-reviewer` from another family. An empty final message is a failed review. Checker: before every human gate. |
| Second reviewer (other family) | `omlx/Inkling-2-Mini-oQ4e-mtp` | `inkling2-reviewer` | Second, independent review of a diff, from another model family. |

Council: one model per family: GLM-5.3-Flash, Qwen3.8 27B, Inkling-2-Mini, and Flint.

Ollama and Nemotron are retired. Do not launch `ollama/` models or `nemotron-*` templates.

## 2. Retired models

Ollama and Nemotron are retired as of 2026-11-20. No Herdr template runs Claude.

| Retired | Why retired |
|---|---|
| `nemotron-super-128k`, `nemotron-3.5-super` | Nemotron retired; the orchestrator is now `omlx/GLM-5.3-Flash-oQ6e-mtp` (`glm53-orchestrator`). |
| `qwen3.8-128k` | Same Qwen family as the seated `omlx/Qwen3.8-27B-oQ6e-mtp`; redundant. |
| `flint-128k` | Same Flint family as the seated `omlx/flint-oQ4e`; redundant. |

Earlier removals from the local set on 2026-11-20: `qwen2.5-coder:32b` (context 32k),
`glm-4.7-flash` (thinking often returned an empty answer), `glm4:9b` (illegal Swift),
`flint:40b`, `qwen3.8:27b` (redundant 128k-family variants).

## 3. What each seated model is for

### `omlx/GLM-5.3-Flash-oQ6e-mtp` — orchestrator
- **Role:** runs the Chough process, delegates code to the worker and review to the primary reviewer; `qwen38-checker` before every human gate.
- **Constraint:** must not run `specsync change approve` or `chough checkpoint --close-gate`. Stops for Leif. An empty final message is a failed review. GLM-5.3-Flash runs at 57 tok/s and is best with one request at a time; `qwen38-checker` before every human gate; it must never approve, write product code, or close a gate.

### `omlx/flint-oQ4e` — worker and deep reviewer
- **Role:** `hc run --bg --name w-<issue> --cwd <dir> flint-worker "<task>"`. `flint-reviewer` only for a diff Flint did not write.
- **Constraint:** skips Chough paperwork unless the prompt contains the rules. Does not approve anything.

### `omlx/Qwen3.8-27B-oQ6e-mtp` — primary review, everyday chat, checker
- **Role:** primary reviewer for complex work and everyday chat; `qwen38-checker` before every human gate.
- **Constraint:** pair with `inkling2-reviewer` from another family; an empty final message is a failed review.

### `omlx/Inkling-2-Mini-oQ4e-mtp` — second reviewer
- **Role:** second, independent review from another model family.

## 4. Tool matrix

Any seated model can shell out to `chough`, `specsync`, and `hi` as the real binaries, and to `tob context`, `tob notes`, and `tob hc`. `tob` does not forward chough, specsync, or hi. Image and voice are not model seats.

| Seat | Template |
|---|---|
| Worker | `flint-worker` |
| Deep review | `flint-reviewer` |
| Orchestrator | `glm53-orchestrator` |
| Primary review | `qwen38-reviewer` |
| Checker | `qwen38-checker` |
| Second review | `inkling2-reviewer` |

## 5. How to add / pull a model

Pull or refresh the oMLX weights, then point Pi at the oMLX provider
(`http://127.0.0.1:8000/v1`). oMLX models run through the oMLX server, not Ollama's
GGUF runtime.

## 6. Token speed

Token speeds are measured in the oMLX-vs-Ollama bakeoff at
`~/local-ai-bakeoff/omlx-vs-ollama-2026-11-20/`. The grades are in
`~/local-ai-bakeoff/omlx-vs-ollama-2026-11-20/GRADES.md`.

## 7. How this ties into `tob`

- `tob env` and `tob guide models` print the seats.
- `tob context` — per-domain memory under `.tob/context/`.
- `chough`, `specsync`, and `hi` — run the real binaries. `tob` does not forward them.
- `tob notes` — Obsidian note I/O.
- `tob image` / `tob voice` — Python and `say`, not an oMLX seat.
- `tob hc` — forwards to Herdr Core. `hc` with the same arguments is the same command.

## 8. Herdr templates

Live templates are `~/.config/herdr-core/templates/`. The repo copies are
`herdr-templates/`. Seated templates: `flint-worker`, `flint-reviewer`,
`glm53-orchestrator`, `qwen38-reviewer`, `qwen38-checker`, `inkling2-reviewer`.

```sh
tob hc run --bg --name w-issue --cwd . flint-worker "add the feature"
```

Ollama and Nemotron templates (`nemotron-orchestrator`, `nemotron-reviewer`) are
retired; do not recreate them. No Herdr template runs Claude.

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

### How HF models differ from oMLX
- oMLX serves MLX checkpoints from `~/.omlx/ready`.
- Ollama is retired; do not launch `ollama/` models.
- HF models are raw weights (safetensors/ONNX/GGUF) you run with your own inference stack (diffusers for image, Piper/ONNXRuntime for voice, llama.cpp/MLX for text). They do **not** run through oMLX unless someone converted and published them there.

### To unblock flux images
Run `huggingface-cli login`, accept the FLUX terms on HF, then re-run `tob image generate --model flux-schnell` (10 more images were blocked).

## Context windows

The Pi window is 131,072 tokens for every model.

Why: oMLX refuses GLM-5.3 prompts above about 197K tokens
(`jundot/omlx#5420`). The Pi window of 131,072 keeps GLM under that line.

| Model (Pi id `omlx/…`) | Native max context | Pi contextWindow / maxTokens |
|---|---|---|
| `GLM-5.3-Flash-oQ6e-mtp` | 1,048,576 | 131,072 / 32,768 |
| `Qwen3.8-27B-oQ6e-mtp` | 262,144 | 131,072 / 32,768 |
| `Inkling-2-Mini-oQ4e-mtp` | 1,048,576 | 131,072 / 32,768 |
| `flint-oQ4e` | 262,144 | 131,072 / 32,768 |

A cold 130K-token GLM prompt took 68 s to the first token.

## Thinking and effort

Pi sends its thinking level as `reasoning_effort`.

Each model's chat template reads it differently.

- Pi's default level is `medium`. `defaultThinkingLevel` is unset in `~/.pi/agent/settings.json`.
- The Herdr templates use `:high`.

| Model | Values its template accepts | Thinking off? | Pi `medium` (default) means | Pi `:high` (templates) means |
|---|---|---|---|---|
| GLM-5.3-Flash | `low`, `high`; anything else becomes `max` | no (`off` and `none` also become `max`) | `max`: the most thinking, the slowest | `high` |
| Qwen3.8 27B | off (`none`), `low`, `medium`, `xhigh` (the default) | yes | `medium` | `high` is not one of its values; oMLX accepts it without error, so it probably falls back to `xhigh` (unverified) |
| Inkling-2-Mini | a number 0.0 to 0.99 (default 0.9), or `low`, `medium`, `high`, `xhigh` | no | `medium` | `high`: the longest thinking in a test (516 chars against 110 for `low`) |
| Flint | none: its template ignores effort | no, it always thinks | no effect | no effect |

Recommended, not applied: add a `thinkingLevelMap` per model in `~/.pi/agent/models.json` so the levels mean the same thing everywhere:

- GLM: `medium` → `high`
- Qwen: `high` → `xhigh` and `off` → `none`

Cross-check: the live `tob omlx status` shows Inkling reasoning_effort values of low, medium, high, xhigh, max, while the table above lists a 0.0-0.99 number or low/medium/high/xhigh. Treat the table as the source and the live output as unverified.
