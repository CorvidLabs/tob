---
id: comfyui-swift-split-by-responsibility-the-embedded-workflow-template-json-gets-its-own-embedded-data-exempt-file-the
state: approved
type: refactor
base_commit: 79875be132a37796f4d65a4b227f7293088372e9
---

# ComfyUI.swift split by responsibility: the embedded workflow template JSON gets its own embedded-data-exempt file, the builders/history/status/client split into focused TobKit files under the 800-line ceiling; the ComfyUI allowlist entry dies

## Intent

ComfyUI.swift split by responsibility: the embedded workflow template JSON gets its own embedded-data-exempt file, the builders/history/status/client split into focused TobKit files under the 800-line ceiling; the ComfyUI allowlist entry dies

## Affected Canonical Specs

- `core`
- `image`

## Acceptance Criteria

- ComfyUI.swift gone (or a thin re-export), five focused files + the template file all at or under 800 lines except the embedded template file (exempt as embedded data with a documented rule), the ComfyUI allowlist entry deleted, lint exit 0, full swift test 484/0 or better twice, tob image/tob image 3d --help trees byte-identical, and no behavior change.

## No-spec Rationale

Not applicable
