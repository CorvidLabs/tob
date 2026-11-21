---
title: ComfyUI next to tob image
date: 2026-11-21
author_model: claude-code (Claude Opus 5.5), coordinator
family: Anthropic
role: coordinator
kind: doc
tags: [images, comfyui, needs-review]
sources: [commands run 2026-11-21 (install, API test runs, du of the Hugging Face cache), local-tools #19, #22]
agent_review: pending
human_review: pending
---

# ComfyUI next to `tob image`

Leif's choice (2026-11-21): **keep both.**
- **`tob image`** stays the main command-line tool. It runs all seven models with Python diffusers.
- **ComfyUI** is for visual node workflows and experiments.

## What's installed
- **ComfyUI v0.46.0** (Comfy-Org/ComfyUI, GPL-3.0) in `~/ComfyUI`. It has its own Python 3.13 venv, with torch 2.15.0 on the GPU (MPS).
- **Localhost only:** `--listen 127.0.0.1 --port 8188`.
- **Core nodes only.** No ComfyUI-Manager and no custom nodes: those run third-party code.
- **It runs in a Herdr terminal** that outlives the session:
  ```
  hc run --bg --outlive-parent --name comfyui --cwd ~/ComfyUI -- ~/ComfyUI/.venv/bin/python main.py --listen 127.0.0.1 --port 8188
  ```
  It doesn't start at login.

## Models (no extra downloads)
`tob image`'s models are already in the Hugging Face cache, about 178 GB in diffusers format. ComfyUI's core **DiffusersLoader** node can read the SD and SDXL folders directly, so they are linked into `~/ComfyUI/models/diffusers/`.

| In ComfyUI | Loader | Good settings | Measured (2026-11-21) |
|---|---|---|---|
| SD 1.5 (`v1-5-pruned-emaonly.safetensors`) | Load Checkpoint | 512×512, 20–30 steps | 8.1 s cold, 2.0–4.5 s warm |
| `sdxl-base-1.0` | DiffusersLoader | 1024×1024, 25 steps, CFG 7 | 17.7 s cold, 12.1 s warm |
| `sdxl-turbo` | DiffusersLoader | 512×512, 1–4 steps, CFG 1.0 | not measured yet |

**FLUX and Qwen-Image** need ComfyUI's own repackaged files: a separate model, text encoder and VAE. They aren't set up.

## Calling it from code
Send `POST http://127.0.0.1:8188/prompt` with `{"prompt": <workflow in API format>}`, then poll `GET /history/<prompt_id>`. Images are saved to `~/ComfyUI/output/`. `tob image --backend comfyui` is planned (local-tools #19).

## Related
- **`tob image list-models`** says "none are installed yet", but all seven are installed. local-tools #22 makes it detect installed models.
