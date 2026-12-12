---
spec: image.spec.md
---

# Image — requirements

Local image generation. The backend is `tools/image-gen.py` (Python/diffusers — the
permitted ecosystem exception, TOB-7); the commands are `tob image generate` and
`tob image list-models` (command structs in `Sources/tob/Tob.swift`, the model table and
cache checks in `Sources/TobKit/TobKit.swift`). **`tob image 3d` does not exist yet and is
deliberately not documented here** — it arrives later.

## Requirements

### REQ-img-1 — `tob image list-models`

`tob image list-models` SHALL list the seven recommended local image-generation models in
the fixed table order `sd15`, `sdxl`, `sdxl-turbo`, `flux-schnell`, `flux-dev`,
`qwen-image`, `qwen-image-2.1`. For each it SHALL show: the CLI name, label, size, notes,
the Hugging Face repo, the `gated` flag, and the `installed` flag (whether the model is
already in the Hugging Face cache). The table is headed by a pointer to
`research/image-gen.md` and closed by the note that on a unified-memory Mac all models
are feasible and disk/download size is the binding constraint.

Acceptance criteria:
- Text form: two lines per model (name/label/size/notes, then `repo: … · gated: yes|no ·
  installed: yes|no`), columns aligned.
- The table contents (names, repos) match `MODEL_MAP` in `tools/image-gen.py` exactly —
  pinned by `testImageModelTableCoversTheBackendRepos` in
  `Tests/TobKitTests/ImageModelsTests.swift`. Satisfies TOB-1, TOB-9.

### REQ-img-2 — `tob image list-models --json`

With `--json`, the command SHALL print one compact JSON object `{"models":[…]}` with
sorted keys, one entry per model carrying `name`, `label`, `size`, `notes`, `repo`
(`null` when absent), `gated`, and a live-computed `installed`. The encoding SHALL be
stable: the same machine state produces byte-identical output. Satisfies TOB-2.

Acceptance criteria:
- Parses as JSON; `models` has 7 entries in table order; first entry is `sd15` with repo
  `runwayml/stable-diffusion-v1-5`.
- Encoding the table twice yields identical bytes; a model without a repo encodes
  `repo: null`. Pinned by `testImageModelsJSONEncodesASortedModelsEnvelope` in
  `Tests/TobKitTests/ImageModelsTests.swift`.

### REQ-img-3 — Installed detection

`installed` SHALL mean: the Hugging Face cache
(`~/.cache/huggingface/hub/models--<org>--<name>/snapshots/`) contains, in some snapshot
directory (or as a loose file), a `model_index.json` or any `*.safetensors`. A model
without a repo can never be "installed". The cache root SHALL be injectable for tests.

Acceptance criteria:
- Pinned by `testImageModelInstalledReadsTheHuggingFaceCache` (temp-dir cache root with a
  snapshot holding `model_index.json` → installed; empty root → not installed) in
  `Tests/TobKitTests/ImageModelsTests.swift`. Satisfies TOB-9.

### REQ-img-4 — `tob image generate`

`tob image generate <prompt>… [-m/--model <name>] [-o/--out <dir>]` SHALL generate an
image with a fully local diffusion model:

- The output directory defaults to `~/Pictures/TOB/image` and is created if missing.
- The backend script is `<tob workspace>/tools/image-gen.py` (on this machine
  `~/Development/_tob/tools/image-gen.py`). When present, `tob` runs it with the joined
  prompt, optional `--model`, and `--out <dir>`, using the Python interpreter resolved by
  `TobKit.ImageBackend.resolvePython`: the local image venv
  (`~/venvs/image/bin/python`) when it exists, else `python3` from `PATH`, else
  `/usr/bin/python3`.
- When the backend exits non-zero, `tob` SHALL print
  `image-gen.py exited with status N using <python>` and exit with that same status
  (loud failure, TOB-6).
- When the script is missing, `tob` SHALL print a setup guide — the model list with sizes
  and gating, the exact script location to drop in, the `pip install diffusers` install
  hint, and an example run — and exit 0 (a readable "not wired yet" state).

Acceptance criteria:
- `tob image generate "a cyberpunk cat" --model sdxl` runs the script with args
  `["<prompt>", "--model", "sdxl", "--out", "<out dir>"]` and returns the script's exit
  code.
- Python resolution prefers the venv (pinned by `testResolvePythonPrefersTheImageVenv` in
  `Tests/TobKitTests/ImageModelsTests.swift`); the missing-script path prints the guide
  and exits 0. Satisfies TOB-2, TOB-6, TOB-7.

### REQ-img-5 — The diffusers backend (`tools/image-gen.py`)

The backend SHALL accept `prompt`, `--model` (default `sdxl`; choices limited to the
`MODEL_MAP` keys), `--out` (default `~/Pictures/TOB/image`), `--steps`, `--width`,
`--height`, and `--seed` (reproducibility), and SHALL run inference locally:

- Device/dtype: MPS with float16 when available, else CPU with float32. Qwen-Image is
  pinned to float32 on MPS (float16 corrupts); Qwen-Image-2.1 is pinned to bfloat16 on
  MPS with a CPU-offload fallback if the full MPS load fails.
- Model-specific defaults when flags are omitted — steps: sdxl-turbo 4, flux-schnell 4,
  sd15 25, sdxl 30, qwen-image 30, qwen-image-2.1 40, flux-dev 30; size: 1024×1024 for
  sdxl/qwen-image/qwen-image-2.1/flux-*, else 512×512; a single given dimension is
  mirrored.
- Guidance: flow-matching models (FLUX family, qwen-image-2.1) get no `guidance_scale`;
  qwen-image gets 4.0; sdxl-turbo gets 0.0; all others 7.5.
- Output: a PNG saved to `<out>/<YYYYmmdd-HHMMSS>-<slug>-<model>.png`, where `<slug>` is the
  prompt with non-alphanumeric characters replaced by `-`, truncated to 40 chars and
  stripped of edge dashes. Progress lines `[tob image] device=… dtype=… model=…`,
  `[tob image] prompt: …`, `[tob image] out dir: …`, and finally `[tob image] saved: <path>`.

Acceptance criteria:
- A generation run ends exit 0 and the `saved:` line names the exact written file.
- Unknown `--model` values are rejected by argparse (choices from `MODEL_MAP`).
- With `--seed`, reruns are deterministic.

### REQ-img-6 — Model map and gating

`MODEL_MAP` SHALL map the seven CLI tokens to Hugging Face repos: `sd15` →
`runwayml/stable-diffusion-v1-5`, `sdxl` → `stabilityai/stable-diffusion-xl-base-1.0`,
`sdxl-turbo` → `stabilityai/sdxl-turbo`, `flux-schnell` →
`black-forest-labs/FLUX.1-schnell`, `flux-dev` → `black-forest-labs/FLUX.1-dev`,
`qwen-image` → `Qwen/Qwen-Image`, `qwen-image-2.1` → `Qwen/Qwen-Image-2.1`. The gated
models (`flux-dev`, `qwen-image`, `qwen-image-2.1`) SHALL be documented as requiring a
Hugging Face login with accepted terms; the un-gated models download directly. Models are
auto-downloaded from Hugging Face on first run.

Acceptance criteria:
- The Swift table and the Python map agree on all seven name→repo pairs (pinned by
  `testImageModelTableCoversTheBackendRepos`).
- `list-models` and the `generate` setup guide mark exactly `flux-dev`, `qwen-image`,
  `qwen-image-2.1` as gated/HF-token.

## Constraints

- **Local inference (TOB-5).** Generation runs entirely on this Mac (MPS). The one
  external contact is Hugging Face for model weights on first run — documented, and the
  only download in the module; no prompts or data leave the machine.
- **Loud failures (TOB-6).** Backend non-zero exits propagate to `tob`'s exit code with
  the status line; missing-script is the only exit-0 guidance path.
- **One backend, one venv.** The interpreter is resolved from the image venv or `PATH`
  (REQ-img-4); the script is the single entry point — no second generation path.
- **Disk, not RAM, is the constraint.** The table reports sizes so users choose by
  download footprint.

## Out of Scope

- `tob image 3d` (ComfyUI picture-to-3D, `--restyle`): announced for later; not
  implemented, not documented here.
- The `/image` Pi command with its model picker — pi module
  (`pi-extensions/tob.ts`), which consumes `tob image list-models --json` and
  `tob image generate`.
- Model installation itself (`pip install`, HF logins): the setup guide points at it but
  does not perform it.
- Voice and everything else in the toolkit — other modules.

### REQ-image-7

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

### REQ-image-8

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

### REQ-image-9

`tob image` SHALL have no default subcommand: the `defaultSubcommand: GenerateImage.self`
line is removed from its command configuration. Any invocation without an explicit
subcommand SHALL print the image command's help with an unknown-subcommand usage error
and exit non-zero — `tob image statsu` can never start a generation with the prompt
"statsu" again (the 0.3.0 agent-safety review finding). `tob image generate …` and all
other explicit subcommands behave exactly as before; REQ-img-1…REQ-img-8 are unchanged.

Acceptance Criteria:
- `tob image statsu` (or any unknown word after `tob image`) prints a usage error and
  exits non-zero without queueing anything; pinned by a test.
- `tob image generate --backend comfyui …` is unchanged (live run still saves a PNG).
  Satisfies TOB-2, TOB-6, TOB-9.

The image spec's `files:` frontmatter no longer claims `Sources/TobKit/TobKit.swift` and
`Sources/tob/Tob.swift`: those files are owned by `specs/core` (they are the CLI and kit
backbone that predate the image module, and core features live in them too). The
duplicate mapping made every unscoped `specsync check` fail with
`Source file has duplicate spec ownership` for both files (quest q-5). The image module
keeps ownership of its own files: `tools/image-gen.py`, `Sources/TobKit/ComfyUI.swift`,
`Sources/tob/Image3D.swift`. Image behaviour implemented inside `Tob.swift` (the command
structs) stays documented here; file ownership and documentation are separate concerns.
Frontmatter edits are made directly at definition time, per the fix-19 precedent.

### REQ-image-10

`ComfyUIClient` SHALL provide `stopPrompt(promptId:clientId:)`, which
stops the named job and nothing else. The stop SHALL be addressed strictly
to the given prompt_id: primary path `POST /api/jobs/{prompt_id}/cancel`
(state-agnostic, idempotent — running jobs interrupted and pending jobs
dequeued by prompt_id match on the server, finished or unknown ids a
no-op, replying `{"cancelled": bool}`). When that endpoint answers
HTTP 404 (a server without it), the client SHALL fall back to a `GET
/queue` snapshot and, when the prompt is the running one, a targeted
`POST /interrupt` whose body carries the prompt_id; when the prompt is
only pending the client SHALL send no delete and report the job as
left-pending with a plain notice. The client SHALL NOT send an
`/interrupt` without a prompt_id (the global form) and SHALL NOT delete
queue entries by index, so no request in the stop path can name or remove
another client's job. The stop SHALL return a report (cancelled flag plus
a human-readable note); transport failures (unreachable, non-2xx other
than the 404 fallback trigger) SHALL throw, and callers SHALL treat the
stop as best-effort, folding the failure into their own plain line
instead of letting it mask the timeout or cancellation.

`waitForPrompt` SHALL take the client id and an optional stop predicate:
on the predicate flipping, it SHALL attempt the stop for its own
prompt_id and throw a `cancelled` error; on exhausting the timeout budget
it SHALL attempt the stop and throw `timedOut` as before; when the job
composes normally it SHALL send no stop request. Existing error kinds
(`unreachable`, `httpError`, `timedOut`) SHALL keep their current
meanings. Satisfies TOB-6 and TOB-9.

Acceptance Criteria:
- Stubbed-transport tests (fixtures include a foreign client's running
  and pending jobs) assert: the primary path sends exactly
  `POST /api/jobs/<own-id>/cancel`; the 404 fallback sends
  `POST /interrupt` with the own prompt_id in the body for a running job
  and nothing for a pending job; no request path or body ever names a
  foreign prompt_id.
- `waitForPrompt` timeout and stop-predicate cases send the stop request
  before throwing; the normal-completion case sends none.
- Old input: the existing wait-error-kind tests pass unchanged.

