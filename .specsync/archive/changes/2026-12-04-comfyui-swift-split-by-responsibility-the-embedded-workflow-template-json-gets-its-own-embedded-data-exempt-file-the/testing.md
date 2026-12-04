---
change: comfyui-swift-split-by-responsibility-the-embedded-workflow-template-json-gets-its-own-embedded-data-exempt-file-the
artifact: testing
---

# Testing

- swift build 0; swift test twice, 0 failures.
- lint exit 0, no ComfyUI lines.
- tob image --help, tob image 3d --help (+ subcommands) byte-identical pre/post.

## Requirement evidence

| Requirement | Evidence |
|-------------|----------|
| REQ-core-47 | Six files: ComfyUIWorkflowTemplate 840 (embedded-data exempt), ComfyUIWorkflowBuilders 205, ComfyUIImage 130, ComfyUIHistory 347, ComfyUIStatus 183, ComfyUIClient 418; ComfyUI.swift deleted; lint exit 0 (allowlist entry gone, EMBEDDED_DATA_EXEMPT rule in); image help tree byte-identical vs the d063a2d worktree build; swift test 484/0 twice; one access widening (private ComfyUIStopReply -> internal, compiler-forced). |
