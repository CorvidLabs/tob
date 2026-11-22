# Changelog — ComfyUI backend for `tob image` and `tob image status`

- **`tob image generate --backend comfyui`** — drive the local ComfyUI server
  (`http://127.0.0.1:8188`) for text-to-image (#19): `GET /system_stats` health probe, a
  text-to-image API-format workflow build in TobKit (sd15 via `CheckpointLoaderSimple`,
  sdxl / sdxl-turbo via `DiffusersLoader`, joined `CLIPTextEncode`, per-model latent size,
  `KSampler` with the measured steps/CFG and `--seed`, `VAEDecode`, `SaveImage` with
  `filename_prefix tob/image`), `POST /prompt` queue with `client_id "tob"`, poll of
  `GET /history/<prompt_id>` bounded by `--timeout` (default 1800), download via `GET /view`
  and save to `<out>/<YYYYmmdd-HHMMSS>-<slug>-comfyui.png`. Only sd15, sdxl and sdxl-turbo are
  wired; other models print the supported list and exit 1. The default `--backend diffusers`
  shell-out to `tools/image-gen.py` is unchanged.
- **`tob image status`** — probe the local ComfyUI server once via `GET /system_stats`:
  up → `ComfyUI is up at <url>` plus a short summary (version, first device name/VRAM);
  down → `ComfyUI isn't running at <url>; start it in the comfyui terminal` and exit 1.
  `--json` prints one compact sorted-key JSON object, stable across runs, with `version` and
  `device` null when absent or when down.

Refs: #19.
