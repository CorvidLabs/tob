---
change: fix-q1
artifact: tasks
---

# Tasks

## Steps

1. **Fixtures** (orchestrator, read-only): capture `/object_info/<Node>` for
   CheckpointLoaderSimple, DiffusersLoader, CLIPTextEncode, EmptyLatentImage, KSampler,
   VAEDecode, SaveImage and `/system_stats` (keep `system.comfyui_version`,
   `devices[].name/type/vram`) from the live server; hand the JSON to the worker.
2. **Worker (Flint), one scoped task covering q-1-1 … q-1-4** — files limited to
   `Sources/TobKit/ComfyUI.swift`, `Sources/tob/Tob.swift`,
   `Tests/TobKitTests/ComfyUITests.swift`, new `Tests/TobKitTests/ComfyUIFixtures.swift`
   (fixtures as Swift string literals; `Package.swift` unchanged):
   - Builder: `DiffusersLoader` gets `model_path`, `EmptyLatentImage` gets
     `batch_size: 1` (q-1-1).
   - Graph tests per model against the object_info fixture: every required input
     present; every link points at an output slot of the right type; pin
     `KSampler.model=["1",0]`, `latent_image=["3",0]`, `VAEDecode.samples=["4",0]`,
     `SaveImage.images=["5",0]` (q-1-2).
   - `queuePrompt` decodes `node_errors` from HTTP 400 and the command prints one line
     per node then exits 1; the wait distinguishes timeout / unreachable / HTTP errors;
     the HTTP 200 `node_errors` stub test becomes the real 400 shape (q-1-3).
   - `image status`: decode `system.comfyui_version`; 5 s probe request timeout;
     unparseable `--server` is a usage error, never a silent 8188 fallback (q-1-4).
3. **Review**: `qwen38-reviewer` on the committed diff; `glm53-reviewer` only while the
   orchestrator waits (q-1-6).
4. **Mutation checks** (orchestrator): flip `KSampler.model` to `["1",1]` and
   `VAEDecode.samples` to `["3",0]`; each must fail `swift test --filter ComfyUITests`;
   revert.
5. **Full checks** (orchestrator): `swift test`, unscoped `specsync check`.
6. **Live acceptance** (q-1-5, orchestrator): `/queue` empty, then one at a time
   sdxl-turbo, sd15, sdxl with `--timeout 300`; `[tob image] saved:`, exit 0, real PNG;
   record in `testing.md`.

## Done when

All six subquests `tob quest sub-done q-1 q-1-N` are recorded with the check that
proves each, and the change reaches its review gate with `testing.md` filled in.