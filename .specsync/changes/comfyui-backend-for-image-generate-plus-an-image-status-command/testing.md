---
change: comfyui-backend-for-image-generate-plus-an-image-status-command
artifact: testing
---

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
