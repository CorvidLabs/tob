---
change: create-the-release-object-in-the-release-workflow-when-missing-then-upload-the-assets
artifact: plan
---

# Plan

## Approach

1. Replace the "Attach to the release" step's bare `gh release upload` with
   `gh release create ... -- <assets> || gh release upload ...` shape that
   is idempotent: create (with title/notes) when missing, upload when present.
2. ci.spec.md: the release workflow's export coverage stays satisfied (the
   jobs.release row already documents the job; no new export).

## Steps

1. Edit release.yml; rg-verify the step; specsync check; commit.

## Risks

- A re-run after a partial upload: `gh release upload` with an existing
  asset fails; the create-then-upload shape keeps the failure visible rather
  than silently overwriting.

## Constraints consulted

- The v0.6.0 run log (run failed at "Attach to the release", exit 1,
  "release not found").
