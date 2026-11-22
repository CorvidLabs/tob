---
title: ComfyUI next to tob image
date: 2026-11-21
author_model: claude-code (Claude Opus 5.5), coordinator
family: Anthropic
role: coordinator
kind: doc
tags: [images, comfyui, needs-review]
sources: [commands run 2026-11-21 (install, API test runs, du of the Hugging Face cache), #19, #22]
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
Send `POST http://127.0.0.1:8188/prompt` with `{"prompt": <workflow in API format>}`, then poll `GET /history/<prompt_id>`. Images are saved to `~/ComfyUI/output/`. `tob image --backend comfyui` is planned (#19).

## `tob image 3d`

`tob image 3d <image>` turns a picture into a 3D model (`.glb`) by driving the local ComfyUI
image-to-3D workflow (`3d_pixal3d_trellis2_image_to_model`, ComfyUI 0.46) through the ComfyUI
HTTP API at `http://127.0.0.1:8188`:

1. **Health:** `GET /system_stats`. When ComfyUI isn't reachable, `tob image 3d` says so and
   exits 1.
2. **Upload:** `POST /upload/image` (multipart; fields `image` (the file), `type=input`,
   `subfolder=tob`, `overwrite=true`) → `{"name", "subfolder", "type"}`. The `LoadImage` value
   becomes `"<subfolder>/<name>"`.
3. **Queue:** `POST /prompt` with `{"prompt": <patched workflow>, "client_id": "tob"}` →
   `{"prompt_id", "number", "node_errors"}`. A non-empty `node_errors`, or an HTTP 400 with an
   error body, means failure.
4. **Wait:** poll `GET /history/<prompt_id>` every 2 s. It returns `{}` until the job finishes.
   When done: `status.status_str` is `"success"` or `"error"`, and `status.messages` holds
   `["execution_error", {...}]` on failure. The saved model is in
   `outputs["<Save3DAdvanced node id>"]["3d"] = [{"filename", "subfolder", "type": "output"}]`.
5. **Download:** `GET /view?filename=…&subfolder=…&type=output`.

The workflow is patched before queueing: the `LoadImage` input is set to the uploaded name, the
`Save3DAdvanced` `filename_prefix` becomes `3d/<name>`, and `--seed` sets `inputs.seed` on every
`KSampler`.

### Engine choice

`--engine pixal3d` (default) follows the picture closely (normal pictures give 53–77% depth; a
shaded 3D-toy render first gave 71% depth). `--engine trellis2` invents a full 3D shape — an option
to try; on flat pixel art it came out *flatter* than pixal3d (depth was 4% of width, versus 12% with
pixal3d).

> Flat pixel art (pixel art, icons, logos) comes out flat with a plain pixal3d run; restyle first
> with `--restyle "<description>"` (shaded 3D-toy render via qwen-image-2.1, then pixal3d → 71% depth).
> Keep `trellis2` as an option to try.

## Related
- **`tob image list-models`** says "none are installed yet", but all seven are installed. #22 makes it detect installed models.
