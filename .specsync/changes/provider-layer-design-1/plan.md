# Plan

## Approach
Fold Fable r7's four findings + the blocker/security-must into the existing design doc
(e4f1968 base) in one commit; the doc was already reviewed twice (primary + GLM r2).

## Out of scope
Implementation (its own change), cloud worked examples, `providers add`.

## Steps
1. Edit docs/DESIGN-provider-layer.md: probe → /v1/models; key-ref scoping; keychain contract;
   pointer-file precedence; first-slice definition.
2. chough change check; commit; push branch; PR.

## Risks
- oMLX status surface (`tob omlx status --json`) must stay outside provider resolution —
  the design already splits it; verify the edit doesn't blur it.

## Constraints consulted
TOB-4 (never key literals); Fable r7 review (2026-11-27).
