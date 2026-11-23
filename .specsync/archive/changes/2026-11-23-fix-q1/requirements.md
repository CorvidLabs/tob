---
change: fix-q1
artifact: requirements
---

# Requirements

Amends `specs/image/requirements.md`. REQ-image-7 and REQ-image-8 keep their numbering;
the bullets below replace or add to the corresponding bullets of the accepted text.

## Changed

### REQ-image-7 (amended bullets)

- Workflow build, loaders: `DiffusersLoader` SHALL take the required input `model_path`
  (the flat diffusers folder name, e.g. `sdxl-base-1.0`, `sdxl-turbo`), not `model_name`;
  `CheckpointLoaderSimple` keeps `ckpt_name`. `EmptyLatentImage` SHALL always carry
  `batch_size: 1` besides `width` and `height`.
- Workflow build, links: every link SHALL point at an existing output slot of the
  matching type on the target node, pinned as `KSampler.model = ["1",0]`,
  `KSampler.latent_image = ["3",0]`, `VAEDecode.samples = ["4",0]`,
  `SaveImage.images = ["5",0]`, with `CLIPTextEncode.clip = ["1",1]` and
  `VAEDecode.vae = ["1",2]`. The graph SHALL be tested against the server's own
  `/object_info` schema captured from the live server: every required input present,
  every link to a real output slot of the right type.
- Queue errors: on an HTTP 400 from `POST /prompt`, the client SHALL decode the reply's
  `node_errors` object and the command SHALL print one line per erroring node
  (`[tob image] ComfyUI rejected the workflow: node <id> (<class>) — <message>`), then
  exit 1 — never the bare `Error: ComfyUI returned HTTP 400: {…}`.
- Wait errors: the history wait SHALL distinguish three failures with different
  messages — a timeout past the budget (`[tob image] timed out after <n> seconds
  waiting for ComfyUI.`), an unreachable server (`ComfyUI isn't running at <base url>;
  start it in the comfyui terminal`), and an HTTP error (`ComfyUI returned HTTP <code>`
  with the body summary) — each printing its own line and exiting 1.

### REQ-image-8 (amended bullets)

- Version decode: the `system_stats` decoder SHALL read the version from
  `system.comfyui_version` (the key the live server sends), falling back to
  `system."ComfyUI Version"` for older servers; an absent key SHALL decode as `nil`
  rather than fail.
- Probe timeout: the `/system_stats` health probe SHALL carry a 5 s request timeout, so
  an unreachable host fails fast as down instead of hanging for the OS default.
- `--server` parsing: an unparseable `--server` value SHALL be a usage error printed to
  stderr with exit 1; the client SHALL NOT silently fall back to the default
  `http://127.0.0.1:8188`.

Acceptance Criteria:
- `swift test` passes with the text-to-image graph of each supported model checked
  against the captured `/object_info` fixtures (required inputs present, links to real
  output slots, the four pinned links), and the HTTP 400 `node_errors` path and status
  fixtures use the captured shapes.
- Mutation: changing `KSampler.model` to `["1",1]`, or `VAEDecode.samples` to
  `["3",0]`, in the builder makes `swift test --filter ComfyUITests` fail.
- Live (queue empty): `tob image generate --backend comfyui` for sdxl-turbo, sd15 and
  sdxl each prints `[tob image] saved:`, exits 0 and leaves a real PNG. Satisfies
  TOB-2, TOB-6, TOB-9.