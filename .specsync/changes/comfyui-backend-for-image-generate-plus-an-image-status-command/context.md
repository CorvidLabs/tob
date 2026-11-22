---
change: comfyui-backend-for-image-generate-plus-an-image-status-command
artifact: context
---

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
