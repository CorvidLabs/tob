# Lesson bundle: comfyui-swift-split-by-responsibility-the-embedded-workflow-template-json-gets-its-own-embedded-data-exempt-file-the

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: ComfyUI.swift split by responsibility: the embedded workflow template JSON gets its own embedded-data-exempt file, the builders/history/status/client split into focused TobKit files under the 800-line ceiling; the ComfyUI allowlist entry dies
- **Kind**: Refactor
- **Specs**: core
- **Paths**: specs/core/core.spec.md, specs/core/requirements.md, specs/core/history/comfyui-swift-split-by-responsibility-the-embedded-workflow-template-json-gets-its-own-embedded-data-exempt-file-the.md, specs/image/image.spec.md, Sources/TobKit/ComfyUI.swift, Sources/TobKit/ComfyUIWorkflowTemplate.swift, Sources/TobKit/ComfyUIWorkflowBuilders.swift, Sources/TobKit/ComfyUIImage.swift, Sources/TobKit/ComfyUIHistory.swift, Sources/TobKit/ComfyUIStatus.swift, Sources/TobKit/ComfyUIClient.swift, tools/lint_limits.py, docs/DEVELOPERS.md, knowledge/journal/2026-12-04-describe-the-current-objective-before-beginning-work-a707c2.md
- **Acceptance**: ComfyUI.swift gone (or a thin re-export), five focused files + the template file all at or under 800 lines except the embedded template file (exempt as embedded data with a documented rule), the ComfyUI allowlist entry deleted, lint exit 0, full swift test 484/0 or better twice, tob image/tob image 3d --help trees byte-identical, and no behavior change.

## Evidence

- Verification commit: `e3ab76d151688e1415fa75bf11bd84ca67ca241a`
- Base commit: `79875be132a37796f4d65a4b227f7293088372e9`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

Second file in the split batch (Tob.swift done, REQ-core-46). ComfyUI.swift is
2,113 lines; its bulk is one 818-line embedded workflow JSON — that blob gets
its own file under a documented embedded-data exemption rather than the breach
allowlist, since it is exactly one responsibility.

## From the change's design.md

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

## From the change's testing.md

# Testing

- swift build 0; swift test twice, 0 failures.
- lint exit 0, no ComfyUI lines.
- tob image --help, tob image 3d --help (+ subcommands) byte-identical pre/post.

## Requirement evidence

| Requirement | Evidence |
|-------------|----------|
| REQ-core-47 | Six files: ComfyUIWorkflowTemplate 840 (embedded-data exempt), ComfyUIWorkflowBuilders 205, ComfyUIImage 130, ComfyUIHistory 347, ComfyUIStatus 183, ComfyUIClient 418; ComfyUI.swift deleted; lint exit 0 (allowlist entry gone, EMBEDDED_DATA_EXEMPT rule in); image help tree byte-identical vs the d063a2d worktree build; swift test 484/0 twice; one access widening (private ComfyUIStopReply -> internal, compiler-forced). |

## Where these lessons go

- `specs/core/context.md`
