# Delta — image

Issue 19: drive the local ComfyUI server (`http://127.0.0.1:8188`) from `tob image`.
`tob image generate` gains `--backend comfyui`; a new `tob image status` reports whether
the ComfyUI server is up. The default backend stays the Python/diffusers shell-out, and
REQ-img-1…REQ-img-6 are unchanged. Leif's standing choices (2026-11-21, `docs/COMFYUI.md`):
keep both `tob image` (diffusers) and ComfyUI; ComfyUI runs localhost-only at port 8188;
FLUX and Qwen-Image are deliberately not set up in ComfyUI. Whether ComfyUI starts at
login is an open question left to Leif — this delta does not decide it.

## Added

### REQUIREMENT REQ-image-7

`tob image generate --backend comfyui` SHALL accept `--backend <diffusers|comfyui>` (default `diffusers`).
The `diffusers` backend SHALL behave exactly as REQ-img-4. With `--backend comfyui`, the
command SHALL drive the local ComfyUI HTTP API through `TobKit.ComfyUIClient`:

- Health first: `GET /system_stats`. When the server is not reachable, the command SHALL
  print `ComfyUI isn't running at <base url>; start it in the comfyui terminal` and exit 1.
- It SHALL build a text-to-image workflow in API format in TobKit, for the models ComfyUI
  has locally: `sd15` → `CheckpointLoaderSimple` with `v1-5-pruned-emaonly.safetensors`;
  `sdxl` → `DiffusersLoader` with `sdxl-base-1.0`; `sdxl-turbo` → `DiffusersLoader` with
  `sdxl-turbo` (the flat folder names under `~/ComfyUI/models/diffusers/`). The graph
  SHALL wire the joined prompt into the positive `CLIPTextEncode` and an empty negative
  into a second `CLIPTextEncode`, size the empty latent 512×512 for `sd15` and
  `sdxl-turbo` and 1024×1024 for `sdxl`, set `KSampler` to the shipped per-model defaults
  (sd15 25 steps CFG 7.0; sdxl 25 steps CFG 7.0; sdxl-turbo 4 steps CFG 1.0), write
  `--seed` (default random) into the sampler, and end `VAEDecode` → `SaveImage` with
  `filename_prefix` `tob/image`.
- It SHALL queue with `POST /prompt` and `client_id` `tob`. A non-empty `node_errors`
  reply, or an HTTP 400 with an error body, SHALL print the error and exit 1.
- It SHALL poll `GET /history/<prompt_id>` every 2 s, bounded by `--timeout` (default
  1800 s), printing `[tob image] waiting for ComfyUI… <n>s elapsed` about every 30 s
  while the job runs; a timeout SHALL print
  `[tob image] timed out after <n> seconds waiting for ComfyUI.` and exit 1. An
  `execution_error` status SHALL print the failure reason and exit 1.
- On success it SHALL download the `SaveImage` output via `GET /view?…` and write it to
  `<out>/<YYYYmmdd-HHMMSS>-<slug>-comfyui.png` (slug: non-alphanumerics to `-`, capped
  at 40 characters, edge dashes stripped, `image` when empty; UTC `en_US_POSIX`
  timestamp), then print `[tob image] saved: <path>`.
- Only `sd15`, `sdxl` and `sdxl-turbo` SHALL be supported by the comfyui backend; any
  other `--model` SHALL print which models the comfyui backend supports and exit 1.
- `--server <url>` SHALL override the base URL, default `http://127.0.0.1:8188`, with the
  same help wording as `tob image 3d`.

Acceptance Criteria:
- `tob image generate "a raven" --backend comfyui --model sdxl` against a running local
  ComfyUI saves one PNG under the output directory and exits 0.
- With the server down, both `tob image generate --backend comfyui` and
  `tob image status` exit 1 with the "isn't running" line (pinned by a handler test on an
  unreachable port). Satisfies TOB-2, TOB-6, TOB-9.

### REQUIREMENT REQ-image-8

`tob image status` SHALL probe `GET /system_stats` once and report whether the local
ComfyUI server is up:

- Up: print `ComfyUI is up at <base url>` and a short summary decoded from
  `system_stats`: the ComfyUI version and the first device's name and VRAM in GB, one
  line each, when present.
- Down: print `ComfyUI isn't running at <base url>; start it in the comfyui terminal`
  and exit 1. This is a new command, so TOB-6 governs with no legacy exit-0 behaviour.
- `--json` SHALL print one compact sorted-key JSON object
  `{"server":…,"up":…,"version":…,"device":…}` with `null` for absent values (and
  `up:false`, exit 1, when down); encoding the same state twice SHALL yield identical
  bytes.
- `--server <url>` SHALL override the base URL as in REQ-image-7.

Acceptance Criteria:
- `tob image status --json` parses as JSON, is stable across two encodes, and encodes
  `up:false` with exit 1 when the server is down (pinned by tests). Satisfies TOB-1,
  TOB-2, TOB-6, TOB-9.

## Modified

### SPEC SECTION Constraints

- **Local inference (TOB-5).** Generation runs entirely on this Mac (MPS, or the local
  ComfyUI server at `127.0.0.1:8188` for the comfyui backend). The one external contact
  is Hugging Face for model weights on first diffusers run — documented, and the only
  download in the module; no prompts or data leave the machine.
- **Loud failures (TOB-6).** Backend non-zero exits propagate to `tob`'s exit code with
  the status line; missing-script is the only exit-0 guidance path (diffusers backend).
- **Two backends, one default.** The diffusers script is the default generation path and
  its single entry point (REQ-img-4); `--backend comfyui` is the second generation path
  (REQ-image-7) and drives the local ComfyUI server through `TobKit.ComfyUIClient` — it
  never downloads models and never starts or restarts the server.
- **Disk, not RAM, is the constraint.** The table reports sizes so users choose by
  download footprint.

### SPEC SECTION Out of Scope

- The `/image` Pi command with its model picker — pi module
  (`pi-extensions/tob.ts`), which consumes `tob image list-models --json` and
  `tob image generate`.
- Model installation itself (`pip install`, HF logins): the setup guide points at it but
  does not perform it.
- Voice and everything else in the toolkit — other modules.
- Starting or restarting ComfyUI (including at login): Leif's open question; the
  comfyui backend only talks to a server Leif starts.