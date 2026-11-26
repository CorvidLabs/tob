---
change: image-3d-restyle-finds-its-own-binary-via-bundle-main-executableurl-and-probes-comfyui-before-the-restyle
artifact: docs
---

# Docs

- README `tob image 3d` section: check for wording implying the restyle runs
  before ComfyUI is checked; if present, one line noting the server is
  probed first. No change if the wording is already order-neutral.
- `--restyle` help text: unchanged (still accurate).
- Changelog: `changelog.d/2026-11-25-<change-id>.md` — "image 3d --restyle
  probes ComfyUI before the restyle render and locates its own binary via
  Bundle.main.executableURL".
