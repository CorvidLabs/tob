---
change: comfyui-swift-split-by-responsibility-the-embedded-workflow-template-json-gets-its-own-embedded-data-exempt-file-the
artifact: design
---

# Design

Split Sources/TobKit/ComfyUI.swift (2,113 lines) by its existing MARK sections:

| New file | Content (MARK sections) | ~Lines |
|----------|------------------------|--------|
| ComfyUIWorkflowTemplate.swift | ComfyUI image-to-3D (the enum holding the 818-line embedded workflow JSON + sourceDescription) | ~845 (embedded-data exempt) |
| ComfyUIWorkflowBuilders.swift | Errors, Backend choice, Engines, Restyle + the builder funcs after the JSON | ~160 |
| ComfyUIImage.swift | Text-to-image workflow, Local subprocess, Upload MIME type, GLB output naming | ~180 |
| ComfyUIHistory.swift | Workflow nodes, History, Multipart upload | ~350 |
| ComfyUIStatus.swift | System stats and status, Queue and stop | ~185 |
| ComfyUIClient.swift | Client | ~415 |

Pure code motion: bodies verbatim, imports adjusted, no access-level changes
beyond what cross-file references need (all public already). The embedded-data
exemption is a new named rule in tools/lint_limits.py (EMBEDDED_DATA_EXEMPT
list, one entry: the template file), documented in docs/DEVELOPERS.md — not a
line-count-pinned allowlist breach.
