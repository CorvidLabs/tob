---
title: oMLX Models — tob model inventory & capability map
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

# oMLX Models — tob model inventory & capability map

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
| Orchestrator and second reviewer | `omlx/GLM-5.3-Flash-oQ4e-mtp` | `glm53-orchestrator`, `glm53-reviewer` | Runs the Chough process, delegates code to DeepSeek and review to Qwen4; `qwen38-checker` before every human gate. `glm53-reviewer` is the second, other-family review, run only while no other GLM work runs: oMLX serves GLM best one request at a time. |
| Primary worker / deep reviewer | `omlx/DeepSeek-V4.1-Flash-1017-GSQ-RCO-Coder-MLX` | `deepseek-worker`, `deepseek-reviewer` | Worker implements one scoped coding task with a test, in its own clone. Deep reviewer only on a diff DeepSeek did not write; does not approve anything. |
| Primary reviewer / everyday chat / checker | `omlx/Qwen4-35B-A3B-oQ6e-mtp` | `qwen38-reviewer`, `qwen38-checker` | Primary reviewer; pair with `glm53-reviewer` from another family. An empty final message is a failed review. Checker: before every human gate. |

Council: one model per family: GLM-5.3-Flash, Qwen4 35B A3B and DeepSeek V4.1 Flash Coder. Inkling-2-Mini, Inkling-2-Small and both Flint builds are retired.

Ollama and Nemotron are retired. Do not launch `ollama/` models or `nemotron-*` templates.

## 2. Retired models

Ollama and Nemotron are retired as of 2026-11-20. No Herdr template runs Claude.

| Retired | Why retired |
|---|---|
| `nemotron-super-128k`, `nemotron-3.5-super` | Nemotron retired; the orchestrator is now `omlx/GLM-5.3-Flash-oQ4e-mtp` (`glm53-orchestrator`). |
| `qwen3.8-128k` | Same Qwen family as the seated `omlx/Qwen4-35B-A3B-oQ6e-mtp`; redundant. |
| `flint-128k` | Same Flint family as the formerly seated `omlx/flint-oQ4e` (removed 2026-12-06); redundant. |

Earlier removals from the local set on 2026-11-20: `qwen2.5-coder:32b` (context 32k),
`glm-4.7-flash` (thinking often returned an empty answer), `glm4:9b` (illegal Swift),
`flint:40b`, `qwen3.8:27b` (redundant 128k-family variants).

## 3. What each seated model is for

### `omlx/GLM-5.3-Flash-oQ4e-mtp` — orchestrator
- **Role:** runs the Chough process, delegates code to the worker and review to the primary reviewer; `qwen38-checker` before every human gate.
- **Constraint:** must not run `specsync change approve` or `chough checkpoint --close-gate`. Stops for Leif. An empty final message is a failed review. GLM-5.3-Flash runs at 57 tok/s and is best with one request at a time; `qwen38-checker` before every human gate; it must never approve, write product code, or close a gate.

### `omlx/DeepSeek-V4.1-Flash-1017-GSQ-RCO-Coder-MLX` — worker and deep reviewer
- **Role:** `hc run --bg --name w-<issue> --cwd <dir> deepseek-worker "<task>"`. `deepseek-reviewer` only for a diff DeepSeek did not write.
- **Constraint:** skips Chough paperwork unless the prompt contains the rules. Does not approve anything. ~50 tok/s live (2026-12-06).

### `omlx/Qwen4-35B-A3B-oQ6e-mtp` — primary review, everyday chat, checker
- **Role:** primary reviewer for complex work and everyday chat; `qwen38-checker` before every human gate.
- **Constraint:** pair with `glm53-reviewer` from another family; an empty final message is a failed review.

### `omlx/GLM-5.3-Flash-oQ4e-mtp` as `glm53-reviewer` — second reviewer
- **Role:** second, independent review from another model family (Inkling-2-Mini held this seat until 2026-11-21).
- **Constraint:** run it only while no other GLM work runs; oMLX serves GLM best one request at a time.

## 4. Tool matrix

Any seated model can shell out to `chough`, `specsync`, and `hi` as the real binaries, and to `tob context`, `tob vault`, and `tob hc`. `tob` does not forward chough, specsync, or hi. Image and voice are not model seats.

| Seat | Template |
|---|---|
| Worker | `deepseek-worker` |
| Deep review | `deepseek-reviewer` |
| Orchestrator | `glm53-orchestrator` |
| Primary review | `qwen38-reviewer` |
| Checker | `qwen38-checker` |
| Second review | `glm53-reviewer` |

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
- `tob vault` — the one agent vault (`~/Vault`, override with `TOB_VAULT`): init/add/new/find/ls/index/sync/push/path over the agent notes and human notes.
- `tob image` / `tob voice` — Python and `say`, not an oMLX seat.
- `tob hc` — forwards to Herdr Core. `hc` with the same arguments is the same command.

## 8. Herdr templates

Live templates are `~/.config/herdr-core/templates/`. The repo copies are
`herdr-templates/`. Seated templates: `deepseek-worker`, `deepseek-reviewer`,
`glm53-orchestrator`, `glm53-reviewer`, `qwen38-reviewer`, `qwen38-checker`.

```sh
tob hc run --bg --name w-issue --cwd . deepseek-worker "add the feature"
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

## Context windows (measured 2026-11-21, final settings)

Every team model has a **256K window (262,144 tokens)** in Pi's `omlx` provider. Pi compacts the conversation when it reaches `window − reserve`. The reserve is set per model in `~/.pi/agent/settings.json` → `compaction.modelOverrides`. Pi's default reserve is 16,384, which leaves a thinking model only about 12K tokens of output on the last turn before compaction, so long answers get cut off.

| Model (`omlx/…`) | Native max | `contextWindow` | `maxTokens` | Compaction reserve → compacts above |
|---|---|---|---|---|
| `GLM-5.3-Flash-oQ4e-mtp` | 1,048,576 | 262,144 | 65,536 | 49,152 → 212,992 |
| `Qwen3.8-27B-oQ6e-mtp` | 262,144 | 262,144 | 32,768 | 40,960 → 221,184 |
| `flint-oQ4e` | 262,144 | 262,144 | 65,536 | 40,960 → 221,184 |

**Needle recall** (one fact at 40% depth, low reasoning effort, on a shared GPU, so the times are upper bounds):

| Model | 128K | 200K | 250K/256K | 300K | 480K |
|---|---|---|---|---|---|
| GLM-5.3-Flash | ✓ 1.6 min | ✓ 4.7 min | ✓ 6.2 min | ✓ 7.3 min | served, reply was garbage (10.4 min) |
| Qwen3.8 27B | ✓ 2.5 min | ✓ 1.3 min | ✓ 10.7 min | — | — |
| Flint | ✓ 1.4 min | ✓ 2.8 min | ✓ 2.1 min | — | — |

**Why 256K:**
- **GLM.** Recall held to 300K but failed at 480K, and the first token takes minutes past 256K on a cold prompt. Z.ai ran its own agent evals at 300–400K, so a window of up to ~327K may be worth a clean-GPU test later. The `omlx-512k` and `omlx-1m` Pi providers stay only for deliberate experiments.
- **Qwen and Flint.** 262,144 is their native maximum. Qwen ran its agent evals at 256K. Flint's maker says "stay within 256K"; its card asks for at least 32K of output, and it was evaluated up to 81,920.
- **Single-needle recall overstates usable context.** The makers' multi-needle scores at 256–512K are 38–46%.

**The old ~197K refusal** (`jundot/omlx#5420`) did not reproduce on 0.8.2: oMLX served 205K, 300K and 480K. That is most likely because this Mac's `prefill_priority` is `"context"`, not because of a code fix, so it can come back after benchmark runs that leave "Full Speed" pinned.

Raw results: `~/local-ai-bakeoff/context-tests-2026-11-21/recall.jsonl`.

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

## 4-bit and DFlash test (2026-11-21)

Measured on this Mac with one model loaded at a time and nothing else on the GPU. The script is
`~/local-ai-bakeoff/speed-2026-11-21/bench.py`; the Swift port is #18.
- **Short:** a ~15-token prompt, 256 tokens out, median of 5 (TensorFold's workload).
- **Longer:** a ~3K-token prompt, 600 tokens out.
- **Prefill:** a ~40K-token prompt.
- **Temperature:** 0.
- **Prompts:** each starts with a random tag, so the SSD cache never serves a repeat.

| Config | Short tok/s | Longer tok/s | Prefill tok/s | On disk |
|---|---|---|---|---|
| GLM 6-bit (oQ6e, MTP) | 55.1 | 49.5 | 1,929 | 246 GB |
| **GLM 4-bit (oQ4e, MTP)** | **65.9** | **60.5** | **2,098** | **174 GB** |
| Qwen 6-bit (oQ6e, MTP) | 65.8 | 64.7 | 1,404 | 22 GB |
| **Qwen 6-bit + DFlash** | **69.6** | **77.4** | 1,430 | 22 GB + 3.6 GB drafter |
| Qwen 4-bit (oQ4e, MTP) | 78.5 | 76.4 | 1,570 | 16 GB |
| Qwen 4-bit + DFlash | 83.3 | 86.0 | 1,588 | 16 GB + 3.6 GB drafter |

- **DFlash replaces MTP.** oMLX allows one speculative path per model (`mtp_enabled` and `dflash_enabled` can't both be true).
  - At agent temperature (1.0, Qwen's default), Qwen 6-bit got 70.2 tok/s with DFlash and 70.8 with MTP on short answers (median of 5), and about 85 vs 73 on longer ones (2 runs, noisy).
  - Speculative decoding doesn't change the output, only the speed.
- **Quality of the 4-bit models:**
  - **Needle recall:** GLM 4-bit and Qwen 4-bit both answered right at 128K and 200K.
  - **Planted-bug review set** (8 bugs):
    - GLM 4-bit scored 90 (8/8 and one false finding), the same as GLM 6-bit.
    - Qwen 6-bit scored 100; Qwen 4-bit scored 96, half-missing one bug by calling the code right and the doc wrong.

**Decided by Leif, 2026-11-21:**
- **GLM moves to 4-bit:** 20% faster, 72 GB smaller, same review score.
- **Qwen stays 6-bit, with DFlash on:** the stronger reviewer, and its memory is small either way.
- **Deleted:** GLM 6-bit, Qwen 4-bit, Inkling-2-Mini and `flint-int4`, about 299 GB.
- **On disk now:** GLM 4-bit, Qwen 6-bit plus the DFlash drafter, and Flint, 222 GB in all.

To turn DFlash off again: `PUT /admin/api/models/Qwen3.8-27B-oQ6e-mtp/settings` with `{"dflash_enabled": false, "mtp_enabled": true}`, using the main key.
