---
id: fix-q1
state: approved
type: feature
base_commit: bd5f748b4783191aff382becb4d0514897829cb2
---

# Fix q1

## Intent

fix q1

## Affected Canonical Specs

- `image`

## Acceptance Criteria

- With the ComfyUI queue empty, .build/debug/tob image generate --backend comfyui --model <m> --timeout 300 --out <tmp> -- "a red cube" prints [tob image] saved:, exits 0 and leaves a real PNG for sdxl-turbo, sd15 and sdxl; swift test passes with the graph tested against the captured /object_info fixtures (required inputs present, links to real output slots, the four pinned links); a mutated link in the builder fails the filtered tests; queuePrompt on HTTP 400 prints one line per node from node_errors and exits 1; the wait reports timeout, unreachable and HTTP errors as different messages; tob image status decodes system.comfyui_version, probes with a 5 s timeout, and an unparseable --server is a usage error, never a silent fallback to 8188

## No-spec Rationale

Not applicable
