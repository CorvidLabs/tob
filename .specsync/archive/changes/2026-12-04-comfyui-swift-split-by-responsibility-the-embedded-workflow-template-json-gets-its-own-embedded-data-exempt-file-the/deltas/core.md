---
change: comfyui-swift-split-by-responsibility-the-embedded-workflow-template-json-gets-its-own-embedded-data-exempt-file-the
module: core
---

# Delta — core

## Added

### REQUIREMENT REQ-core-47
ComfyUI.swift SHALL be split by responsibility into focused TobKit files: the
embedded workflow template JSON in its own file, then workflow builders, image
helpers, history, status/queue, and client. Every resulting file SHALL sit at
or under the 800-line ceiling except the embedded template file, which SHALL be
exempt as embedded data — a file that is one embedded data blob is
single-responsibility even past the ceiling; the exemption SHALL be named in
tools/lint_limits.py and docs/DEVELOPERS.md. The ComfyUI allowlist entry SHALL
be deleted in the same change. All public symbols, behavior, and the CLI
surface SHALL be unchanged.

#### Acceptance Criteria

- python3 tools/lint_limits.py exits 0 with no ComfyUI.swift line and no
  removable-entry warning for ComfyUI.
- Full swift test: 484/0 or better, twice.
- tob image --help and tob image 3d --help byte-identical to the pre-split
  binary.

## Modified

None.

## Removed

None.
