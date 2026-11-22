---
change: fix-q1
artifact: docs
---

# Docs

- `docs/COMFYUI.md` (if it describes the workflow shape or error output): update the
  DiffusersLoader input name (`model_path`), the `EmptyLatentImage.batch_size` field,
  the HTTP 400 per-node error lines, the distinct wait-error messages, and the status
  version key. Only sections the change actually touches are edited; no new document.
- The changelog fragment `changelog.d/2026-11-22-fix-q1-comfyui-graph-fix.md` carries
  the user-facing summary for the next release.