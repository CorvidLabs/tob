---
change: fix-q1
artifact: plan
---

# Plan

## Approach

All of q-1 is one SpecSync change. The orchestrator captures the fixtures (read-only
GETs against the live server), writes the delta, cases and changelog fragment, then
dispatches one scoped task to the Flint worker for the code and tests, reviews with
`qwen38-reviewer` (plus `glm53-reviewer` while waiting), runs the mutation checks and
`swift test` itself, records the live acceptance run in `testing.md`, and gates for
human approval. Worker output is never trusted without re-running the checks.

## Out of scope

- Side quests q-2 … q-6 in any form, including any fix for the cross-spec
  `Sources/TobKit` + `Sources/tob` ownership that makes the unscoped `specsync check`
  fail (that is q-5, Leif's call).
- Dropping `defaultSubcommand` from `tob image`, retiring `~/.local/bin/vault`, and the
  0.3.1 version bump — listed for Leif, not decided here.
- Any non-text-to-image ComfyUI path (image-to-3D, upload), model downloads, and any
  restart of ComfyUI or oMLX.

## Steps

1. Capture fixtures: `GET /object_info/<Node>` for CheckpointLoaderSimple, DiffusersLoader,
   CLIPTextEncode, EmptyLatentImage, KSampler, VAEDecode, SaveImage, and `GET /system_stats`
   (keeping `system.comfyui_version` and `devices[].name/type/vram`), via curl, read-only.
2. Write `deltas/image.md` amending REQ-image-7 (DiffusersLoader `model_path`,
   EmptyLatentImage `batch_size: 1`, HTTP 400 `node_errors` handling, distinct wait
   errors) and REQ-image-8 (`system.comfyui_version`, 5 s probe timeout, unparseable
   `--server` is a usage error).
3. Extend `.chough/cases/image.comfy-backend.cases.toml` with the new graph-fixture and
   error-path cases; add a `changelog.d/` fragment.
4. Dispatch the worker task (q-1-1 … q-1-4) with the captured JSON inline.
5. Review the worker's diff (`qwen38-reviewer`, then `glm53-reviewer` while waiting);
   run `swift test`, the two mutation checks, and the unscoped `specsync check`.
6. Live acceptance (q-1-5): confirm `/queue` empty, then run sdxl-turbo, sd15 and sdxl
   one at a time with the freshly built `.build/debug/tob`; paste commands and output
   into `testing.md`.

## Risks

- The unscoped `specsync check` is known to fail at 0.3.0 because `Tob.swift` and
  `TobKit.swift` are owned by both `core` and `image` (quest q-5). This change records
  that result verbatim and does not fix the ownership; if `chough change ready` or
  `specsync check` refuses only for that reason, the change stops and reports instead
  of touching specs outside the image module.
- The cases file pins `Executed N tests` counts; adding tests changes N, so the bound
  counts are refreshed to the real measured count before approval of evidence.
- The live acceptance runs real GPU work on the shared ComfyUI; the queue is checked
  first and jobs are only ever cancelled if we queued them (never in this quest).

## Constraints consulted

- The captured live schema (`/object_info`, ComfyUI 0.46.0): `DiffusersLoader` requires
  `model_path`; `EmptyLatentImage` requires `width`, `height` and `batch_size`; the
  version key is `system.comfyui_version`.
- Leif's standing choices (2026-11-21, `docs/COMFYUI.md`): keep both `tob image`
  (diffusers) and ComfyUI; ComfyUI localhost-only at 8188; FLUX/Qwen-Image not set up.
- TOB-2 (stable JSON), TOB-6 (loud failures), TOB-9 (real-path tests).