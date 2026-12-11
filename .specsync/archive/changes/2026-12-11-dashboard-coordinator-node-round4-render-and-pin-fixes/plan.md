# Plan

## Approach

One box() call changes; the pin scopes to the coord `<g>` and uses
.shippedDefault. The REQ-dash-4 bullet is a one-line wording fix.

## Out of scope

- Layout/geometry.

## Steps

1. Render fix. 2. Pin rework (scoped + hermetic). 3. Spec wording. 4. Suite + lint.

## Risks

- None: text sources only.

## Constraints Consulted

- The never-color-alone / esc rules unchanged; TOB-9 (a pin scoped narrowly
  enough that its positive assertions cannot pass vacuously).

## Verification

- Full suite green; lint clean.
