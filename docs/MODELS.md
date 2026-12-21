---
title: oMLX Models — tob model inventory & capability map
date: 2026-12-08
author_model: omlx/Qwen4-35B-A3B-oQ6e-mtp
family: Alibaba
role: general agent
kind: doc
tags: [model:qwen4, family:alibaba, role:general-agent, needs-review]
sources: [~/local-ai-bakeoff/onboarding-2026-11-21/MODEL-FACTS-2026-11-21.md, ~/local-ai-bakeoff/omlx-vs-ollama-2026-11-20/GRADES.md, ~/Agents/vault/inbox/2026-11-20-*.md, ~/Vault/agents/inbox/2026-12-07-model-team-seats-2026-12-06-*.md, .build/debug/tob omlx status]
agent_review: {by: omlx/Qwen3.8-27B-oQ6e-mtp (qwen38-reviewer), date: 2026-11-21, verdict: pass, notes: changes on first review (4 findings), fixed in bb122b8; pass on re-check}
updates: [{by: omlx/Qwen4-35B-A3B-oQ6e-mtp (qwen4-worker), date: 2026-12-08, what: re-seated to the 2026-12-06/07 team (Flint and Qwen3.8 retired, Ternary-Bonsai seated, Qwen3-Coder-Next removed), corrected the context-window table and template names, marked the 2026-11-21 measurement sections historical, agent_review: pending}, {by: pi worker (hc t14z), date: 2026-12-09, what: pointed the seated roster at team.toml as operative — the roster moved out of product code into the tob config directory; guide, dashboard and onboard render from the file, agent_review: pending}]
human_review: pending
---

# oMLX Models — tob model inventory & capability map

This document catalogs the oMLX models on an Apple Silicon Mac and the seats `tob` actually uses. The current team is all on oMLX at
http://127.0.0.1:8000/v1 (Pi provider `omlx`). The seated team changed on
2026-12-04 (Qwen3.8 → Qwen4-35B-A3B), 2026-12-06 (Flint removed, Ternary-Bonsai
seated) and 2026-12-07 (Qwen3-Coder-Next removed); sections marked
*historical* describe the teams and measurements of that time. No Herdr template
runs Claude. `tob guide models` prints the same seats.

No local model remembers Chough. `chough checkpoint` is a gate. Native status
decides it. It is not a save point you can roll back. Put the house rules in the prompt.

## 1. Seated models

The operative roster is the config file `team.toml` in the tob config directory
(`~/.config/tob/team.toml`, `TOB_CONFIG_HOME` override): `tob guide models`,
the dashboard roster and `tob onboard`'s seats all render from that file, and
seat swaps are config edits — never code PRs. A missing file renders the
shipped default; a row naming a model the server does not serve is marked
unseated, never silently dropped. The shipped default is the current oMLX team
(seats set by Leif 2026-12-06, amended 2026-12-07); this table documents it:

| Seat | Model | Template | Role |
|---|---|---|---|
| Orchestrator | `omlx/GLM-5.3-Flash-oQ4e-mtp` | `glm53-orchestrator` | Runs the Chough process, delegates code to the worker seats and review to the reviewer family; `qwen4-checker` before every human gate. Never writes product code. |
| Planner | `omlx/GLM-5.3-Flash-oQ4e-mtp` | `glm53-planner` | Plans and decomposes a task into scoped steps, files, and constraints for a worker seat. Read-only over code. |
| Second reviewer (other family) | `omlx/GLM-5.3-Flash-oQ4e-mtp` | `glm53-reviewer` | An independent second review from another family. Only while no other GLM work runs: oMLX serves GLM best one request at a time. |
| General agent / everyday chat | `omlx/Qwen4-35B-A3B-oQ6e-mtp` | `qwen4-worker` | Codes, plans, review support, docs — tasks that mix code with the Chough/SpecSync workflow or need judgment. Pi's default chat model. |
| Primary reviewer | `omlx/Qwen4-35B-A3B-oQ6e-mtp` | `qwen4-reviewer` | Read-only review of a diff; pair with `glm53-reviewer` from another family. An empty final message is a failed review. |
| Checker | `omlx/Qwen4-35B-A3B-oQ6e-mtp` | `qwen4-checker` | Read-only check of records and diff before every human gate. |
| Worker (intern, coding) | `omlx/Ternary-Bonsai-2.5-27B-mlx-2bit` | `bonsai-worker` | Small, tightly-scoped coding tasks with a test, in its own clone. Always use the full model id — the short name `Ternary-Bonsai-2.5-27B` returns 404. |
| Deep reviewer (intern, review) | `omlx/Ternary-Bonsai-2.5-27B-mlx-2bit` | `bonsai-reviewer` | Review support on a diff the Bonsai seat did not write. Does not approve anything. |

Council: one model per family: GLM-5.3-Flash (Zhipu), Qwen4-35B-A3B (Alibaba) and
Ternary-Bonsai (Bitnet).

`qwen4-writer` (Qwen4) writes its own docs and knowledge; the vault seats
(`vault-*`) and `tob-live-smoke` also run on Qwen4. The old `qwen38-*` template
names are gone — the checker before every human gate is `qwen4-checker`.

## 2. Retired models

Do not launch retired models. No Herdr template runs Claude.

| Retired | When | Why |
|---|---|---|
| `Qwen3-Coder-Next-80B-MLX-4bit` | 2026-12-07 | Scored 0 on the 2026-12-07 review benchmark and cut corners coding; removed from the team by Leif. |
| Flint (`flint-oQ4e`) | 2026-12-06 | Leif: "I NEED to replace and remove Flint"; weights deleted. Ternary-Bonsai took the worker seat. |
| Qwen3.8 27B (`Qwen3.8-27B-oQ6e-mtp`) | 2026-12-04 | Swapped to Qwen4-35B-A3B by Leif. |
| Inkling-2-Mini, Inkling-2-Small | 2026-11-21 | Removed from the local set. |
| DeepSeek-V4.1-Flash | weights deleted 2026-12-08 | Held a worker template in the old repo copies; retired from the team before deletion. |
| Ollama, Nemotron, Gemma | 2026-11-20 | Retired runtimes/families; do not launch `ollama/` models or `nemotron-*` templates. |

**Historical (2026-11-20):** Ollama and Nemotron were retired as of 2026-11-20.

| Retired | Why retired |
|---|---|
| `nemotron-super-128k`, `nemotron-3.5-super` | Nemotron retired; the orchestrator is now `omlx/GLM-5.3-Flash-oQ4e-mtp` (`glm53-orchestrator`). |
| `qwen3.8-128k` | Same Qwen family as the then-seated `omlx/Qwen3.8-27B-oQ6e-mtp`; redundant. |
| `flint-128k` | Same Flint family as the then-seated `omlx/flint-oQ4e`; redundant. |

Earlier removals from the local set on 2026-11-20: `qwen2.5-coder:32b` (context 32k),
`glm-4.7-flash` (thinking often returned an empty answer), `glm4:9b` (illegal Swift),
`flint:40b`, `qwen3.8:27b` (redundant 128k-family variants).

## 3. What each seated model is for

### `omlx/GLM-5.3-Flash-oQ4e-mtp` — orchestrator, planner, second reviewer
- **Role:** runs the Chough process, delegates code to the worker and review to the primary reviewer; `qwen4-checker` before every human gate. `glm53-planner` decomposes a task into scoped steps, files, and constraints; `glm53-reviewer` is the second, other-family review.
- **Constraint:** must not run `specsync change approve` or `chough checkpoint --close-gate`. Stops for Leif. It must never approve, write product code, or close a gate. GLM-5.3-Flash runs at about 66 tok/s (4-bit) and is best with one request at a time — start `glm53-reviewer` only while no other GLM work runs.

### `omlx/Qwen4-35B-A3B-oQ6e-mtp` — general agent, primary reviewer, checker
- **Role:** `qwen4-worker` codes, plans and writes docs; `qwen4-reviewer` is the primary reviewer; `qwen4-checker` checks records and the diff before every human gate. Pi's everyday chat model.
- **Constraint:** pair the reviewer with `glm53-reviewer` from another family; an empty final message is a failed review.

### `omlx/Ternary-Bonsai-2.5-27B-mlx-2bit` — worker and deep reviewer
- **Role:** `hc run --bg --name w-<issue> --cwd <dir> bonsai-worker "<task>"` for small, tightly-scoped tasks. `bonsai-reviewer` for review support on a diff Bonsai did not write.
- **Constraint:** always use the full model id — the short name `Ternary-Bonsai-2.5-27B` returns 404. Slower than the other seats (~17–28 tok/s at 2-bit); give it small tasks. Does not approve anything.

### `omlx/GLM-5.3-Flash-oQ4e-mtp` as `glm53-reviewer` — second reviewer
- **Role:** second, independent review from another model family (Inkling-2-Mini and Flint held reviewer seats before 2026-11-21/2026-12-06).
- **Constraint:** run it only while no other GLM work runs; oMLX serves GLM best one request at a time.

## 4. Tool matrix

Any seated model can shell out to `chough`, `specsync`, and `hi` as the real binaries, and to `tob context` and `tob vault`. `tob` does not forward chough, specsync, or hi — and the raw `hc` passthrough is retired (TOB-15): `tob hc …` refuses plainly and points at `tob agent` / `tob task` / `tob harness run`. Image and voice are not model seats.

| Seat | Template |
|---|---|
| Orchestrator | `glm53-orchestrator` |
| Planner | `glm53-planner` |
| Second review | `glm53-reviewer` |
| General agent | `qwen4-worker` |
| Primary review | `qwen4-reviewer` |
| Checker | `qwen4-checker` |
| Writer | `qwen4-writer` |
| Worker | `bonsai-worker` |
| Deep review | `bonsai-reviewer` |

## 5. How to add / pull a model

Pull or refresh the oMLX weights, then point Pi at the oMLX provider
(`http://127.0.0.1:8000/v1`). oMLX models run through the oMLX server, not Ollama's
GGUF runtime.

## 6. Token speed

Token speeds are measured in the oMLX-vs-Ollama bakeoff at
`~/local-ai-bakeoff/omlx-vs-ollama-2026-11-20/`. The grades are in
`~/local-ai-bakeoff/omlx-vs-ollama-2026-11-20/GRADES.md`. The newest graded round
for the current seats is `~/local-ai-bakeoff/bench-2026-12-07/GRADES.md`
(Qwen4 and Bonsai graded there; Qwen3-Coder-Next scored 0 on review and was
removed).

## 7. How this ties into `tob`

- `tob env` and `tob guide models` print the seats.
- `tob context` — per-domain memory under `.tob/context/`.
- `chough`, `specsync`, and `hi` — run the real binaries. `tob` does not forward them.
- `tob vault` — the one agent vault (`~/Vault`, override with `TOB_VAULT`): init/add/new/find/ls/index/sync/push/path over the agent notes and human notes.
- `tob image` / `tob voice` — Python and `say`, not an oMLX seat.
- `tob hc` — retired (TOB-15): refuses plainly and points at `tob agent` / `tob task` / `tob harness run`. The `hc` binary stays installed for tob's herdr backend and the surfaces that remain on it (attach, keys, and the q-14-1 inventory step-7 residue).

## 8. Herdr templates

Live templates are `~/.config/herdr-core/templates/` — that directory is
authoritative. The repo copies are `herdr-templates/` and carry the current
set: `glm53-*`, `qwen4-*`, `bonsai-*`, `grok-advisor`, `qwen-coder-worker`,
`tob-live-smoke` and `vault-*`; the retired `flint-*`, `qwen38-*`,
`deepseek-*` and `nemotron-*` files are gone. Seated team templates:
`glm53-orchestrator`, `glm53-planner`, `glm53-reviewer`, `qwen4-worker`,
`qwen4-reviewer`, `qwen4-checker`, `qwen4-writer`, `bonsai-worker`,
`bonsai-reviewer`.

```sh
tob harness run <seat> "add the feature" --cwd .    # a seat from tob.toml carrying the template (hc run --bg … stays for the surfaces that remain on hc)
```

Retired template families (`flint-*`, `qwen38-*`, `deepseek-*`, `nemotron-*`)
must not be recreated or launched. No Herdr template runs Claude.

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

## Context windows (table re-seated 2026-12-08; measurements 2026-11-21)

Every team model has a **256K window (262,144 tokens)** in Pi's `omlx` provider. Pi compacts the conversation when it reaches `window − reserve`. The reserve is set per model in `~/.pi/agent/settings.json` → `compaction.modelOverrides`. Pi's default reserve is 16,384, which leaves a thinking model only about 12K tokens of output on the last turn before compaction, so long answers get cut off.

| Model (`omlx/…`) | Native max | `contextWindow` | `maxTokens` | Compaction reserve → compacts above |
|---|---|---|---|---|
| `GLM-5.3-Flash-oQ4e-mtp` | 1,048,576 | 262,144 | 65,536 | 49,152 → 212,992 |
| `Qwen4-35B-A3B-oQ6e-mtp` | 1,048,576 | 262,144 | 32,768 | 40,960 → 221,184 |
| `Ternary-Bonsai-2.5-27B-mlx-2bit` | 262,144 | 262,144 | 32,768 | 16,384 (Pi default) → 245,760 |

Native maxima from the live server (`tob omlx status`, 2026-12-08: GLM and Qwen
report `max_model_len` 1,048,576, Ternary 262,144); `contextWindow` and
`maxTokens` from `~/.pi/agent/models.json`; reserves from
`compaction.modelOverrides` — Ternary has no override, so Pi's 16,384 default
applies. Pi seats all three models at 262,144 (256K) regardless of native max.

**Needle recall** (*historical, 2026-11-21 — measured on the team seated then;
Qwen3.8 and Flint are retired*): one fact at 40% depth, low reasoning effort, on a shared GPU, so the times are upper bounds:

| Model | 128K | 200K | 250K/256K | 300K | 480K |
|---|---|---|---|---|---|
| GLM-5.3-Flash | ✓ 1.6 min | ✓ 4.7 min | ✓ 6.2 min | ✓ 7.3 min | served, reply was garbage (10.4 min) |
| Qwen3.8 27B | ✓ 2.5 min | ✓ 1.3 min | ✓ 10.7 min | — | — |
| Flint | ✓ 1.4 min | ✓ 2.8 min | ✓ 2.1 min | — | — |

**Why 256K** (*historical rationale, measured 2026-11-21 on the team seated then*):
- **GLM.** Recall held to 300K but failed at 480K, and the first token takes minutes past 256K on a cold prompt. Z.ai ran its own agent evals at 300–400K, so a window of up to ~327K may be worth a clean-GPU test later. The `omlx-512k` and `omlx-1m` Pi providers stay only for deliberate experiments.
- **Qwen and Flint (as seated 2026-11-21).** 262,144 was their native maximum then. Qwen ran its agent evals at 256K. Flint's maker says "stay within 256K"; its card asks for at least 32K of output, and it was evaluated up to 81,920. (Qwen4-35B-A3B now reports a 1,048,576 native max; Pi still seats it at 262,144.)
- **Single-needle recall overstates usable context.** The makers' multi-needle scores at 256–512K are 38–46%.

**The old ~197K refusal** (`jundot/omlx#5420`) did not reproduce on 0.8.2: oMLX served 205K, 300K and 480K. That is most likely because this Mac's `prefill_priority` is `"context"`, not because of a code fix, so it can come back after benchmark runs that leave "Full Speed" pinned.

Raw results: `~/local-ai-bakeoff/context-tests-2026-11-21/recall.jsonl`.

## Thinking and effort (*table historical, 2026-11-21*)

Pi sends its thinking level as `reasoning_effort`.

Each model's chat template reads it differently.

- Pi's default level is `medium`. `defaultThinkingLevel` is unset in `~/.pi/agent/settings.json`.
- The Herdr templates use `:high`.

The table below was measured on the team seated 2026-11-21 (Qwen3.8,
Inkling-2-Mini and Flint are retired); it has not been re-measured for
Qwen4-35B-A3B or Ternary-Bonsai. The live server currently reports reasoning
levels `low`/`high` for GLM and `off`/`low`/`medium`/`xhigh` for Ternary;
`tob omlx status` is the live source.

| Model | Values its template accepts | Thinking off? | Pi `medium` (default) means | Pi `:high` (templates) means |
|---|---|---|---|---|
| GLM-5.3-Flash | `low`, `high`; anything else becomes `max` | no (`off` and `none` also become `max`) | `max`: the most thinking, the slowest | `high` |
| Qwen3.8 27B | off (`none`), `low`, `medium`, `xhigh` (the default) | yes | `medium` | `high` is not one of its values; oMLX accepts it without error, so it probably falls back to `xhigh` (unverified) |
| Inkling-2-Mini | a number 0.0 to 0.99 (default 0.9), or `low`, `medium`, `high`, `xhigh` | no | `medium` | `high`: the longest thinking in a test (516 chars against 110 for `low`) |
| Flint | none: its template ignores effort | no, it always thinks | no effect | no effect |

Recommended, not applied: add a `thinkingLevelMap` per model in `~/.pi/agent/models.json` so the levels mean the same thing everywhere:

- GLM: `medium` → `high`
- Qwen: `high` → `xhigh` and `off` → `none`

Cross-check (2026-11-21, historical): the then-live `tob omlx status` showed Inkling reasoning_effort values of low, medium, high, xhigh, max, while the table listed a 0.0-0.99 number or low/medium/high/xhigh. Inkling and Flint are retired; the live seated models are GLM-5.3-Flash and Qwen4-35B-A3B (Qwen4 reports `reasoning_levels: []` on the live server — oMLX accepts the field without applying a level map), so re-measure before trusting any level mapping today.

## 4-bit and DFlash test (*historical, 2026-11-21*)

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
- **On disk now:** GLM 4-bit, Qwen 6-bit plus the DFlash drafter, and Flint, 222 GB in all. (*Historical: since then Qwen3.8, Flint, DeepSeek-V4.1-Flash, Inkling-2-Mini and Qwen3-Coder-Next were removed; the seated set is GLM-5.3-Flash-oQ4e-mtp, Qwen4-35B-A3B-oQ6e-mtp and Ternary-Bonsai-2.5-27B-mlx-2bit.*)

To turn DFlash off again (*historical — the named model is retired*): `PUT /admin/api/models/Qwen3.8-27B-oQ6e-mtp/settings` with `{"dflash_enabled": false, "mtp_enabled": true}`, using the main key.
