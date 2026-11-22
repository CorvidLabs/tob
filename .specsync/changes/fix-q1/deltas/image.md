# Delta — image

Quest q-1: `tob image generate --backend comfyui` fails for every model on the live
ComfyUI server (0.46.0 at 127.0.0.1:8188) with HTTP 400 `required_input_missing`:
`model_path` (DiffusersLoader) and `batch_size` (EmptyLatentImage). The 0.3.0 builder
and its tests share invented API shapes: `model_name` instead of `model_path`, no
`batch_size`, a `system_stats` decoder reading `system."ComfyUI Version"` where the
server sends `system.comfyui_version`, a `/prompt` stub returning `node_errors` with
HTTP 200 where the server sends them with 400, no probe request timeout, and a silent
8188 fallback for an unparseable `--server`. Fixtures are captured from the live
server by read-only GETs and committed as Swift string literals in
`Tests/TobKitTests/ComfyUIFixtures.swift` (`Package.swift` unchanged).

## Modified

### REQUIREMENT REQ-image-7

`tob image generate` SHALL accept `--backend <diffusers|comfyui>` with `diffusers` as the
default: without the option the command SHALL behave exactly as REQ-img-4, and the diffusers
shell-out SHALL remain the only generation path for that backend. `--backend comfyui` SHALL
be the second generation path, driving the local ComfyUI HTTP API through
`TobKit.ComfyUIClient`:

- Health first: `GET /system_stats`. When the server is not reachable, the command SHALL
  print `ComfyUI isn't running at <base url>; start it in the comfyui terminal` and exit 1.
- It SHALL build a text-to-image workflow in API format in TobKit, for the models ComfyUI
  has locally: `sd15` → `CheckpointLoaderSimple` with `v1-5-pruned-emaonly.safetensors`;
  `sdxl` → `DiffusersLoader` with `model_path sdxl-base-1.0`; `sdxl-turbo` →
  `DiffusersLoader` with `model_path sdxl-turbo` (the flat folder names under
  `~/ComfyUI/models/diffusers/`). `DiffusersLoader` SHALL send its folder as the required
  input `model_path` (never `model_name`); `CheckpointLoaderSimple` keeps `ckpt_name`.
  The graph SHALL wire the joined prompt into the positive `CLIPTextEncode` and an empty
  negative into a second `CLIPTextEncode`, size the `EmptyLatentImage` 512×512 for `sd15`
  and `sdxl-turbo` and 1024×1024 for `sdxl` with the required `batch_size: 1`, set
  `KSampler` to the shipped per-model defaults (sd15 25 steps CFG 7.0; sdxl 25 steps CFG
  7.0; sdxl-turbo 4 steps CFG 1.0), write `--seed` (default random) into the sampler, and
  end `VAEDecode` → `SaveImage` with `filename_prefix` `tob/image`.
- Link wiring SHALL be pinned and tested against the server's own `/object_info` schema
  captured from the live server: every required input present on every node, and every
  link pointing at a real output slot of the matching type — `KSampler.model = ["1",0]`,
  `KSampler.positive = ["2",0]`, `KSampler.negative = ["7",0]`,
  `KSampler.latent_image = ["3",0]`, `VAEDecode.samples = ["4",0]`,
  `VAEDecode.vae = ["1",2]`, `CLIPTextEncode.clip = ["1",1]`, `SaveImage.images = ["5",0]`.
- It SHALL queue with `POST /prompt` and `client_id` `tob`. On an HTTP 400 the client
  SHALL decode the reply body's `node_errors` object (not reject the reply before
  decoding it), and the command SHALL print one line per erroring node,
  `[tob image] ComfyUI rejected the workflow: node <id> (<class>) — <message>`, then
  exit 1 — never the bare `Error: ComfyUI returned HTTP 400: {…}`.
- It SHALL poll `GET /history/<prompt_id>` every 2 s, bounded by `--timeout` (default
  1800 s), printing `[tob image] waiting for ComfyUI… <n>s elapsed` about every 30 s
  while the job runs. The wait SHALL distinguish its failures: a timeout past the
  budget SHALL print `[tob image] timed out after <n> seconds waiting for ComfyUI.`;
  an unreachable server SHALL print the isn't-running line; an HTTP error SHALL print
  `ComfyUI returned HTTP <code>` with a body summary — each on its own line, exit 1.
  An `execution_error` status SHALL print the failure reason and exit 1.
- On success it SHALL download the `SaveImage` output via `GET /view?…` and write it to
  `<out>/<YYYYmmdd-HHMMSS>-<slug>-comfyui.png` (slug: non-alphanumerics to `-`, capped
  at 40 characters, edge dashes stripped, `image` when empty; UTC `en_US_POSIX`
  timestamp), then print `[tob image] saved: <path>`.
- Only `sd15`, `sdxl` and `sdxl-turbo` SHALL be supported by the comfyui backend; any
  other `--model` SHALL print which models the comfyui backend supports and exit 1.
- `--server <url>` SHALL override the base URL, default `http://127.0.0.1:8188`, with the
  same help wording as `tob image 3d`.

Acceptance Criteria:
- `swift test` covers, for each supported model, the graph built against the captured
  `/object_info` fixtures (every required input present, every link to a real output
  slot of the right type, the four pinned links), the HTTP 400 `node_errors` decode and
  per-node printing path, the three distinct wait-failure messages, and the status
  fixtures captured from the live server. Mutating `KSampler.model` to `["1",1]` or
  `VAEDecode.samples` to `["3",0]` in the builder fails `swift test --filter ComfyUITests`.
- Live, with the ComfyUI queue empty: `tob image generate --backend comfyui --model
  <sdxl-turbo|sd15|sdxl> --timeout 300` prints `[tob image] saved:`, exits 0 and leaves a
  real PNG under the output directory. Satisfies TOB-2, TOB-6, TOB-9.

### REQUIREMENT REQ-image-8

`tob image status` SHALL probe `GET /system_stats` once and report whether the local
ComfyUI server is up:

- Up: print `ComfyUI is up at <base url>` and a short summary decoded from
  `system_stats`: the ComfyUI version and the first device's name and VRAM in GB, one
  line each, when present. The version SHALL be decoded from the live server's key
  `system.comfyui_version` (falling back to `system."ComfyUI Version"` for older
  servers), so a live 0.46.0 server reports `version: 0.46.0`, never `version: null`.
- The probe request SHALL carry a 5 s timeout, so an unreachable or half-open host is
  reported down promptly instead of hanging on the OS default.
- Down: print `ComfyUI isn't running at <base url>; start it in the comfyui terminal`
  and exit 1. This is a new command, so TOB-6 governs with no legacy exit-0 behaviour.
- `--json` SHALL print one compact sorted-key JSON object
  `{"server":…,"up":…,"version":…,"device":…}` with `null` for absent values (and
  `up:false`, exit 1, when down); encoding the same state twice SHALL yield identical
  bytes.
- `--server <url>` SHALL override the base URL as in REQ-image-7. An unparseable
  `--server` value SHALL be a usage error (stderr line, exit 1); the client SHALL NOT
  silently fall back to the default `http://127.0.0.1:8188`.

Acceptance Criteria:
- `tob image status --json` parses as JSON, is stable across two encodes, and encodes
  `up:false` with exit 1 when the server is down (pinned by tests). Against the captured
  live `/system_stats` fixture the decoded version is `0.46.0` and the device is `mps`.
- An unparseable `--server` exits 1 with a usage line and never probes 8188 (pinned by a
  test). The probe timeout is 5 s (pinned by a test on the request). Satisfies TOB-2,
  TOB-6, TOB-9.