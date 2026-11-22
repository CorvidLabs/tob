---
id: fix-q1
state: implementing
type: feature
base_commit: bd5f748b4783191aff382becb4d0514897829cb2
---

# Fix q1

## Intent

fix q1

## Affected Canonical Specs

- `image`

## Acceptance Criteria

- With the ComfyUI queue empty, .build/debug/tob image generate --backend comfyui --model <m> --timeout 300 --out <tmp> -- "a red cube" prints [tob image] saved:, exits 0 and leaves a real PNG for sdxl-turbo, sd15 and sdxl; swift test passes (118 tests, 0 failures) with the graph tested against the captured /object_info fixtures (required inputs present, links to real typed output slots, the pinned links); mutating KSampler.model to ["1",1] or VAEDecode.samples to ["3",0] fails the filtered tests; queuePrompt on HTTP 400 prints one line per node from node_errors and exits 1 (a non-JSON 400 body prints the plain HTTP 400 line); the wait reports timeout, unreachable and HTTP errors as different messages; tob image status decodes system.comfyui_version (live 0.46.0), probes with a 5 s timeout, and an unparseable or empty --server is a usage error, never a silent fallback to 8188; the unscoped specsync check is expected to fail only on the pre-existing q-5 duplicate ownership (recorded verbatim, not fixed here)

## No-spec Rationale

Not applicable
