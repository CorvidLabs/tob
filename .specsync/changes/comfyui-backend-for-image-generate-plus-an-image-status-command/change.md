---
id: comfyui-backend-for-image-generate-plus-an-image-status-command
state: draft
type: feature
base_commit: d3a0c06c04e17b6336ec1117daf771870bcf7e17
---

# Comfyui backend for image generate plus an image status command

## Intent

comfyui backend for image generate plus an image status command

## Affected Canonical Specs

- `image`
- `core`

## Acceptance Criteria

- tob image generate --backend comfyui <prompt> queues a text-to-image workflow against the local ComfyUI HTTP API at 127.0.0.1:8188 and saves the returned PNG to the output directory; tob image status reports whether that ComfyUI server is up (text and --json); when the server is unreachable both commands exit non-zero with a plain message; swift test passes with new ComfyUI client tests; specsync check --spec image passes

## No-spec Rationale

Not applicable
