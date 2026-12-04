---
change: comfyui-swift-split-by-responsibility-the-embedded-workflow-template-json-gets-its-own-embedded-data-exempt-file-the
artifact: requirements
---

# Requirements

- REQ-core-47 (added): ComfyUI.swift SHALL be split by responsibility into
  focused TobKit files — the embedded workflow template JSON in its own file,
  then builders, image helpers, history, status/queue, and client — every
  resulting file at or under the 800-line ceiling except the embedded template
  file, which SHALL be exempt as embedded data (a file that is one embedded
  data blob is single-responsibility even past the ceiling; the exemption SHALL
  be named in tools/lint_limits.py and docs/DEVELOPERS.md). The ComfyUI
  allowlist entry SHALL be deleted in the same change. All public symbols,
  behavior, and the CLI surface SHALL be unchanged.

#### Acceptance Criteria

- lint exit 0; no ComfyUI.swift line; no removable-entry warning for ComfyUI.
- swift test 484/0 or better, twice.
- tob image --help and tob image 3d --help byte-identical to pre-split.
