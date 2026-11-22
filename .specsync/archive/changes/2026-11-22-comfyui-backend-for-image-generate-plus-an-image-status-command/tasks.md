---
change: comfyui-backend-for-image-generate-plus-an-image-status-command
artifact: tasks
---

# Tasks

1. One worker (Flint): implement `design.md` — `Sources/tob/Tob.swift`,
   `Sources/TobKit/ComfyUI.swift`, `Tests/TobKitTests/ComfyUITests.swift`,
   `docs/COMFYUI.md`, `README.md`,
   `changelog.d/2026-11-22-image-comfy-backend.md`. No other files. Run `swift test`
   for the added tests and report the real result.
2. Orchestrator: read the diff, run `swift test` locally, then one Qwen review.
3. Orchestrator: fold findings, commit the records, open the scope gate.
