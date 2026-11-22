# Lesson bundle: comfyui-backend-for-image-generate-plus-an-image-status-command

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Comfyui backend for image generate plus an image status command
- **Kind**: Feature
- **Specs**: image
- **Paths**: .chough/cases/image.comfy-backend.cases.toml, README.md, Sources/TobKit/ComfyUI.swift, Sources/TobKit/TobKit.swift, Sources/tob/Tob.swift, Tests/TobKitTests/ComfyUITests.swift, changelog.d/2026-11-22-image-comfy-backend.md, docs/COMFYUI.md, specs/image/context.md, specs/image/history/comfyui-backend-for-image-generate-plus-an-image-status-command.md, specs/image/image.spec.md, specs/image/requirements.md, specs/image/tasks.md, specs/image/testing.md
- **Acceptance**: tob image generate --backend comfyui <prompt> queues a text-to-image workflow against the local ComfyUI HTTP API at 127.0.0.1:8188 and saves the returned PNG to the output directory; tob image status reports whether that ComfyUI server is up (text and --json); when the server is unreachable both commands exit non-zero with a plain message; swift test passes with new ComfyUI client tests; specsync check --spec image passes

## Evidence

- Verification commit: `b2f5b8f4ac42bde50b9e9cbf25ab4d3cfec25a3e`
- Base commit: `d3a0c06c04e17b6336ec1117daf771870bcf7e17`
- Verified by: `specsync check --spec core --spec image`

## From the change's context.md

# Context

GitHub issue 19: use the local ComfyUI server as an image backend for `tob image`.
Leif chose on 2026-11-21 (`docs/COMFYUI.md`) to keep both: `tob image` stays the
diffusers CLI, ComfyUI serves visual workflows, and "`tob image --backend comfyui` is
planned (#19)". ComfyUI 0.46 runs localhost-only at `127.0.0.1:8188` in a Herdr
terminal; it does not start at login. The `TobKit.ComfyUIClient` actor already drives
the server for `tob image 3d`; this change reuses it.

Scope (from `design.md` in this workspace): `tob image generate --backend comfyui`
(sd15, sdxl, sdxl-turbo only) and a new `tob image status`, text and `--json`. Open
question left to Leif: whether ComfyUI should start at login. Out of scope: model
downloads, restarting ComfyUI or oMLX, FLUX/Qwen-Image in ComfyUI, pushing.

Arrangement: the orchestrator (GLM, session fix-19) owns the records; a Flint worker
implements `design.md` in its own clone; a Qwen reviewer reads the diff. The scope
gate holds until Leif approves in chat.

## From the change's design.md

# Design

Scope for issue 19: drive the local ComfyUI server (`http://127.0.0.1:8188`, Leif's
choice recorded in `docs/COMFYUI.md`) from `tob image`. Two pieces: a ComfyUI backend
for `tob image generate`, and a new `tob image status`. Everything runs through the
existing `ComfyUIClient` actor in `Sources/TobKit/ComfyUI.swift` (already proven by
`tob image 3d`); no new model downloads, no restarts of ComfyUI or oMLX.

## `tob image generate --backend comfyui`

- New `--backend <diffusers|comfyui>` option on `GenerateImage`
  (`Sources/tob/Tob.swift`). Default `diffusers`, which keeps today's shell-out to
  `tools/image-gen.py` byte-for-byte unchanged; the existing help, errors and setup
  guide stay as they are.
- `--backend comfyui` replaces the shell-out with the ComfyUI HTTP API, the same way
  `tob image 3d` drives it:
  1. **Health:** `GET /system_stats`. When the server is not reachable, print
     `ComfyUI isn't running at <base url>; start it in the comfyui terminal` and exit 1
     (same wording and shape as `tob image 3d`, loud failure TOB-6).
  2. **Workflow:** build a text-to-image workflow in API format, assembled in TobKit so
     it is testable without a server (`ComfyUIWorkflow` already parses/patches the 3D
     template; this adds a builder for a t2i graph):
     - Loader per model: `sd15` → `CheckpointLoaderSimple`
       (`v1-5-pruned-emaonly.safetensors`); `sdxl` and `sdxl-turbo` →
       `DiffusersLoader` pointed at the diffusers folders already symlinked into
       `~/ComfyUI/models/diffusers/` (docs/COMFYUI.md, measured 2026-11-21).
     - `CLIPTextEncode` with the joined prompt (positive; empty negative).
     - Empty latent sized per model — same defaults as the diffusers backend:
       512×512 for `sd15` and `sdxl-turbo`, 1024×1024 for `sdxl`.
     - `KSampler` with steps/CFG per the measured settings in `docs/COMFYUI.md`
       (sd15 20–30 steps CFG 7; sdxl 25 steps CFG 7; sdxl-turbo 1–4 steps CFG 1.0),
       `--seed` (default random) written into the sampler's seed input.
     - `VAEDecode` → `SaveImage` with `filename_prefix` `tob/image`.
  3. **Queue:** `POST /prompt` with `client_id "tob"`. A non-empty `node_errors`, or an
     HTTP 400 with an error body, prints the node error and exits 1.
  4. **Wait:** poll `GET /history/<prompt_id>` every 2 s, bounded by `--timeout`
     (default 1800 s, same as `tob image 3d`), printing
     `[tob image] waiting for ComfyUI… <n>s elapsed`. An `execution_error` status
     message prints the failure reason and exits 1.
  5. **Save:** take the image output of the `SaveImage` node, download it via
     `GET /view?…`, and write it to
     `<out>/<YYYYmmdd-HHMMSS>-<slug>-comfyui.png` — the same naming convention as the
     diffusers backend, with `comfyui` in place of the model token. Print
     `[tob image] saved: <path>`.
- Models: only `sd15`, `sdxl` and `sdxl-turbo` are wired for `--backend comfyui`
  (the ones ComfyUI has locally; FLUX and Qwen-Image would need ComfyUI-repackaged
  files that are deliberately not set up). Any other `--model` value prints which
  models the comfyui backend supports and exits 1.
- `--server <url>` override, default `http://127.0.0.1:8188` — same option name,
  help wording and resolution as `tob image 3d`.

## `tob image status`

- New subcommand `tob image status` (`StatusImage` in `Sources/tob/Tob.swift`,
  wired into `Image`'s subcommands):
  - Probes `GET /system_stats` once.
  - Up: prints `ComfyUI is up at <base url>` plus a short summary line decoded from
    `system_stats` (ComfyUI version and the first device's name/VRAM when present).
  - Down: prints `ComfyUI isn't running at <base url>; start it in the comfyui terminal`
    and exits 1. This is a new command, so no legacy exit-0 behaviour applies —
    TOB-6 governs: failures are loud.
  - `--json`: one compact, sorted-key JSON object, stable encoding (TOB-2):
    `{"server":"http://127.0.0.1:8188","up":true,"version":"<v>","device":"<name>"}`
    (`version`/`device` null when absent or when down; `up:false` with exit 1).
  - `--server <url>` override, same as above.

## Errors

Every failure path exits non-zero with one plain line saying what to do next (TOB-6):
server unreachable, unsupported model, queue rejection (`node_errors`), execution
error, timeout. No secret can appear: the ComfyUI server is localhost with no token
(TOB-4), and nothing leaves the machine (TOB-5).

## Tests

In `Tests/TobKitTests/ComfyUITests.swift`, following the existing stubbed-transport
pattern used for the 3D client tests:

- Workflow builder: for each supported model the graph contains the right loader
  class type and model name, the prompt is wired into `CLIPTextEncode`, the seed and
  per-model steps/CFG land in `KSampler`, the latent size matches, and
  `SaveImage` carries `filename_prefix tob/image`. Unknown model → builder error.
- Client: `/system_stats`, `/prompt` (with `node_errors` decoding), `/history`
  (`{}` until done, success and `execution_error` paths), `/view` download —
  request URLs, methods and bodies asserted against a stub.
- Handler level (real path): `tob image status` against an unreachable port exits 1
  with the "isn't running" line; its `--json` encodes `up:false` and is byte-stable;
  `tob image generate --backend comfyui` on an unreachable server exits 1 with the
  same line; `--backend diffusers` still resolves `tools/image-gen.py` unchanged.
- JSON: `tob image status --json` parses and is stable across two encodes.

## Requirement text to propose (deltas/image.md, after scope approval)

- REQ-image-7 `tob image generate --backend comfyui` — the five steps above, the three
  supported models, output naming, exit codes (TOB-2, TOB-6, TOB-9).
- REQ-image-8 `tob image status` — probe, text form, `--json` form, exit codes
  (TOB-1, TOB-2, TOB-6, TOB-9).
- Constraint note: the ComfyUI server is a local dependency, not started or
  downloaded by tob.

## Open question (Leif decides, not this change)

Should ComfyUI start at login (launchd agent or an outlived Herdr terminal)? Today it
runs only when started in a Herdr terminal; `docs/COMFYUI.md` says "It doesn't start at
login". Left undecided.

## From the change's testing.md

# Testing

No live ComfyUI server is needed: the tests stub the HTTP transport the way the
existing `ComfyUITests` do, and the handler-level tests use an unreachable port for
the down paths. Planned cases, recorded in
`.chough/cases/image.comfy-backend.cases.toml` after implementation:

- Workflow builder per model: loader class type and model name, prompt wiring, seed,
  steps/CFG, latent size, `filename_prefix tob/image`; unknown model errors.
- Client request shapes: `/system_stats`, `/prompt` (incl. `node_errors` decoding),
  `/history` (`{}` until done; success; `execution_error`), `/view` download.
- Handler level: `tob image status` and `tob image generate --backend comfyui`
  against an unreachable port exit 1 with the "isn't running" line;
  `tob image status --json` is byte-stable and encodes `up:false` when down;
  `--backend diffusers` still resolves `tools/image-gen.py` unchanged.

Verification commands: `swift test` (TobKitTests), then `specsync check --spec image`.

## Requirement evidence

| Requirement | Evidence |
|-------------|----------|
| REQ-image-7 | `swift test` (TobKitTests) on the implementation commits: the builder cases pin each model's loader, model name, latent size, steps/CFG, positive + empty-negative wiring, seed, and SaveImage prefix; the client cases pin /system_stats, /prompt with node_errors, the waitForPrompt loop (success, repeated-failure tolerance, deadline) and /view download; the unreachable-port case pins the down path with the "isn't running" line. Real-path check with the server down: `tob image status` and `tob image generate --backend comfyui` exit 1 with that line. |
| REQ-image-8 | `swift test` (TobKitTests): `testComfyUIStatusReportEncodesStableSortedCompactJSON` (byte-stable, sorted keys) and `testComfyUIStatusReportDownCarriesNulls` (`up:false`, nulls); real-path check with the server down: `tob image status` exits 1 with the "isn't running" line, `--json` prints the stable object and exits 1. |

## Where these lessons go

- `specs/image/context.md`
