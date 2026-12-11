# Plan

## Approach

Pick the roster member whose role is orchestrator (fallback: the first
member) and render its label + seat in the coord box. The old claude-code
agent lookup goes away — agent chips already attach to model rows via
`dashboardModelKey`.

## Out of scope

- Layout changes; the three-row member boxes.

## Steps

1. Coordinator from the roster. 2. Pin. 3. Suite + lint + live render.

## Risks

- None: one box's text source changes.

## Constraints Consulted

- The roster renders-from-file rule (TeamRoster doc comment); icon + label
  rule unchanged.

## Verification

- Full suite; lint; live dashboard render shows GLM-5.3-Flash · orchestrator
  and no Claude anywhere.
