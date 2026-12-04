---
change: comfyui-swift-split-by-responsibility-the-embedded-workflow-template-json-gets-its-own-embedded-data-exempt-file-the
artifact: plan
---

# Plan

## Approach

Cut at the MARK boundaries; move verbatim; add the EMBEDDED_DATA_EXEMPT rule
to lint_limits.py; delete the ComfyUI allowlist entry; update DEVELOPERS.md.

## Out of scope

- Any behavior/API change; the other three breaches (Character, RuneParsers,
  RuneSession).

## Steps

1. Extract the six files; swift build.
2. lint_limits.py: EMBEDDED_DATA_EXEMPT + allowlist entry deletion; lint exit 0.
3. Help-tree diff (tob image, tob image 3d + subcommands); swift test twice.
4. Records; ship; PR.

## Risks

- Cross-file internal references — compiler-caught; widen to internal only.
- The template file sits ~45 lines over 800 — covered by the embedded-data
  rule, not the breach allowlist.

## Constraints Consulted

- REQ-ci-2 (allowlist entries die as splits land); REQ-core-46's precedent
  (pure code motion, help-tree proof); Leif's approval of the batch plan.
