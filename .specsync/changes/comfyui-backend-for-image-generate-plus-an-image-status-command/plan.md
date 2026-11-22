---
change: comfyui-backend-for-image-generate-plus-an-image-status-command
artifact: plan
---

# Plan

## Approach

One Flint worker implements `design.md` in its own clone
(`~/Development/tob-comfy-image-flint`, branch `feat/comfy-image-backend`): the
`--backend` option and comfyui path in `Sources/tob/Tob.swift`, the workflow builder
and status summary in `Sources/TobKit/ComfyUI.swift`, tests in
`Tests/TobKitTests/ComfyUITests.swift` following the existing stubbed-transport
pattern, plus `docs/COMFYUI.md`, `README.md` and
`changelog.d/2026-11-22-image-comfy-backend.md`. The orchestrator reads the diff,
then one Qwen reviewer reviews it file:line against `design.md`. Findings go back to
Flint before any human gate.

## Out of scope

Downloading models; restarting ComfyUI or oMLX; deciding whether ComfyUI starts at
login; pushing; editing `.specsync/workflow-v2-baseline.json`.

## Risks

- The image spec's `files:` frontmatter was stale (it listed only `tools/image-gen.py`);
  `Sources/TobKit/ComfyUI.swift` (and `Sources/tob/Image3D.swift`, which the 0.2.0
  release added without updating the frontmatter) are now declared in
  `specs/image/image.spec.md` as part of this change's definition, satisfying the
  ownership check.
- The comfyui text-to-image workflow is new graph assembly; a wrong node name or input
  key only surfaces at run time against a live server, so the builder is pinned by
  structural tests per model.

## Constraints consulted

- Leif's decisions of 2026-11-21 (`docs/COMFYUI.md`): keep both `tob image` (diffusers)
  and ComfyUI; ComfyUI localhost-only at 8188; FLUX/Qwen-Image not set up in ComfyUI.
- Whether ComfyUI starts at login is Leif's open question, not this change's.
- TOB-2 (stable JSON), TOB-6 (loud failures), TOB-9 (real-path tests), TOB-5 (local only).

## Steps

1. Flint implements design.md and commits on `feat/comfy-image-backend`.
2. Orchestrator reads the diff and runs the test suite itself.
3. One Qwen review (file:line findings).
4. Findings fixed; records committed; then the scope gate for Leif. (The
   `specs/image/image.spec.md` `files:` frontmatter declaration of
   `Sources/TobKit/ComfyUI.swift` and `Sources/tob/Image3D.swift` was done at
   definition time to satisfy the ownership check; see Risks.)
